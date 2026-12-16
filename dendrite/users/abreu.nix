# INFO: The `abreu` account. Declares everything user-specific: the account
#       metadata (`dendrite.users.abreu`), the home-manager entry (which
#       imports the shared `dendrite.home` feature aggregate by closure and
#       layers account-specific modules on top), and the NixOS-side personal
#       settings (nh, fish abbreviations).
{
  inputs,
  config,
  ...
}: let
  username = "abreu";
  relativeFlakePath = ".config/nix-config";

  # INFO: The shared home-manager feature aggregate, closed over from the
  #       top-level config (the inner HM module cannot read it itself).
  sharedHome = config.dendrite.home;
in {
  dendrite.users.${username} = {
    uid = 1000;
    description = "Abreu";
    extraGroups = [
      "networkmanager"
      "wheel"
      "video"
    ];
    autoLogin = true;
    passwordSecret = "rootPassword";

    module = {
      config,
      inputs,
      ...
    }: {
      imports = [
        inputs.sops-nix.homeModules.sops
        inputs.vortriz-nur.homeModules.zotero

        sharedHome
        ../../home/abreu/_git.nix
        ../../home/abreu/_mail
      ];

      home = {
        inherit username;
        homeDirectory = "/home/${config.home.username}";
        stateVersion = "25.05";
      };

      xdg = {
        mimeApps.enable = true;
        userDirs = {
          enable = true;
          setSessionVariables = false;
          createDirectories = true;
        };
      };

      sops = {
        age.keyFile = "${config.xdg.configHome}/sops/age/keys.txt";
        defaultSopsFile = "${inputs.self}/secrets/users/${config.home.username}.yaml";
      };
    };
  };

  dendrite.nixos = {
    config,
    lib,
    ...
  }: {
    programs = {
      nh = {
        enable = true;
        flake = "/home/${username}/${relativeFlakePath}";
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
  };
}
