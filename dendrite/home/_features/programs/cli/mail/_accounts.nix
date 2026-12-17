# INFO: Shared account derivation for the mail feature modules. The
# underscore prefix keeps import-tree from loading this file as a module —
# siblings import it explicitly. `config.accounts.email.accounts` (declared
# in `home/abreu/_mail/accounts/`) is the single source of truth: adding an account
# there extends the screener sweep, the From→account mapping and `alternates`
# without edits in this directory.
{
  config,
  lib,
  pkgs,
  ...
}: let
  himalayaAccounts = lib.filterAttrs (_: a: a.himalaya.enable) config.accounts.email.accounts;
  neomuttAccounts = lib.filterAttrs (_: a: a.neomutt.enable) config.accounts.email.accounts;
in {
  inherit himalayaAccounts neomuttAccounts;
}
