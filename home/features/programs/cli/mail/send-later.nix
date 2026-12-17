# INFO: Send-later via a one-shot `at` job (requires
# `services.atd.enable`, see hosts/pioneer2/features/atd.nix). Backs the
# `,l` compose bind in `keymaps/common/neomutt.nix`.
#
# `mail-schedule` prompts for a time in neomd's syntax (+2h/+30m/+1d/17:30/
# tomorrow/anything `at` takes), renames the draft written by `<write-fcc>`
# into the outbox and queues the delivery. Lazy by design: atd wakes only
# for the queued moment, and a job scheduled while the laptop is suspended
# fires late, not lost, on resume.
#
# `mail-send` is the `at` job payload: it sends the prepared RFC 822 file
# through the account that owns its From address (mapped via ./_accounts.nix),
# keeps the sent copy (himalaya's message.send.save-copy for disroot; Gmail
# files its own), then removes the queued file.
{
  config,
  lib,
  pkgs,
  ...
}: let
  accounts = import ./_accounts.nix {inherit config lib pkgs;};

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
      outbox="$HOME/.local/state/mail/outbox"
      pending="$outbox/pending.eml"
      mkdir -p "$outbox"

      printf 'Send later (+2h/+30m/+1d/17:30/tomorrow/…): '
      read -r when
      [ -n "$when" ] || exit 1
      case "$when" in
        +*h) when="now + ''${when#+} hours" ;;
        +*m) when="now + ''${when#+} minutes" ;;
        +*d) when="now + ''${when#+} days" ;;
      esac

      [ -s "$pending" ] || { echo "mail-schedule: $pending is empty" >&2; exit 1; }
      from="$(grep -m1 -i '^From:' "$pending" | sed 's/.*<\(.*\)>.*/\1/;t;s/^[^:]*: *//;s/[[:space:]]*$//')"
      account="$(awk -F'\t' -v addr="$from" '$2 == addr {print $1; exit}' ${accounts.tsv})"
      [ -n "$account" ] || { echo "mail-schedule: no account sends as '$from'" >&2; exit 1; }

      stamp="$(date +%Y%m%d-%H%M%S)"
      file="$outbox/scheduled-$stamp.eml"
      mv "$pending" "$file"

      # Absolute path: atd executes the job with its own minimal PATH.
      printf '%s %s\n' ${mailSend}/bin/mail-send "$file" | at "$when" 2>&1
      echo "Scheduled via account '$account': $file"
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
      file="''${1:?usage: mail-send <message.eml>}"
      [ -s "$file" ] || { echo "mail-send: $file is empty" >&2; exit 1; }

      from="$(grep -m1 -i '^From:' "$file" | sed 's/.*<\(.*\)>.*/\1/;t;s/^[^:]*: *//;s/[[:space:]]*$//')"
      account="$(awk -F'\t' -v addr="$from" '$2 == addr {print $1; exit}' ${accounts.tsv})"
      [ -n "$account" ] || { echo "mail-send: no account sends as '$from'" >&2; exit 1; }

      if himalaya -a "$account" message send < "$file"; then
        rm -f -- "$file"
      fi
    '';
  };
in {
  home.packages = [
    mailSchedule
    mailSend
  ];
}
