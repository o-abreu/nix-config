# INFO: Installs the mail workflow scripts — defined in
#       `dendrite/packages/_mail-scripts/` (system packages, shared by every
#       user of this feature) — and materializes the per-user account
#       mapping they resolve at runtime: From-address → himalaya account
#       name, written next to the screener's list files
#       (`~/.config/neomutt/lists/`). The account set comes from
#       `home/abreu/_mail/accounts/` (via ./_accounts.nix): adding an
#       account there extends this mapping without edits here. The
#       neomutt binds/macros that invoke the scripts resolve via PATH
#       (see `keymaps/common/neomutt.nix`).
{
  config,
  lib,
  pkgs,
  ...
}: let
  accounts = import ./_accounts.nix {inherit config lib pkgs;};
in {
  xdg.configFile."neomutt/accounts.tsv".text =
    lib.concatStringsSep "\n"
    (lib.mapAttrsToList (name: a: "${name}\t${a.address}")
      accounts.himalayaAccounts)
    + "\n";

  home.packages = with pkgs; [
    mail-screen
    mail-screen-list
    mail-schedule
    mail-send
    mail-picker
    # INFO: jq rides along for ad-hoc envelope queries; the scripts carry
    #       their own via runtimeInputs.
    jq
  ];
}
