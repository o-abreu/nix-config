{ cfg }:
# bash
''
  PRIMARY="${cfg.main}"

  # INFO: Mirror state is detected live from Hyprland, so no state file is needed.
  #       The toggle counts as "mirrored" whenever any enabled external monitor
  #       reports a mirrorOf target.
  monitor_state() {
    local mirrored=false
    while read -r name mir; do
      if [ "$name" = "$PRIMARY" ]; then
        continue
      fi
      if [ "$mir" != "none" ]; then
        mirrored=true
      fi
    done < <(hyprctl -j monitors all | jq -r '.[] | select(.disabled == false) | "\(.name) \(.mirrorOf)"')
    if [ "$mirrored" = true ]; then
      echo mirrored
    else
      echo extended
    fi
  }

  apply_rule() {
    local ext="$1" mirror="$2"
    # INFO: Hyprland >= 0.56 with the Lua config engine rejects `hyprctl keyword`
    #       ("non-legacy parsers. Use eval."). Monitor rules are applied through
    #       `hl.monitor`, which MERGES into the existing per-output rule - so
    #       unmirroring must pass an explicit empty mirror. The legacy keyword
    #       path is kept as a fallback for builds with the classic parser, where
    #       `hyprctl eval` has no `hl.*` API.
    if hyprctl eval "hl.monitor({ output = '$ext', mode = 'preferred', position = 'auto', scale = '1', mirror = '$mirror' })" >/dev/null 2>&1; then
      return 0
    fi
    if [ -z "$mirror" ]; then
      hyprctl keyword monitor "$ext,disable" >/dev/null
      hyprctl keyword monitor "$ext,preferred,auto,1" >/dev/null
    else
      hyprctl keyword monitor "$ext,preferred,auto,1,mirror,$mirror" >/dev/null
    fi
  }

  mapfile -t EXTERNALS < <(hyprctl -j monitors all | jq -r '.[] | select(.disabled == false) | .name' | grep -vx "$PRIMARY")

  if [ "''${#EXTERNALS[@]}" -eq 0 ]; then
    notify-send "Display Mode" "No external display detected"
    exit 0
  fi

  CURRENT="$(monitor_state)"
  if [ "$CURRENT" = "mirrored" ]; then
    WANT="extended"
    MIRROR_VALUE=""
  else
    WANT="mirrored"
    MIRROR_VALUE="$PRIMARY"
  fi

  for ext in "''${EXTERNALS[@]}"; do
    apply_rule "$ext" "$MIRROR_VALUE"
  done

  # INFO: Monitor refreshes are applied asynchronously; poll briefly and only
  #       claim success if the state actually changed.
  NEW="$CURRENT"
  for _ in 1 2 3; do
    sleep 1
    NEW="$(monitor_state)"
    if [ "$NEW" = "$WANT" ]; then
      break
    fi
  done

  if [ "$NEW" = "$WANT" ]; then
    notify-send "Display Mode" "Screen ''${WANT^}"
  else
    notify-send -u critical "Display Mode" "Failed to switch display mode (wanted: $WANT, got: $NEW)"
  fi
''
