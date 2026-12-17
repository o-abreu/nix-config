# INFO: Himalaya pinned to upstream 3.0.0 instead of nixpkgs' 2.2.1
# (2026-10-02). This lives in `pkgs/` — rather than being imported from the
# flake input at each consumer — so the pin has a single definition:
#
#   * Only 3.0.0 (2026-11-26) ships the `himalaya mcp` stdio server the
#     opencode agents consume (`mcp/himalaya.nix`): read-only by default,
#     with `--allow-write`/`--allow-send` opt-ins.
#   * The mail configuration is written against the 3.x CLI grammar, which
#     refuses unknown keys (`home/abreu/_mail/accounts/`,
#     `home/features/programs/cli/mail/`); mixing a 2.x binary under it
#     would break at first connection.
#   * One input bump (`nix flake update himalaya`) moves every consumer:
#     neomutt's screener/send-later scripts
#     (`home/features/programs/cli/mail/{screener,send-later}.nix`
#     runtimeInputs) and the MCP servers.
#
# Costs to know about: the upstream flake builds from source against its own
# nixpkgs-26.05 + fenix toolchain with no substituters, so the first build
# compiles the crate tree locally (~193 derivations, one-time per bump).
{
  inputs,
  pkgs,
  ...
}:
inputs.himalaya.packages.${pkgs.system}.default
