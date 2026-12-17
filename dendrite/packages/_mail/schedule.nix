# INFO: Send-later via a one-shot `at` job (requires `services.atd.enable`,
#       see `hosts/pioneer2/_features/atd.nix`). Backs the `,l` compose bind
#       in `keymaps/common/neomutt.nix`. Prompts for a time in neomd's
#       syntax (+2h/+30m/+1d/17:30/tomorrow/anything `at` takes), renames the
#       draft written by `<write-fcc>` into the outbox and queues the
#       delivery through ./send.nix. Lazy by design: atd wakes only for the
#       queued moment, and a job scheduled while the laptop is suspended
#       fires late, not lost, on resume.
#
#       The payload is referenced inline (lib.getExe = absolute store path):
#       atd executes jobs with its own minimal PATH, so a bare name would
#       not resolve. A scheduled send that crosses a generation switch keeps
#       firing the schedule-time path (possibly pruned by then) — re-check
#       pending jobs after switches.
{
  lib,
  pkgs,
  mail-send,
  ...
}:
pkgs.writeShellApplication {
  name = "mail-schedule";
  runtimeInputs = with pkgs; [
    at
    coreutils
    gnugrep
    gnused
    gawk
  ];
  text = ''
    config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}"
    tsv="''${MAIL_ACCOUNTS_TSV:-$config_dir/mail/accounts.tsv}"
    outbox="$HOME/.local/state/mail/outbox"
    pending="$outbox/pending.eml"
    # INFO: preservation creates ~/.local/state/mail only at boot; a fresh
    # switch without a reboot would otherwise leave the outbox missing.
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
    [ -f "$tsv" ] || { echo "mail-schedule: account TSV missing at $tsv" >&2; exit 1; }
    from="$(grep -m1 -i '^From:' "$pending" | sed 's/.*<\(.*\)>.*/\1/;t;s/^[^:]*: *//;s/[[:space:]]*$//')"
    account="$(awk -F'\t' -v addr="$from" '$2 == addr {print $1; exit}' "$tsv")"
    [ -n "$account" ] || { echo "mail-schedule: no account sends as '$from'" >&2; exit 1; }

    stamp="$(date +%Y%m%d-%H%M%S)"
    file="$outbox/scheduled-$stamp.eml"
    mv "$pending" "$file"

    printf '%s %s\n' '${lib.getExe mail-send}' "$file" | at "$when" 2>&1
    echo "Scheduled via account '$account': $file"
  '';
}
