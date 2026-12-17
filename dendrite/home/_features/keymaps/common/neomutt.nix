# INFO: neomutt workflow binds — nothing tied to the ABNT2 layout. The
# HEY-style screener keys mirror neomd's (`I`/`O`/`F`/`P`/`$`, `S` for a full
# pass); the compose macros cover markdown -> multipart (neomutt's official
# pandoc recipe), the yazi attachment picker, and send-later via `at`. The
# scripts they invoke are system packages in
# `dendrite/packages/_mail-scripts/`, referenced inline by store path (not
# installed on PATH — see `features/programs/cli/mail/scripts.nix`); the
# ABNT2 rotation lives in `keymaps/abnt2/neomutt/movement.nix`.
{
  pkgs,
  ...
}: {
  programs.neomutt.binds = [
    {
      # `l` is freed by the ABNT2 rotation; limit becomes the search muscle
      # memory (`/`, as in neomd).
      map = ["index"];
      key = "/";
      action = "limit";
    }
  ];

  programs.neomutt.macros = [
    {
      map = ["index" "pager"];
      key = "I";
      action = "<pipe-entry>${pkgs.mail-screen-list}/bin/mail-screen-list in<enter>";
    }
    {
      map = ["index" "pager"];
      key = "O";
      action = "<pipe-entry>${pkgs.mail-screen-list}/bin/mail-screen-list out<enter>";
    }
    {
      map = ["index" "pager"];
      key = "F";
      action = "<pipe-entry>${pkgs.mail-screen-list}/bin/mail-screen-list feed<enter>";
    }
    {
      map = ["index" "pager"];
      key = "P";
      action = "<pipe-entry>${pkgs.mail-screen-list}/bin/mail-screen-list papertrail<enter>";
    }
    {
      map = ["index" "pager"];
      key = "$";
      action = "<pipe-entry>${pkgs.mail-screen-list}/bin/mail-screen-list spam<enter>";
    }
    {
      map = ["index"];
      key = "S";
      action = "<shell-escape>${pkgs.mail-screen}/bin/mail-screen 50<enter>";
    }
    # Markdown -> multipart/alternative (text/plain + pandoc HTML); official
    # macro from neomutt's MIME guide.
    {
      map = ["compose"];
      key = "Y";
      action = "<first-entry><enter-command>set wait_key=no<enter><pipe-entry>${pkgs.pandoc}/bin/pandoc -o /tmp/neomutt-alternative.html<enter><attach-file>/tmp/neomutt-alternative.html<enter><toggle-unlink><toggle-disposition><tag-entry><first-entry><tag-entry><group-alternatives><enter-command>set wait_key=yes<enter><send-message>";
    }
    {
      map = ["compose"];
      key = "a";
      action = "<shell-escape>${pkgs.mail-picker}/bin/mail-picker<enter><enter-command>source /tmp/mail-attach.rc<enter>";
    }
    {
      map = ["compose"];
      key = ",l";
      action = "<shell-escape>rm -f ~/.local/state/mail/outbox/pending.eml<enter><write-fcc>~/.local/state/mail/outbox/pending.eml<enter><shell-escape>${pkgs.mail-schedule}/bin/mail-schedule<enter>";
    }
  ];
}
