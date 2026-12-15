# INFO: The development shell (`nix develop`). `shell.nix` keeps its own
#       default for `experimentalFeatures` so it also works standalone via
#       `nix-shell ./shell.nix`, but reads the shared helper by path.
{
  inputs,
  ...
}: {
  perSystem = {pkgs, ...}: {
    devShells = import ../shell.nix {inherit pkgs;};
  };
}
