# INFO: The `abreu` account. Declares everything user-specific: the account
#       metadata (`dendrite.users.abreu`, including which hosts it exists
#       on via `hosts`), the home-manager entry (which imports the shared
#       `dendrite.home` feature aggregate by closure and layers
#       account-specific modules on top), and the NixOS-side personal
#       settings (`nixosModule`: nh, fish abbreviations, sudo tweak).
{config, ...}: let
  username = "abreu";
  relativeFlakePath = ".config/nix-config";

  # INFO: The shared home-manager feature aggregate, closed over from the
  #       top-level config (the inner HM module cannot read it itself).
  inherit (config.dendrite) home;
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

    # INFO: Empty = this account exists on every host. List host names
    #       (attribute names of `dendrite.hosts`) to restrict it.
    hosts = [];

    module = {
      config,
      inputs,
      ...
    }: {
      imports = [
        ./_git.nix
        # INFO: The neomutt/himalaya stack (./_mail, the cli/mail feature tree,
        #       the neomutt keymaps, the ortie module and the pinned himalaya
        #       package) is deferred in git stash "mail: defer neomutt+himalaya
        #       stack…" until after the dendritic switch — the Disroot sops
        #       secret (TODO: Mail migration) is still missing.
        home
        inputs.sops-nix.homeModules.sops
        inputs.vortriz-nur.homeModules.zotero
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

    # INFO: NixOS-side settings owned by this account, applied only on the
    #       hosts in `hosts` (via dendrite/nixos/home-integration.nix).
    nixosModule = {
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
  };
}
