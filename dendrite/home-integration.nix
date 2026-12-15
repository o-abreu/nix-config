# INFO: Bridges the two module classes: wires the aggregated
#       `config.dendrite.home` into the NixOS eval as
#       `home-manager.users.abreu` (a closure over the top-level value — the
#       inner NixOS module cannot read the top-level config itself), and
#       carries the NixOS-side user/system settings that used to live in
#       `hosts/common/users/abreu.nix`.
{
  inputs,
  config,
  ...
}: let
  username = "abreu";
  relativeFlakePath = ".config/nix-config";
  flakePath = "/home/${username}/${relativeFlakePath}";

  # INFO: The aggregated home-manager module, evaluated by the top-level
  #       config and injected into the NixOS eval as a module value.
  homeModule = config.dendrite.home;
in {
  dendrite.nixos = {
    config,
    lib,
    pkgs,
    inputs,
    ...
  }: {
    imports = [inputs.home-manager.nixosModules.default];

    _module.args = {
      inherit relativeFlakePath;
      hmConfig = config.home-manager.users.${username};
    };

    home-manager = {
      useUserPackages = true;
      useGlobalPkgs = false;

      # INFO: Mirrors the NixOS `specialArgs` in ./hosts.nix — the HM user
      #       eval is a separate module system and receives its args here.
      #       Pass-thru stays limited to constants (`inputs`, `system` — the
      #       latter needed by imports that pick per-system modules at merge
      #       time, e.g. nix-yazi-plugins' legacyPackages); computed values
      #       are shared via closures in top-level modules instead.
      extraSpecialArgs = {
        inherit inputs;
        system = pkgs.stdenv.hostPlatform.system;
      };

      sharedModules = [
        (
          {osConfig, ...}: {
            nixpkgs.overlays = lib.mkOrder 900 osConfig.nixpkgs.overlays;
          }
        )
      ];

      users.${username} = homeModule;
    };

    programs = {
      nh = {
        enable = true;
        flake = flakePath;
      };
      fish = {
        enable = true;
        shellAbbrs = {
          nos = "sudo -v && nh os switch -- --show-trace";
          nu = "sudo -v && nix flake update";
        };
      };
    };

    # Extends sudo credential cache to 6 hours, so that "sudo -v" at the start of the update command can last through the entire build time, even if it is very long.
    security.sudo.extraConfig = "Defaults timestamp_timeout=360";

    users.users.${username} = {
      uid = 1000;
      shell = config.programs.fish.package;
      isNormalUser = true;
      description = "Abreu";
      extraGroups = [
        "networkmanager"
        "wheel"
        "video"
      ];

      # INFO: The following line explicitly installs the home-manager CLI tool.
      # Even though it should not be used for system updates in a NixOS settings,
      # it is still useful to read documentation (`man home-configuration.nix`) and
      # the inspection of the current generation.
      packages = [pkgs.sops];
      hashedPasswordFile = config.sops.secrets.rootPassword.path;
    };

    services.displayManager.autoLogin = {
      enable = true;
      user = username;
    };
  };
}
