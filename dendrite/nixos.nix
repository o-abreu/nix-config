# INFO: The shared NixOS aggregate: system-wide module imports and the
#       common module trees that every host (dendrite/hosts/*.nix) gets via
#       `dendrite/hosts.nix`. Flake-level values (overlays) are closed over
#       here rather than passed through specialArgs.
{
  inputs,
  config,
  lib,
  ...
}: let
  # INFO: `default` is easyOverlay's package overlay. easyOverlay evaluates the
  # per-system packages against the overlays applied *before* it, so it has to
  # come last to see `stable-packages`, `firefox-addons`, `wezterm-plugins`,
  # etc. (attr-name sorting would otherwise put it first).
  overlays = config.flake.overlays;
in {
  dendrite.nixos = {
    lib,
    inputs,
    ...
  }: {
    imports = [
      inputs.sops-nix.nixosModules.sops # Secrets management module
      inputs.preservation.nixosModules.default # Impermanence module
      inputs.nix-index-database.nixosModules.nix-index # Access to "comma" tool

      (inputs.import-tree [
        ../hosts/common
        ../modules/nixos
      ])
    ];

    nixpkgs.overlays =
      lib.attrValues (builtins.removeAttrs overlays ["default"])
      ++ [overlays.default];
  };
}
