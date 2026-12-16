# INFO: Bridges the two module classes — generic plumbing only, no username
#       in sight. Per-user declarations live in `dendrite/users/<name>.nix`
#       (the `dendrite.users` option); this module turns that set into
#       `home-manager.users.*` (closure over the top-level value — the inner
#       NixOS module cannot read the top-level config itself) and generic
#       `users.users.*` account records.
{
  inputs,
  config,
  lib,
  ...
}: let
  # INFO: Top-level values closed over into the inner NixOS module.
  users = config.dendrite.users;

  # INFO: First (by attribute name) user with `autoLogin` wins.
  autoLoginUser = let
    autoLoginPairs = lib.filter (p: p.value.autoLogin) (lib.mapAttrsToList lib.nameValuePair users);
  in
    if autoLoginPairs == []
    then null
    else builtins.head autoLoginPairs;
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

      users = lib.mapAttrs (_: u: u.module) users;
    };

    users.users =
      lib.mapAttrs (name: u: {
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
      users;

    services.displayManager.autoLogin = lib.mkIf (autoLoginUser != null) {
      enable = true;
      user = autoLoginUser.name;
    };
  };
}
