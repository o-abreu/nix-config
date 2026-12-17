# INFO: Materializes the per-user account mapping consumed by the mail
#       workflow scripts (From-address → himalaya account name), written
#       next to the screener's list files (`~/.config/neomutt/lists/`).
#       The scripts themselves are system packages in
#       `dendrite/packages/_mail-scripts/`, NOT installed on the user's
#       PATH — the neomutt binds/macros and the timeout-hook reference
#       them inline by store path (see `keymaps/common/neomutt.nix` and
#       `./neomutt.nix`). The account set comes from
#       `home/abreu/_mail/accounts/` (via ./_accounts.nix): adding an
#       account there extends this mapping without edits here.
{
  config,
  lib,
  pkgs,
  ...
}: let
  accounts = import ./_accounts.nix {inherit config lib pkgs;};
in {
  xdg.configFile."mail/accounts.tsv".text =
    lib.concatStringsSep "\n"
    (lib.mapAttrsToList (name: a: "${name}\t${a.address}")
      accounts.himalayaAccounts)
    + "\n";

  home.packages = [
    # INFO: jq for interactive one-off queries against himalaya's JSON
    #       output (envelopes, mailboxes, …); each mail script carries its
    #       own private copy via runtimeInputs.
    pkgs.jq
  ];
}
