# INFO: Packages and the easyOverlay default overlay. `overlayAttrs`
#       derives `flake.overlays.default` from these, so `nix build .#<pkg>`
#       and `pkgs.<pkg>` cannot drift apart. The `default` overlay is applied
#       last in the NixOS eval (see `./nixos.nix`).
{
  inputs,
  ...
}: {
  perSystem = {
    pkgs,
    config,
    ...
  }: {
    packages = import ../pkgs {inherit pkgs inputs;};

    # NOTE: the generated overlay evaluates these against the overlays applied
    # *before* it, so the consumer applies `default` last.
    overlayAttrs = config.packages;
  };
}
