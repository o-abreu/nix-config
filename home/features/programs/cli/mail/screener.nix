# INFO: The HEY-style screener: two scripts backing neomutt's
# `I`/`O`/`F`/`P`/`$` binds (see `keymaps/common/neomutt.nix`).
#
# `mail-screen` classifies the newest INBOX envelopes of every account
# against the list files (~/.config/neomutt/lists/*.txt, the same format
# neomd reuses) and moves them server-side via himalaya (IMAP MOVE). Senders
# on `screened_in.txt` stay in the INBOX; without --toscreen everything
# unmatched stays too, so the default pass is purely reactive: it sorts out
# spam, newsletters, receipts and blocked senders as soon as they land on a
# list. `mail-screen --toscreen` additionally sweeps unknown senders to
# ToScreen (the neomd approve-first behavior).
#
# `mail-screen-list` backs the binds: the piped message carries the sender's
# address on stdin, the list file is updated, then a classification pass
# runs immediately.
#
# Triggered reactively by neomutt's `timeout-hook` while the client is open.
{
  config,
  lib,
  pkgs,
  ...
}: let
  accounts = import ./_accounts.nix {inherit config lib pkgs;};

  mailScreen = pkgs.writeShellApplication {
    name = "mail-screen";
    runtimeInputs = [
      pkgs.himalaya
      pkgs.coreutils
      pkgs.jq
      pkgs.gnugrep
    ];
    text = ''
      lists="$HOME/.config/neomutt/lists"
      page_size="''${1:-25}"
      toscreen=false
      [ "''${2:-}" = "--toscreen" ] && toscreen=true

      mkdir -p "$lists"

      for account in ${lib.concatStringsSep " " accounts.names}; do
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
      lists="$HOME/.config/neomutt/lists"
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
in {
  home.packages = [
    mailScreen
    mailScreenList
    pkgs.jq
  ];
}
