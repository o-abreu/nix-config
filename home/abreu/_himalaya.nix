# INFO: himalaya CLI for abreu — the agent-side mail vehicle. The neomutt
# module (`../abreu/_neomutt.nix`) owns the `accounts.email.accounts`
# declaration; this module only attaches himalaya client settings to those
# accounts, so both clients stay fed from one declaration.
#
# The package is pinned to upstream 3.0.0 (see `pkgs/himalaya`): the `himalaya
# mcp` stdio server the agents consume exists only there, and 3.x refuses
# unknown configuration keys, so the settings generated from the shared
# accounts (`../abreu/_neomutt.nix`) follow the 3.x grammar.
{
  pkgs,
  ...
}: {
  programs.himalaya = {
    enable = true;
    package = pkgs.himalaya;
  };
}
