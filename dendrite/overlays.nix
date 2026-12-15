# INFO: Plain overlays (`final: prev:` and `{inputs}-wrappers`), imported
#       into the NixOS eval by `./nixos.nix` (with easyOverlay's `default`
#       last).
{
  inputs,
  ...
}: {
  flake.overlays = import ../overlays {inherit inputs;};
}
