# INFO: himalaya MCP servers for opencode. himalaya 3.0.0 exposes its
# unified mail API over stdio; only reading tools are listed by default,
# `--allow-write` adds the writes and `--allow-send` the sends. Two servers
# mirror that split so the permission model can too:
#
#   himalaya        read-only  — allow-listed per agent (plan reads)
#   himalaya-write  writes     — build only; denied everywhere else
#
# research/learn need no explicit deny: they inherit the global one below
# (same pattern as context7 and morph-mcp).
{
  config,
  lib,
  ...
}: let
  enabled = config.programs.himalaya.enable;
  # Set together with `programs.himalaya.enable` in `home/abreu/_himalaya.nix`;
  # a null package (the option's default) would break the server command, so
  # fail loudly instead of generating an empty path.
  himalayaPkg =
    let
      pkg = config.programs.himalaya.package;
    in
      if pkg == null
      then throw "opencode mcp himalaya: programs.himalaya.package must be pinned (see pkgs/himalaya and home/abreu/_himalaya.nix)"
      else pkg;
in {
  programs = {
    mcp.servers = lib.mkIf enabled {
      himalaya = {
        type = "local";
        command = "${himalayaPkg}/bin/himalaya";
        args = ["mcp"];
      };
      himalaya-write = {
        type = "local";
        command = "${himalayaPkg}/bin/himalaya";
        args = ["mcp" "--allow-write" "--allow-send"];
      };
    };

    opencode.settings.permission = lib.mkIf enabled {
      # Selectively enabled on a per-agent basis (agents/plan, agents/build).
      "himalaya_*" = "deny";
      "himalaya-write_*" = "deny";
    };
  };
}
