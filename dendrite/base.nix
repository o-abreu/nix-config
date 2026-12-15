# INFO: Shared constants and the aggregate options that make this flake
# dendritic: lower-class modules (NixOS, home-manager) are plain module
# *values* merged under `dendrite.nixos` / `dendrite.home` by contributors
# anywhere in the tree, then passed by value into the lower evals by
# `hosts.nix` / `home-integration.nix`. No specialArgs pass-thru of computed
# values — cross-eval sharing is a closure in a top-level module.
{
  inputs,
  lib,
  ...
}: {
  imports = [
    inputs.flake-parts.flakeModules.easyOverlay
  ];

  options.dendrite = {
    nixos = lib.mkOption {
      type = lib.types.deferredModule;
      default = {};
      description = ''
        Aggregate NixOS module, imported into every
        `flake.nixosConfigurations.*` defined in `./hosts.nix`.
      '';
    };

    home = lib.mkOption {
      type = lib.types.deferredModule;
      default = {};
      description = ''
        Aggregate home-manager module, assigned to
        `home-manager.users.abreu` by `./home-integration.nix`.
      '';
    };
  };

  config = {
    # INFO: `_module.args.tree` binds import-tree for every top-level module in
    #       this eval: `(tree [ ./dir ])` instead of `inputs.import-tree`.
    #       Lower evals do not receive it — they already have `inputs` and use
    #       `inputs.import-tree` (see ./hosts.nix and ./home-integration.nix).
    _module.args.tree = inputs.import-tree;

    systems = import inputs.systems;
  };
}
