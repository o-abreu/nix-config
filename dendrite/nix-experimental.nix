# INFO: The NixOS `nix` module, transcribed from the old
#       `hosts/common/global/nix.nix`. Lives at the top level so it can close
#       over the shared experimental-features list; the inner NixOS module
#       still uses `inputs` for the registry.
{
  inputs,
  ...
}: let
  experimentalFeatures = import ./_experimental-features.nix;
in {
  dendrite.nixos = {
    inputs,
    lib,
    ...
  }: {
    nix = {
      settings = {
        experimental-features = experimentalFeatures;

        # NOTE: This sets the users that are allowed to use the flake command
        trusted-users = ["root" "@wheel"];

        # NOTE: When using flakes, many older tools or scripts might still rely on
        # the NIX_PATH mechanism. Setting this option ensures that our NixOS
        # configuration is compatible with code that uses the older <name> syntax
        # (e.g., import <nixpkgs> {}).

        nix-path = ["nixpkgs=${inputs.nixpkgs}"];
      };

      # NOTE: The following takes flakes described as input parameters and makes
      # them globally available to the system. **I'm still not sure why this could
      # necessary**.
      registry = with lib;
        inputs
        |> filterAttrs (_: isType "flake")
        |> mapAttrs (_: flake: {inherit flake;});
    };
  };
}
