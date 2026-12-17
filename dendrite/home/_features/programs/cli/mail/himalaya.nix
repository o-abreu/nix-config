{
  config,
  lib,
  pkgs,
  ...
}: let
  accounts = import ./_accounts.nix {inherit config lib pkgs;};
in {
  programs.himalaya.enable = true;

  xdg.configFile."mail/accounts.tsv".text =
    lib.mapAttrsToList (name: a: "${name}\t${a.address}")
    accounts.himalayaAccounts
    |> lib.concatStringsSep "\n"
    |> (l: l + "\n");

  # INFO: jq for interactive one-off queries against himalaya's JSON
  #       output (envelopes, mailboxes, …); each mail script carries its
  #       own private copy via runtimeInputs.
  home.packages = [pkgs.jq];
}
