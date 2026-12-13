{inputs, ...}: {
  imports = [./_shell.nix];

  programs.opencode.settings.agent.plan = {
    permission = {
      "context7_*" = "allow";

      # Mail: read-only. The `himalaya` MCP server runs without
      # --allow-write/--allow-send, so it exposes only reading tools (the
      # write server, `himalaya-write_*`, is denied globally in
      # mcp/himalaya.nix). The CLI can act, so bash access to it is denied.
      "himalaya_mailbox_list" = "allow";
      "himalaya_envelope_list" = "allow";
      "himalaya_envelope_search" = "allow";
      "himalaya_message_read" = "allow";
      "himalaya_attachment_list" = "allow";
      "himalaya_attachment_download" = "allow";
      "himalaya_account_capability" = "allow";

      # Skill discovery is plan-only; `../../tools/skill-discovery/default.nix`
      # denies these globally. Staging and removal change what the agent can
      # load, so both still prompt before running.
      skills_discover = "allow";
      skills_install = "ask";
      skills_remove = "ask";
      skill."find-skills" = "allow";
      bash = {
        "skills *" = "allow";
        "himalaya *" = "deny";
        "neomutt *" = "deny";
      };
    };
  };

  xdg.configFile."opencode/skills/context7/SKILL.md".source = "${inputs.upstash-context7}/skills/context7-mcp/SKILL.md";
}
