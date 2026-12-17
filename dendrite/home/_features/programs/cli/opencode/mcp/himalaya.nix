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
#
# NOTE: `himalaya mcp` serves ONE account — without `-a` it serves the
# default one (`usp`). That is deliberate for now: the primary inbox is the
# agent surface. Per-account servers (`himalaya -a grace mcp`, …) are a
# small addition to `mcp.servers` below if grace/disroot ever need agent
# access — but the global deny must then widen to `himalaya*` (matching the
# hyphenated server names) in the same change, since these allow-lists rely
# on exact `himalaya_<tool>` prefixes overriding the deny.
{
  config,
  lib,
  ...
}: let
  enabled = config.programs.himalaya.enable;
  # Set together with `programs.himalaya.enable` in
  # `home/features/programs/cli/mail/himalaya.nix`;
  # a null package (the option's default) would break the server command, so
  # fail loudly instead of generating an empty path.
  himalayaPkg =
    let
      pkg = config.programs.himalaya.package;
    in
      if pkg == null
      then throw "opencode mcp himalaya: programs.himalaya.package must be pinned (see pkgs/himalaya; set in features/programs/cli/mail/himalaya.nix)"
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
