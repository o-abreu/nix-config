# INFO: Mail accounts and authentication for abreu — the personal half of the
# mail stack, and the single source of truth for everything address- or
# credential-specific:
#
#   accounts.email.accounts  -> the three accounts; every consumer derives
#                               from this declaration (the client modules in
#                               `features/programs/cli/mail/`, the screener's
#                               account sweep, `alternates`, the From→account
#                               mapping of scheduled sends)
#   ortie                    -> the shared OAuth2 token provider for the two
#                               Gmail accounts; neomutt, himalaya and the
#                               scheduled-send jobs read its tokens from the
#                               preserved state dir without a keyring (see
#                               `pkgs/himalaya` for the himalaya pin and
#                               `opencode/mcp/himalaya.nix` for the agents)
#   sops                     -> the Disroot password
#
# The clients and their scripts live in `features/programs/cli/mail/`; the
# keybinds in `features/keymaps/{abnt2,common}/neomutt*`.
{
  config,
  pkgs,
  ...
}: let
  ortieStateDir = "${config.xdg.stateHome}/ortie";

  # Thunderbird's Google OAuth registration — a *verified* app (no
  # unverified-app block, no user cap), taken verbatim from Thunderbird's
  # shipped source (`mailnews/base/src/OAuth2Providers.sys.mjs` in
  # comm-central). The Workspace account (`usp.br`) already allowed exactly
  # this client when Thunderbird used OAuth2 on it. Public desktop client:
  # the "secret" is an identifier, not an authenticator (RFC 8252).
  # CAVEAT: Mozilla rotates these credentials occasionally — when auth starts
  # failing with `invalid_client` after a Thunderbird update, re-fetch the
  # pair from that file and bump it here.
  ortieGoogleAccount = tokenFile: {
    client-id = "REDACTED-GOOGLE-CLIENT-ID";
    client-secret.raw = "REDACTED-GOOGLE-CLIENT-SECRET";

    extras.access_type = "offline";
    auto-refresh = true;
    endpoints = {
      authorization = "https://accounts.google.com/o/oauth2/v2/auth";
      token = "https://oauth2.googleapis.com/token";
    };
    # INFO: account-level, not under `endpoints` — ortie refuses a `scopes`
    # field there ("unknown field", verified against ortie 2.1.0). Mail only:
    # the smallest scope set the neomutt/himalaya stack needs.
    scopes = [
      "https://mail.google.com/"
    ];
    storage = {
      read.command = "cat ${tokenFile} 2>/dev/null || true";
      write.command = "umask 077; cat > ${tokenFile}";
    };
  };

  ortieConfig = (pkgs.formats.toml {}).generate "ortie-config.toml" {
    accounts = {
      usp = ortieGoogleAccount "${ortieStateDir}/usp-token.json";
      grace = ortieGoogleAccount "${ortieStateDir}/grace-token.json";
    };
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
        {name = "Archive"; mailbox = "[Gmail]/All Mail";}
        {name = "Spam"; mailbox = "[Gmail]/Spam";}
        {name = "ScreenedOut"; mailbox = "ScreenedOut";}
        {name = "Feed"; mailbox = "Feed";}
        {name = "PaperTrail"; mailbox = "PaperTrail";}
        {name = "ToScreen"; mailbox = "ToScreen";}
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
        {name = "Archive"; mailbox = "[Gmail]/All Mail";}
        {name = "Spam"; mailbox = "[Gmail]/Spam";}
        {name = "ScreenedOut"; mailbox = "ScreenedOut";}
        {name = "Feed"; mailbox = "Feed";}
        {name = "PaperTrail"; mailbox = "PaperTrail";}
        {name = "ToScreen"; mailbox = "ToScreen";}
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
        {name = "Archive"; mailbox = "Archive";}
        {name = "ScreenedOut"; mailbox = "ScreenedOut";}
        {name = "Feed"; mailbox = "Feed";}
        {name = "PaperTrail"; mailbox = "PaperTrail";}
        {name = "ToScreen"; mailbox = "ToScreen";}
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

  xdg.configFile."ortie/config.toml".source = ortieConfig;
}
