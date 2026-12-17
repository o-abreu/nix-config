# INFO: The mail workflow scripts backing neomutt's binds/macros in
#       `home/_features/keymaps/common/neomutt.nix` (screener keys, compose
#       attachment picker, send-later). System-level packages on purpose:
#       they resolve the account set at RUNTIME from
#       `~/.config/neomutt/accounts.tsv` (From-address → himalaya account
#       name, generated per user by
#       `home/_features/programs/cli/mail/scripts.nix` next to the
#       screener's list files), so one build serves every user of the mail
#       feature — build-time account interpolation would bake a single
#       user's accounts into a shared package. Override the TSV location
#       with MAIL_ACCOUNTS_TSV.
{
  pkgs,
  ...
}: let
  mailPicker = pkgs.writeShellApplication {
    name = "mail-picker";
    runtimeInputs = [
      pkgs.yazi
      pkgs.coreutils
    ];
    text = ''
      rc="/tmp/mail-attach.rc"
      chooser="$(mktemp)"
      trap 'rm -f "$chooser"' EXIT

      # INFO: The dir is passed as yazi's positional argument only when set —
      #       quoting the expansion unconditionally would hand yazi an
      #       empty-string path. (SC2086 blocks the writeShellApplication
      #       build via shellcheck.)
      if [ -n "''${NEOMAIL_PICKER_DIR:-}" ]; then
        yazi --chooser-file="$chooser" "$NEOMAIL_PICKER_DIR"
      else
        yazi --chooser-file="$chooser"
      fi

      {
        echo '# mail-picker: attach commands (sourced by the compose macro)'
        if [ -s "$chooser" ]; then
          while IFS= read -r path; do
            [ -n "$path" ] || continue
            path="$(realpath -e "$path")" || continue
            printf 'push "<attach-file>%s<enter>"\n' "$path"
          done < "$chooser"
        fi
      } > "$rc"
    '';
  };

  mailScreen = pkgs.writeShellApplication {
    name = "mail-screen";
    runtimeInputs = [
      pkgs.himalaya
      pkgs.coreutils
      pkgs.jq
      pkgs.gnugrep
    ];
    text = ''
      config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}"
      lists="$config_dir/neomutt/lists"
      tsv="''${MAIL_ACCOUNTS_TSV:-$config_dir/neomutt/accounts.tsv}"
      page_size="''${1:-25}"
      toscreen=false
      [ "''${2:-}" = "--toscreen" ] && toscreen=true

      [ -f "$tsv" ] || { echo "mail-screen: account TSV missing at $tsv" >&2; exit 1; }
      mkdir -p "$lists"

      cut -f1 "$tsv" | sort -u | while IFS= read -r account; do
        # Create the sorting targets once; a duplicate create errors, which
        # we ignore.
        for mailbox in ScreenedOut Feed PaperTrail ToScreen; do
          himalaya -a "$account" mailbox create "$mailbox" >/dev/null 2>&1 || true
        done

        # A backend that refuses one envelope still lists the rest, exiting
        # 3; the pipeline result is best-effort, so keep going.
        (
          himalaya -a "$account" envelope list --page-size "$page_size" --json |
            jq -r '.envelopes[]? | [.id, (.from[0].email // "")] | @tsv'
        ) |
          while IFS=$'\t' read -r id from; do
            [ -n "$id" ] && [ -n "$from" ] || continue
            target=""
            if grep -qiFx "$from" "$lists/screened_in.txt" 2>/dev/null; then
              continue
            elif grep -qiFx "$from" "$lists/spam.txt" 2>/dev/null; then
              target=junk
            elif grep -qiFx "$from" "$lists/screened_out.txt" 2>/dev/null; then
              target=ScreenedOut
            elif grep -qiFx "$from" "$lists/feed.txt" 2>/dev/null; then
              target=Feed
            elif grep -qiFx "$from" "$lists/papertrail.txt" 2>/dev/null; then
              target=PaperTrail
            elif [ "$toscreen" = true ]; then
              target=ToScreen
            fi
            if [ -n "$target" ]; then
              himalaya -a "$account" message move --to "$target" "$id" >/dev/null
            fi
          done
      done
    '';
  };

  mailScreenList = pkgs.writeShellApplication {
    name = "mail-screen-list";
    runtimeInputs = [
      mailScreen
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.gnused
    ];
    text = ''
      config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}"
      lists="$config_dir/neomutt/lists"
      case "''${1:-}" in
        in)         file="screened_in.txt"  ;;
        out)        file="screened_out.txt" ;;
        feed)       file="feed.txt"         ;;
        papertrail) file="papertrail.txt"   ;;
        spam)       file="spam.txt"         ;;
        *)
          echo "usage: mail-screen-list <in|out|feed|papertrail|spam> < message" >&2
          exit 2
          ;;
      esac

      from="$(grep -m1 -i '^From: ' | sed 's/.*<\(.*\)>.*/\1/;t;s/^[^:]*: *//;s/[[:space:]]*$//')"
      if [ -z "$from" ]; then
        echo "mail-screen-list: no sender on stdin" >&2
        exit 1
      fi

      mkdir -p "$lists"
      touch "$lists/screened_in.txt" "$lists/screened_out.txt" "$lists/feed.txt" "$lists/papertrail.txt" "$lists/spam.txt"
      # Approving (in) removes the sender from every other list; every other
      # list removes it from screened_in, as the screener workflow expects.
      for other in screened_in.txt screened_out.txt feed.txt papertrail.txt spam.txt; do
        if [ "$other" != "$file" ]; then
          grep -viFx "$from" "$lists/$other" 2>/dev/null > "$lists/$other.tmp" || true
          mv "$lists/$other.tmp" "$lists/$other"
        fi
      done
      grep -qiFx "$from" "$lists/$file" 2>/dev/null || printf '%s\n' "$from" >> "$lists/$file"

      exec mail-screen 25
    '';
  };

  mailSend = pkgs.writeShellApplication {
    name = "mail-send";
    runtimeInputs = [
      pkgs.himalaya
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.gnused
      pkgs.gawk
    ];
    text = ''
      config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}"
      tsv="''${MAIL_ACCOUNTS_TSV:-$config_dir/neomutt/accounts.tsv}"
      file="''${1:?usage: mail-send <message.eml>}"
      [ -s "$file" ] || { echo "mail-send: $file is empty" >&2; exit 1; }
      [ -f "$tsv" ] || { echo "mail-send: account TSV missing at $tsv" >&2; exit 1; }

      from="$(grep -m1 -i '^From:' "$file" | sed 's/.*<\(.*\)>.*/\1/;t;s/^[^:]*: *//;s/[[:space:]]*$//')"
      account="$(awk -F'\t' -v addr="$from" '$2 == addr {print $1; exit}' "$tsv")"
      [ -n "$account" ] || { echo "mail-send: no account sends as '$from'" >&2; exit 1; }

      if himalaya -a "$account" message send < "$file"; then
        rm -f -- "$file"
      fi
    '';
  };

  mailSchedule = pkgs.writeShellApplication {
    name = "mail-schedule";
    runtimeInputs = [
      pkgs.at
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.gnused
      pkgs.gawk
    ];
    text = ''
      config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}"
      tsv="''${MAIL_ACCOUNTS_TSV:-$config_dir/neomutt/accounts.tsv}"
      outbox="$HOME/.local/state/mail/outbox"
      pending="$outbox/pending.eml"

      printf 'Send later (+2h/+30m/+1d/17:30/tomorrow/…): '
      read -r when
      [ -n "$when" ] || exit 1
      case "$when" in
        +*h) when="now + ''${when#+} hours" ;;
        +*m) when="now + ''${when#+} minutes" ;;
        +*d) when="now + ''${when#+} days" ;;
      esac

      [ -s "$pending" ] || { echo "mail-schedule: $pending is empty" >&2; exit 1; }
      [ -f "$tsv" ] || { echo "mail-schedule: account TSV missing at $tsv" >&2; exit 1; }
      from="$(grep -m1 -i '^From:' "$pending" | sed 's/.*<\(.*\)>.*/\1/;t;s/^[^:]*: *//;s/[[:space:]]*$//')"
      account="$(awk -F'\t' -v addr="$from" '$2 == addr {print $1; exit}' "$tsv")"
      [ -n "$account" ] || { echo "mail-schedule: no account sends as '$from'" >&2; exit 1; }

      stamp="$(date +%Y%m%d-%H%M%S)"
      file="$outbox/scheduled-$stamp.eml"
      mv "$pending" "$file"

      # INFO: Absolute path — atd executes the payload with its own minimal
      #       PATH. The per-user HM profile bin is a stable symlink updated
      #       by every switch (never GC'd), unlike a store path baked at
      #       schedule time; the `command -v` fallback covers environments
      #       without the NixOS HM integration.
      send_bin="/etc/profiles/per-user/$(id -un)/bin/mail-send"
      [ -x "$send_bin" ] || send_bin="$(command -v mail-send)"
      printf '%s %s\n' "$send_bin" "$file" | at "$when" 2>&1
      echo "Scheduled via account '$account': $file"
    '';
  };
in {
  mail-picker = mailPicker;
  mail-screen = mailScreen;
  mail-screen-list = mailScreenList;
  mail-schedule = mailSchedule;
  mail-send = mailSend;
}
