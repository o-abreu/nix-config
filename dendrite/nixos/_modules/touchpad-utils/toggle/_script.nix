{ cfg }:
# bash
''
  DEVICE="${cfg.name}"

  # INFO: Hyprland identifies devices by a normalized name: lowercase with
  #       spaces replaced by dashes (e.g. `htix5288:00-36b6:c001-touchpad`).
  #       The Lua config engine (Hyprland >= 0.56) rejects `hyprctl keyword`
  #       and does not expose per-device options through `hyprctl getoption`,
  #       so the write goes through `hl.device` and the state is tracked in a
  #       file under XDG_RUNTIME_DIR, whose lifetime matches the compositor's
  #       (a fresh session starts with the device enabled, so no stale state).
  #       Known desync: `hyprctl reload` resets device configs to their static
  #       values while the state file survives.
  NORMALIZED=$(printf '%s' "$DEVICE" | tr '[:upper:]' '[:lower:]' | tr ' ' '-')

  STATE_FILE="''${XDG_RUNTIME_DIR:-/tmp}/touchpad-toggle.state"

  if [ -f "$STATE_FILE" ]; then
    STATE=$(cat "$STATE_FILE")
  else
    STATE=1
  fi

  NEW=$((1 - STATE))

  if hyprctl eval "hl.device({ name = '$NORMALIZED', enabled = $NEW })" >/dev/null 2>&1; then
    :
  else
    # INFO: Legacy fallback for Hyprland builds with the classic config parser.
    hyprctl keyword "device[$NORMALIZED]:enabled" "$NEW" >/dev/null
  fi

  printf '%s\n' "$NEW" > "$STATE_FILE"

  if [ "$NEW" = 1 ]; then
    notify-send "Touchpad" "Enabled"
  else
    notify-send "Touchpad" "Disabled"
  fi
''
