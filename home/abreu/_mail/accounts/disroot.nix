{config, ...}: {
  sops.secrets."mail/disroot" = {};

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
        mailbox.alias = {
          screened-out = "ScreenedOut";
          feed = "Feed";
          papertrail = "PaperTrail";
          to-screen = "ToScreen";
        };
      };
    };
  };
}
