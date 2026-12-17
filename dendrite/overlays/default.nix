# INFO: Plain overlays (`final: prev:` and `{inputs}-wrappers`), imported
#       into the NixOS eval by `./nixos.nix` (with easyOverlay's `default`
#       last).
{inputs, ...}: let
  inherit (inputs.nixpkgs) lib;
in {
  flake.overlays = {
    stable-packages = import ./_stable-packages.nix {inherit inputs;};
    firefox-addons = import ./_firefox-addons.nix {inherit inputs;};
    wezterm-plugins = import ./_wezterm-plugins.nix {inherit inputs lib;};
    neotest-nix = inputs.neotest-nix.overlays.default;
    yazi-plugins = inputs.nix-yazi-plugins.overlays.default;
    modifications = lib.composeManyExtensions [
      (import ./_yazi.nix)
      (import ./_snacks.nix)
      (import ./_vim-plugins.nix {inherit inputs lib;})
      (import ./_tuxedo-drivers.nix)
    ];
  };
}
