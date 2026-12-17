# INFO: Packages and the easyOverlay default overlay. `overlayAttrs`
#       derives `flake.overlays.default` from these, so `nix build .#<pkg>`
#       and `pkgs.<pkg>` cannot drift apart. The `default` overlay is applied
#       last in the NixOS eval (see `./nixos.nix`).
{inputs, ...}: {
  perSystem = {
    pkgs,
    config,
    ...
  }:
    with pkgs; {
      packages = {
        screenshot = callPackage ./_screenshot {};
        presenter = callPackage ./_presenter {};
        # INFO: Consumed by `neotest-java`, see the package's own header comment.
        junit-platform-console-standalone = callPackage ./_junit-platform-console-standalone {};
        wezterm-floating = callPackage ./_wezterm-floating {};
        wfrc = callPackage ./_wfrc {};
        # INFO: `asta` CLI from github:allenai/asta-plugins, built via uv2nix so the
        # plugin's `asta-cli` skill finds it on PATH and skips its `uv tool install`.
        asta = callPackage ./_asta {inherit inputs;};
        # INFO: himalaya pinned to upstream 3.0.0 for `himalaya mcp` and the 3.x CLI
        # grammar; see the package's own header for the rationale and build cost.
        himalaya = callPackage ./_himalaya {inherit inputs;};
        # INFO: The mail workflow scripts (mail-screen/-list, mail-schedule,
        # mail-send, mail-picker): user-agnostic — accounts resolve at runtime
        # from `~/.config/neomutt/accounts.tsv`, generated per user by
        # `home/_features/programs/cli/mail/scripts.nix`.
        inherit
          (callPackage ./_mail-scripts {})
          mail-picker
          mail-screen
          mail-screen-list
          mail-schedule
          mail-send
          ;
        # INFO: `zotero-cli` + `zotero-mcp` from github:54yyyu/zotero-mcp (uv2nix).
        # The bundled `zotero-cli` skill is vendored by tools/zotero.
        zotero-mcp = callPackage ./_zotero-mcp {inherit inputs;};
        # INFO: OpenCode MCP shim around `devenv mcp`, silent outside devenv
        # projects. See the package header for the rationale.
        devenv-mcp = callPackage ./_devenv-mcp {};
      };

      # NOTE: the generated overlay evaluates these against the overlays applied
      # *before* it, so the consumer applies `default` last.
      overlayAttrs = config.packages;
    };
}
