# INFO: himalaya CLI for abreu — the agent-side mail vehicle. The neomutt
# module (`../abreu/_neomutt.nix`) owns the `accounts.email.accounts`
# declaration; this module only attaches himalaya client settings to those
# accounts, so both clients stay fed from one declaration.
#
# himalaya is pinned to 3.0.0 from upstream (see flake.nix): the `himalaya
# mcp` stdio server the agents consume exists only there, and 3.x refuses
# unknown configuration keys, so the settings below follow the 3.x grammar.
{
  inputs,
  pkgs,
  ...
}: {
  programs.himalaya = {
    enable = true;
    package = inputs.himalaya.packages.${pkgs.system}.default;
  };
}
