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
        junit-platform-console-standalone = callPackage ./_junit-platform-console-standalone {};
        wezterm-floating = callPackage ./_wezterm-floating {};
        wfrc = callPackage ./_wfrc {};
        asta = callPackage ./_asta {inherit inputs;};
        himalaya = callPackage ./_himalaya {inherit inputs;};
        inherit
          (callPackage ./_mail {})
          mail-picker
          mail-screen
          mail-screen-list
          mail-schedule
          mail-send
          ;
        zotero-mcp = callPackage ./_zotero-mcp {inherit inputs;};
        devenv-mcp = callPackage ./_devenv-mcp {};
      };

      # NOTE: the generated overlay evaluates these against the overlays applied
      # *before* it, so the consumer applies `default` last.
      overlayAttrs = config.packages;
    };
}
