{config, ...}: {
  programs.ortie.settings.accounts.grace.google = {
    enable = true;
    tokenFile = "${config.xdg.stateHome}/ortie/grace-token.json";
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
        set imap_authenticators = 'oauthbearer:xoauth2'
        set imap_oauth_refresh_command = 'ortie token show -a grace'
        set smtp_user = 'inessentialgrace@gmail.com'
        set smtp_authenticators = 'oauthbearer:xoauth2'
        set smtp_oauth_refresh_command = 'ortie token show -a grace'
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
