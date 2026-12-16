# INFO: NixOS entry points. Each host is declared by a top-level module in
#       `dendrite/hosts/<name>.nix` (filling `dendrite.hosts.<name>.module`)
#       and evaluated here as shared aggregate + per-host module, passed by
#       value. The host's name comes from its attribute — no list to edit,
#       no hardcoded hostname.
{
  inputs,
  config,
  lib,
  ...
}: {
  options.dendrite.hosts = lib.mkOption {
    description = ''
      Hosts of the flake, by name. Each entry's `module` is evaluated on top
      of the shared `dendrite.nixos` aggregate.
    '';
    type = lib.types.attrsOf (lib.types.submodule {
      options = {
        module = lib.mkOption {
          type = lib.types.deferredModule;
          description = ''
            The host's own NixOS configuration: host-specific settings
            (networking, boot, hardware) plus its `hosts/<name>/features`
            tree. Platform comes from the host's hardware configuration.
          '';
        };
      };
    });
    default = {};
  };

  config.flake.nixosConfigurations =
    lib.mapAttrs
      (
        name: host:
          inputs.nixpkgs.lib.nixosSystem {
            modules = [config.dendrite.nixos host.module];

            # INFO: The only pass-thru constant the dendritic pattern keeps:
            #       flake inputs (see ./nixos.nix and ./home-integration.nix).
            specialArgs = {inherit inputs;};
          }
      )
      config.dendrite.hosts;
}
