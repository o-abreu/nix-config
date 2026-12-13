# INFO: neomutt + himalaya mail stack for abreu. Replaces the Thunderbird TUI
# with a terminal workflow:
#
#   reading/sending  -> neomutt (direct IMAP/SMTP)
#   agents           -> himalaya (CLI + MCP server, see opencode/mcp/himalaya.nix)
#   screener         -> mail-screen: HEY-style lists
#                       (~/.config/neomutt/lists/*.txt, the same format
#                       neomd reuses) applied server-side via himalaya
#   send later       -> `,l` in compose: writes the RFC 822 draft to the
#                       outbox and queues a one-shot `at` job delivered via
#                       himalaya (requires services.atd.enable)
#   OAuth2 (Gmail)   -> ortie, one token provider shared by both clients
#
# Layout follows the repo conventions: the accounts are user-specific, so
# they live here instead of the shared `features/` tree; configuration is
# file-based (Home-Manager), and the scripts are logic-bearing, so they are
# `writeShellApplication`s rather than `wrappers.wrapPackage`s.
{
  config,
  lib,
  pkgs,
  ...
}: let
  # himalaya 3.0.0 from upstream (nixpkgs is on 2.2.1, which has no `mcp`);
  # see pkgs/himalaya for the rationale behind the pin.
  himalaya = pkgs.himalaya;

  ortieStateDir = "${config.xdg.stateHome}/ortie";

  # himalaya account names with their From address. The screener sweeps the
  # INBOX of every account and `mail-send` maps a scheduled draft's From
  # header to the account that owns it.
  mailAccounts = [
    {
      name = "usp";
      address = "de_abreu@usp.br";
    }
    {
      name = "grace";
      address = "inessentialgrace@gmail.com";
    }
    {
      name = "disroot";
      address = "abreu@disroot.org";
    }
  ];

  mailAccountsTsv = pkgs.writeText "mail-accounts.tsv" (
    lib.concatStringsSep "\n" (
      map (a: "${a.name}\t${a.address}") mailAccounts
    )
  );

  # Pimalaya's Google Desktop application (public PKCE client; the secret is
  # documented upstream in the ortie README's Google section and is not
  # confidential). Tokens live in the preserved state dir, so neomutt,
  # himalaya and the scheduled-send jobs can all read them without a keyring.
  ortieGoogleAccount = {tokenFile}: {
    client-id = "<google-oauth-client-id>";
    client-secret.raw = "<google-oauth-client-secret>";
    extras.access_type = "offline";
    auto-refresh = true;
    endpoints = {
      authorization = "https://accounts.google.com/o/oauth2/v2/auth";
      token = "https://oauth2.googleapis.com/token";
      # INFO: no `revocation` — ortie 2.1.0 refuses it (only
      # authorization/device-authorization/token/redirection are accepted);
      # it only serves `ortie token revoke`, which we do not use. The
      # upstream README preset targets a newer ortie.
    };
    # INFO: account-level, not under `endpoints` — ortie refuses a `scopes`
    # field there ("unknown field", verified against ortie 2.1.0).
    scopes = [
      "https://mail.google.com/"
      "https://www.googleapis.com/auth/calendar"
      "https://www.googleapis.com/auth/contacts"
      "https://www.googleapis.com/auth/tasks"
    ];
    storage = {
      read.command = "cat ${tokenFile} 2>/dev/null || true";
      write.command = "umask 077; cat > ${tokenFile}";
    };
  };

  ortieConfig = (pkgs.formats.toml {}).generate "ortie-config.toml" {
    accounts.usp = ortieGoogleAccount {
      tokenFile = "${ortieStateDir}/usp-token.json";
    };
    accounts.grace = ortieGoogleAccount {
      tokenFile = "${ortieStateDir}/grace-token.json";
    };
  };

  # The screener classifies the newest INBOX envelopes of every account
  # against the list files and moves them server-side (IMAP MOVE). Senders on
  # `screened_in.txt` stay in the INBOX; without --toscreen everything
  # unmatched stays too, so the default pass is purely reactive: it sorts out
  # spam, newsletters, receipts and blocked senders as soon as they land on a
  # list. `mail-screen --toscreen` additionally sweeps unknown senders to
  # ToScreen (the neomd approve-first behavior).
  mailScreen = pkgs.writeShellApplication {
    name = "mail-screen";
    runtimeInputs = [
      himalaya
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

      for account in ${lib.concatMapStringsSep " " (a: a.name) mailAccounts}; do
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

  # Backs the neomutt `I`/`O`/`F`/`P`/`$` binds: the piped message carries the
  # sender's address on stdin, the list file is updated, then a
  # classification pass runs immediately.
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

  # `,l` in compose: prompts for a time in neomd's syntax (+2h/+30m/+1d/17:30/
  # tomorrow/anything `at` takes), renames the written draft and queues a
  # one-shot `at` job. Lazy by design: atd wakes only for the queued moment.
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
      account="$(awk -F'\t' -v addr="$from" '$2 == addr {print $1; exit}' ${mailAccountsTsv})"
      [ -n "$account" ] || { echo "mail-schedule: no account sends as '$from'" >&2; exit 1; }

      stamp="$(date +%Y%m%d-%H%M%S)"
      file="$outbox/scheduled-$stamp.eml"
      mv "$pending" "$file"

      # Absolute path: atd executes the job with its own minimal PATH.
      printf '%s %s\n' ${mailSend}/bin/mail-send "$file" | at "$when" 2>&1
      echo "Scheduled via account '$account': $file"
    '';
  };

  # The `at` job payload: sends the prepared RFC 822 file through the account
  # that owns its From address, keeps the sent copy (himalaya's
  # message.send.save-copy for disroot; Gmail files its own), then removes
  # the queued file.
  mailSend = pkgs.writeShellApplication {
    name = "mail-send";
    runtimeInputs = [
      himalaya
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.gnused
      pkgs.gawk
    ];
    text = ''
      file="''${1:?usage: mail-send <message.eml>}"
      [ -s "$file" ] || { echo "mail-send: $file is empty" >&2; exit 1; }

      from="$(grep -m1 -i '^From:' "$file" | sed 's/.*<\(.*\)>.*/\1/;t;s/^[^:]*: *//;s/[[:space:]]*$//')"
      account="$(awk -F'\t' -v addr="$from" '$2 == addr {print $1; exit}' ${mailAccountsTsv})"
      [ -n "$account" ] || { echo "mail-send: no account sends as '$from'" >&2; exit 1; }

      if himalaya -a "$account" message send < "$file"; then
        rm -f -- "$file"
      fi
    '';
  };

  # `a` in compose: yazi as the attachment picker (the same --chooser-file
  # mechanism neomd uses). The script writes a muttrc fragment with `push`
  # lines that the macro sources right after; an empty selection writes only
  # a comment, keeping the source a no-op.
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

      yazi --chooser-file="$chooser" ''${NEOMAIL_PICKER_DIR:-}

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
in {
  # The password resolves at activation; the key must exist in
  # `secrets/users/abreu.yaml` before switching (see TODO.md).
  sops.secrets."mail/disroot" = {};

  accounts.email.accounts.usp = {
    primary = true;
    address = "de_abreu@usp.br";
    realName = "Abreu";
    userName = "de_abreu@usp.br";
    imap = {
      host = "imap.gmail.com";
      port = 993;
      tls.enable = true;
      authentication = "xoauth2";
    };
    smtp = {
      host = "smtp.gmail.com";
      port = 465;
      tls.enable = true;
      authentication = "xoauth2";
    };
    # himalaya derives `mailbox.alias` from `folders`, and its xoauth2
    # `token.command` from `passwordCommand`; neomutt overrides the password
    # path with the OAuth refresh commands in `extraConfig`.
    folders = {
      inbox = "INBOX";
      sent = "[Gmail]/Sent Mail";
      drafts = "[Gmail]/Drafts";
      trash = "[Gmail]/Trash";
    };
    passwordCommand = ["ortie" "token" "show" "-a" "usp"];
    neomutt = {
      enable = true;
      mailboxType = "imap";
      extraMailboxes = [
        {
          name = "Archive";
          mailbox = "[Gmail]/All Mail";
        }
        {
          name = "Spam";
          mailbox = "[Gmail]/Spam";
        }
        {
          name = "ScreenedOut";
          mailbox = "ScreenedOut";
        }
        {
          name = "Feed";
          mailbox = "Feed";
        }
        {
          name = "PaperTrail";
          mailbox = "PaperTrail";
        }
        {
          name = "ToScreen";
          mailbox = "ToScreen";
        }
      ];
      extraConfig = ''
        # OAuth2 via the shared ortie token provider
        set imap_user = 'de_abreu@usp.br'
        set imap_authenticators = 'xoauth2'
        set imap_oauth_refresh_command = 'ortie token show -a usp'
        set smtp_user = 'de_abreu@usp.br'
        set smtp_authenticators = 'xoauth2'
        set smtp_oauth_refresh_command = 'ortie token show -a usp'
        unset imap_pass
        unset smtp_pass
        macro index,pager A "<save-message>+[Gmail]/All Mail<enter>" "archive (All Mail)"
      '';
    };
    himalaya = {
      enable = true;
      settings = {
        mailbox.alias.archive = "[Gmail]/All Mail";
        mailbox.alias.junk = "[Gmail]/Spam";
        mailbox.alias.screened-out = "ScreenedOut";
        mailbox.alias.feed = "Feed";
        mailbox.alias.papertrail = "PaperTrail";
        mailbox.alias.to-screen = "ToScreen";
      };
    };
  };

  accounts.email.accounts.grace = {
    address = "inessentialgrace@gmail.com";
    realName = "Abreu";
    userName = "inessentialgrace@gmail.com";
    imap = {
      host = "imap.gmail.com";
      port = 993;
      tls.enable = true;
      authentication = "xoauth2";
    };
    smtp = {
      host = "smtp.gmail.com";
      port = 465;
      tls.enable = true;
      authentication = "xoauth2";
    };
    folders = {
      inbox = "INBOX";
      sent = "[Gmail]/Sent Mail";
      drafts = "[Gmail]/Drafts";
      trash = "[Gmail]/Trash";
    };
    passwordCommand = ["ortie" "token" "show" "-a" "grace"];
    neomutt = {
      enable = true;
      mailboxType = "imap";
      extraMailboxes = [
        {
          name = "Archive";
          mailbox = "[Gmail]/All Mail";
        }
        {
          name = "Spam";
          mailbox = "[Gmail]/Spam";
        }
        {
          name = "ScreenedOut";
          mailbox = "ScreenedOut";
        }
        {
          name = "Feed";
          mailbox = "Feed";
        }
        {
          name = "PaperTrail";
          mailbox = "PaperTrail";
        }
        {
          name = "ToScreen";
          mailbox = "ToScreen";
        }
      ];
      extraConfig = ''
        # OAuth2 via the shared ortie token provider
        set imap_user = 'inessentialgrace@gmail.com'
        set imap_authenticators = 'xoauth2'
        set imap_oauth_refresh_command = 'ortie token show -a grace'
        set smtp_user = 'inessentialgrace@gmail.com'
        set smtp_authenticators = 'xoauth2'
        set smtp_oauth_refresh_command = 'ortie token show -a grace'
        unset imap_pass
        unset smtp_pass
        macro index,pager A "<save-message>+[Gmail]/All Mail<enter>" "archive (All Mail)"
      '';
    };
    himalaya = {
      enable = true;
      settings = {
        mailbox.alias.archive = "[Gmail]/All Mail";
        mailbox.alias.junk = "[Gmail]/Spam";
        mailbox.alias.screened-out = "ScreenedOut";
        mailbox.alias.feed = "Feed";
        mailbox.alias.papertrail = "PaperTrail";
        mailbox.alias.to-screen = "ToScreen";
      };
    };
  };

  accounts.email.accounts.disroot = {
    address = "abreu@disroot.org";
    realName = "Abreu";
    userName = "abreu@disroot.org";
    imap = {
      host = "disroot.org";
      port = 993;
      tls.enable = true;
      authentication = "plain";
    };
    smtp = {
      host = "disroot.org";
      port = 465;
      tls.enable = true;
      authentication = "plain";
    };
    folders = {
      inbox = "INBOX";
      sent = "Sent";
      drafts = "Drafts";
      trash = "Trash";
    };
    passwordCommand = ["cat" "${config.sops.secrets."mail/disroot".path}"];
    neomutt = {
      enable = true;
      mailboxType = "imap";
      extraMailboxes = [
        {
          name = "Archive";
          mailbox = "Archive";
        }
        {
          name = "ScreenedOut";
          mailbox = "ScreenedOut";
        }
        {
          name = "Feed";
          mailbox = "Feed";
        }
        {
          name = "PaperTrail";
          mailbox = "PaperTrail";
        }
        {
          name = "ToScreen";
          mailbox = "ToScreen";
        }
      ];
      extraConfig = ''
        macro index,pager A "<save-message>+Archive<enter>" "archive"
      '';
    };
    himalaya = {
      enable = true;
      settings = {
        message.send.save-copy = true;
        mailbox.alias.screened-out = "ScreenedOut";
        mailbox.alias.feed = "Feed";
        mailbox.alias.papertrail = "PaperTrail";
        mailbox.alias.to-screen = "ToScreen";
      };
    };
  };

  programs.neomutt = {
    enable = true;
    editor = "nvim";
    unmailboxes = true;
    checkStatsInterval = 90;

    binds = [
      # ABNT home-row rotation (hjkl -> jklç), mirroring nixvim/yazi:
      # k down, l up, j left/back. `ç` is a macro (binds take single-byte
      # keys only), and `j` in the index stays untouched so it cannot quit.
      {
        map = ["index" "browser" "attach"];
        key = "k";
        action = "next-entry";
      }
      {
        map = ["index" "browser" "attach"];
        key = "l";
        action = "previous-entry";
      }
      {
        map = ["browser" "attach"];
        key = "j";
        action = "exit";
      }
      {
        map = ["pager"];
        key = "k";
        action = "next-line";
      }
      {
        map = ["pager"];
        key = "l";
        action = "previous-line";
      }
      {
        map = ["pager"];
        key = "j";
        action = "exit";
      }
      {
        map = ["pager"];
        key = "G";
        action = "bottom";
      }
      {
        map = ["index"];
        key = "G";
        action = "last-entry";
      }
      {
        map = ["index"];
        key = "/";
        action = "limit";
      }
    ];

    macros = [
      # ABNT rotation, macro form for the multi-byte `ç`
      {
        map = ["index"];
        key = "ç";
        action = "<display-message>";
      }
      {
        map = ["pager"];
        key = "ç";
        action = "<next-page>";
      }
      {
        map = ["browser"];
        key = "ç";
        action = "<enter>";
      }
      {
        map = ["attach"];
        key = "ç";
        action = "<view-attach>";
      }
      # gg aliases the single `g`; reserve it as a no-op per neomutt's
      # bind-warnings advice
      {
        map = ["index" "pager"];
        key = "g";
        action = "noop";
      }
      {
        map = ["index" "pager"];
        key = "gg";
        action = "<first-entry>";
      }
      # HEY-style screener, mirroring neomd's keys
      {
        map = ["index" "pager"];
        key = "I";
        action = "<pipe-entry>mail-screen-list in<enter>";
      }
      {
        map = ["index" "pager"];
        key = "O";
        action = "<pipe-entry>mail-screen-list out<enter>";
      }
      {
        map = ["index" "pager"];
        key = "F";
        action = "<pipe-entry>mail-screen-list feed<enter>";
      }
      {
        map = ["index" "pager"];
        key = "P";
        action = "<pipe-entry>mail-screen-list papertrail<enter>";
      }
      {
        map = ["index" "pager"];
        key = "$";
        action = "<pipe-entry>mail-screen-list spam<enter>";
      }
      {
        map = ["index"];
        key = "S";
        action = "<shell-escape>mail-screen 50<enter>";
      }
      # Compose: markdown -> multipart/alternative (text/plain + pandoc HTML)
      # Official macro from neomutt's MIME guide.
      {
        map = ["compose"];
        key = "Y";
        action = "<first-entry><enter-command>set wait_key=no<enter><pipe-entry>pandoc -o /tmp/neomutt-alternative.html<enter><attach-file>/tmp/neomutt-alternative.html<enter><toggle-unlink><toggle-disposition><tag-entry><first-entry><tag-entry><group-alternatives><enter-command>set wait_key=yes<enter><send-message>";
      }
      # Compose: yazi attachment picker
      {
        map = ["compose"];
        key = "a";
        action = "<shell-escape>mail-picker<enter><enter-command>source /tmp/mail-attach.rc<enter>";
      }
      # Compose: send later via `at`
      {
        map = ["compose"];
        key = ",l";
        action = "<shell-escape>rm -f ~/.local/state/mail/outbox/pending.eml<enter><write-fcc>~/.local/state/mail/outbox/pending.eml<enter><shell-escape>mail-schedule<enter>";
      }
    ];

    settings = {
      mailcap_path = "'${config.xdg.configHome}/neomutt/mailcap'";
    };

    extraConfig = ''
      # Render HTML in the pager with numbered links; remote images are never
      # fetched, so tracking (spy) pixels never fire.
      # NOTE: the installed neomutt (20260616) still spells these commands
      # `auto_view`/`alternative_order`; upstream renamed them to
      # `auto-view`/`alternative-order` after this release.
      auto_view text/html
      alternative_order text/plain text/html

      # Replies go out from the address the mail arrived at
      alternates ${lib.concatMapStringsSep " " (a: ''"${a.address}"'') mailAccounts}
      set reverse_name = yes

      # Screener pass on every mail check (reactive; unknown senders stay in
      # the INBOX unless mail-screen runs with --toscreen)
      set timeout = 60
      timeout-hook "mail-screen 25 >/dev/null 2>&1"
    '';
  };

  xdg.configFile = {
    "neomutt/mailcap".text = ''
      text/html; ${pkgs.lynx}/bin/lynx -dump -number_links -width ''${COLUMNS:-80} %s; nametemplate=%s.html; copiousoutput
    '';

    "ortie/config.toml".source = ortieConfig;
  };

  home.packages = [
    himalaya
    mailScreen
    mailScreenList
    mailSchedule
    mailSend
    mailPicker
    pkgs.jq
    pkgs.pandoc
  ];
}
