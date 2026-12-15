# INFO: himalaya client enable — the agent-side mail vehicle. The agents
# consume it through the MCP servers in `../opencode/mcp/himalaya.nix`; the
# pin to upstream 3.0.0 and its rationale live in `pkgs/himalaya`. The
# per-account settings derive from `home/abreu/_mail/accounts/` (the HM himalaya
# module builds `mailbox.alias` from `folders` and the SASL blocks from
# `authentication` + `passwordCommand`).
{pkgs, ...}: {
  programs.himalaya = {
    enable = true;
    package = pkgs.himalaya;
  };
}
