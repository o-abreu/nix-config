{
  pkgs ? import <nixpkgs> { },
  inputs,
  ...
}:
with pkgs;
{
  screenshot = callPackage ./screenshot { };
  presenter = callPackage ./presenter { };
  # INFO: Consumed by `neotest-java`, see the package's own header comment.
  junit-platform-console-standalone = callPackage ./junit-platform-console-standalone { };
  wezterm-floating = callPackage ./wezterm-floating { };
  wfrc = callPackage ./wfrc { };
  # INFO: `asta` CLI from github:allenai/asta-plugins, built via uv2nix so the
  # plugin's `asta-cli` skill finds it on PATH and skips its `uv tool install`.
  asta = callPackage ./asta { inherit inputs; };
  # INFO: himalaya pinned to upstream 3.0.0 for `himalaya mcp` and the 3.x CLI
  # grammar; see the package's own header for the rationale and build cost.
  himalaya = callPackage ./himalaya { inherit inputs; };
  # INFO: `zotero-cli` + `zotero-mcp` from github:54yyyu/zotero-mcp (uv2nix).
  # The bundled `zotero-cli` skill is vendored by tools/zotero.
  zotero-mcp = callPackage ./zotero-mcp { inherit inputs; };
  # INFO: OpenCode MCP shim around `devenv mcp`, silent outside devenv
  # projects. See the package header for the rationale.
  devenv-mcp = callPackage ./devenv-mcp { };
}
