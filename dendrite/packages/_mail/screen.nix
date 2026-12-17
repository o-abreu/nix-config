# INFO: The HEY-style screener pass: classifies the newest INBOX envelopes
#       of every account (from the runtime account mapping
#       `~/.config/mail/accounts.tsv`, see ./screen-list.nix's header) against
#       the list files (~/.config/neomutt/lists/*.txt) and moves them
#       server-side via himalaya. Senders on `screened_in.txt` stay; without
#       --toscreen everything unmatched stays too, so the default pass is
#       purely reactive. Invoked by neomutt's `S` bind, the `timeout-hook`
#       (cli/mail/neomutt.nix), and the tail-call from mail-screen-list.
{
  pkgs,
  ...
}:
pkgs.writeShellApplication {
  name = "mail-screen";
  runtimeInputs = with pkgs; [
    himalaya
    coreutils
    jq
    gnugrep
  ];
  text = ''
    config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}"
    lists="$config_dir/neomutt/lists"
    tsv="''${MAIL_ACCOUNTS_TSV:-$config_dir/mail/accounts.tsv}"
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
}
