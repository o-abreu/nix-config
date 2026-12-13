# INFO: The `build` primary agent: full mail access. The read-only `himalaya`
# MCP server and the write-enabled `himalaya-write` one (see
# `mcp/himalaya.nix`), plus the CLI itself; the global denies in mcp/himalaya.nix
# are lifted here.
{
  config,
  lib,
  ...
}: {
  programs.opencode.settings.agent.build = {
    permission = {
      "morph-mcp_edit_file" = lib.mkIf (config.programs.mcp.servers ? morph-mcp) "allow";

      "himalaya_*" = lib.mkIf (config.programs.mcp.servers ? himalaya) "allow";
      "himalaya-write_*" = lib.mkIf (config.programs.mcp.servers ? himalaya-write) "allow";
      bash."himalaya *" = "allow";
    };

    prompt = lib.mkIf (config.programs.mcp.servers ? morph-mcp) "{file:./prompts/morph-mcp_edit_file.md}";
  };
}
