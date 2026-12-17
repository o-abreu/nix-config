{config, ...}: {
  programs.ortie.settings.accounts.usp = {
    default = true;
    google = {
      enable = true;
      tokenFile = "${config.xdg.stateHome}/ortie/usp-token.json";
    };
  };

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
        set imap_authenticators = 'oauthbearer:xoauth2'
        set imap_oauth_refresh_command = 'ortie token show -a usp'
        set smtp_user = 'de_abreu@usp.br'
        set smtp_authenticators = 'oauthbearer:xoauth2'
        set smtp_oauth_refresh_command = 'ortie token show -a usp'
        unset imap_pass
        unset smtp_pass
        macro index,pager A "<save-message>+[Gmail]/All Mail<enter>" "archive (All Mail)"
      '';
    };
    himalaya = {
      enable = true;
      settings.mailbox.alias = {
        archive = "[Gmail]/All Mail";
        junk = "[Gmail]/Spam";
        screened-out = "ScreenedOut";
        feed = "Feed";
        papertrail = "PaperTrail";
        to-screen = "ToScreen";
      };
    };
  };
}
