# INFO: The mail workflow scripts backing neomutt's binds/macros in
#       `home/_features/keymaps/common/neomutt.nix` (screener keys, compose
#       attachment picker, send-later). System-level packages on purpose:
#       they resolve the account set at RUNTIME from
#       `~/.config/mail/accounts.tsv` (From-address → himalaya account
#       name, generated per user by
#       `home/_features/programs/cli/mail/himalaya.nix` next to the
#       screener's list files), so one build serves every user of the mail
#       feature — build-time account interpolation would bake a single
#       user's accounts into a shared package. Override the TSV location
#       with MAIL_ACCOUNTS_TSV. One file per script (bare derivations);
#       sibling references thread through callPackage args — the perSystem
#       package set cannot see this directory's own attrs (the `default`
#       overlay evaluates them against the overlays before it), so
#       `pkgs.mail-screen` inside screen-list.nix would not resolve.
{callPackage, ...}: let
  mail-screen = callPackage ./screen.nix {};
  mail-send = callPackage ./send.nix {};
in {
  inherit mail-screen mail-send;
  mail-picker = callPackage ./picker.nix {};
  mail-screen-list = callPackage ./screen-list.nix {inherit mail-screen;};
  mail-schedule = callPackage ./schedule.nix {inherit mail-send;};
}
