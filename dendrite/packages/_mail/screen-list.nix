# INFO: Backs neomutt's screener classification binds (`I`/`O`/`F`/`P`/`$`,
#       see `home/_features/keymaps/common/neomutt.nix`): the piped message
#       carries the sender's address on stdin, the target list file is
#       updated (approving a sender removes it from every other list, as the
#       screener workflow expects), then a classification pass runs
#       immediately via mail-screen (referenced inline — the scripts are not
#       on the interactive PATH).
{
  lib,
  pkgs,
  mail-screen,
  ...
}:
pkgs.writeShellApplication {
  name = "mail-screen-list";
  runtimeInputs = with pkgs; [
    coreutils
    gnugrep
    gnused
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

    exec ${lib.getExe mail-screen} 25
  '';
}
