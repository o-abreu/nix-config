# INFO: The `at` job payload for send-later: sends the prepared RFC 822 file
#       through the account that owns its From address (mapped via the
#       runtime account mapping, see ./schedule.nix), keeps the sent copy
#       (himalaya's message.send.save-copy for disroot; Gmail files its
#       own), then removes the queued file. Executed by atd with a minimal
#       environment — never invoked interactively.
{
  pkgs,
  ...
}:
pkgs.writeShellApplication {
  name = "mail-send";
  runtimeInputs = with pkgs; [
    himalaya
    coreutils
    gnugrep
    gnused
    gawk
  ];
  text = ''
    config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}"
    tsv="''${MAIL_ACCOUNTS_TSV:-$config_dir/mail/accounts.tsv}"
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
}
