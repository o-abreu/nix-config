# INFO: Bridges the two module classes — generic plumbing only, no username
#       in sight. Per-user declarations live in `dendrite/users/<name>/`
#       (the `dendrite.users` option); this module turns that set into
#       `home-manager.users.*` (closure over the top-level value — the inner
#       NixOS module cannot read the top-level config itself) and generic
#       `users.users.*` account records.
{config, ...}: let
  # INFO: Top-level values closed over into the inner NixOS module.
  inherit (config.dendrite) users;
in {
  dendrite.nixos = {
    config,
    lib,
    pkgs,
    inputs,
    # INFO: The host's declared name — the `dendrite.hosts` attribute key,
    #       injected as a pass-thru constant by ../hosts/default.nix.
    #       User↔host assignment (`dendrite.users.<name>.hosts`) filters
    #       against it below.
    dendriteHostName,
    ...
  }: let
    # INFO: This host's users. `hosts = []` (the option's default) means
    #       the account exists on every host.
    hostUsers =
      lib.filterAttrs
      (_: u: u.hosts == [] || builtins.elem dendriteHostName u.hosts)
      users;

    # INFO: First (by attribute name) user with `autoLogin` wins — among
    #       this host's users, not the global set.
    autoLoginUser = let
      autoLoginPairs = lib.mapAttrsToList lib.nameValuePair hostUsers |> lib.filter (p: p.value.autoLogin);
    in
      if autoLoginPairs == []
      then null
      else builtins.head autoLoginPairs;
  in {
    # INFO: Per-user NixOS settings (dendrite.users.<name>.nixosModule),
    #       imported only for this host's users.
    imports =
      [inputs.home-manager.nixosModules.default]
      ++ lib.mapAttrsToList (_: u: u.nixosModule) hostUsers;

    _module.args = {
      # INFO: The flake checkout path relative to any user's home (single
      #       convention); consumed by home-preservation and the like.
      relativeFlakePath = ".config/nix-config";

      # INFO: Per-user HM configs, keyed by username. Consumers that need
      #       one account's settings (preservation loops over all of them).
      hmConfigs = config.home-manager.users;
    };

    home-manager = {
      useUserPackages = true;
      useGlobalPkgs = false;

      # INFO: Mirrors the NixOS `specialArgs` in ../hosts/default.nix — the
      #       HM user eval is a separate module system and receives its args
      #       here. Pass-thru stays limited to constants (`inputs`,
      #       `hostSystem` — the latter needed by imports that pick
      #       per-system modules at merge time, e.g. nix-yazi-plugins'
      #       legacyPackages; named `hostSystem`, not `system`, to avoid
      #       HM's deprecated-arg warning); computed values are shared via
      #       closures in top-level modules instead.
      extraSpecialArgs = {
        inherit inputs;
        hostSystem = pkgs.stdenv.hostPlatform.system;
      };

      # INFO: Applied to every user's eval. The overlays ride in at
      #       mkOrder 900 so HM evaluates its own nixpkgs against the
      #       system's overlays without overriding user-level ones.
      sharedModules = [
        (
          {osConfig, ...}: {
            nixpkgs.overlays = lib.mkOrder 900 osConfig.nixpkgs.overlays;
          }
        )
        # INFO: Binds the `wrappers` module argument for every user's eval
        #       (consumed by wfrc, speech-dispatcher, presenterm, opencode).
        {_module.args.wrappers = inputs.wrappers.lib;}
      ];

      users = lib.mapAttrs (_: u: u.module) hostUsers;
    };

    users.users =
      lib.mapAttrs (_: u: {
        inherit (u) uid description extraGroups;
        isNormalUser = true;
        shell = config.programs.fish.package;

        # INFO: The home-manager CLI tool. Not for system updates in a NixOS
        #       setting, but useful to read documentation
        #       (`man home-configuration.nix`) and inspect the current
        #       generation.
        packages = [pkgs.sops];

        hashedPasswordFile = config.sops.secrets.${u.passwordSecret}.path;
      })
      hostUsers;

    services.displayManager.autoLogin = lib.mkIf (autoLoginUser != null) {
      enable = true;
      user = autoLoginUser.name;
    };
  };
}
