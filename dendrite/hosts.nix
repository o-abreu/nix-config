# INFO: NixOS entry points. `config.dendrite.nixos` (the aggregate every
#       contributor merges into) is passed *by value* into `nixosSystem` —
#       the lower eval receives only `inputs` and `tree` via specialArgs;
#       everything else it needs is a closure set by a top-level module.
{
  inputs,
  config,
  ...
}: {
  flake.nixosConfigurations.pioneer2 = inputs.nixpkgs.lib.nixosSystem {
    modules = [config.dendrite.nixos];

    # INFO: The only pass-thru constant the dendritic pattern keeps: flake
    # inputs (mirrored in `extraSpecialArgs` in ./home-integration.nix — the
    # HM user eval is a separate module system and its args must stay in
    # sync with these). `tree` is not passed: inner modules already have
    # `inputs`, so they use `inputs.import-tree` directly.
    specialArgs = {inherit inputs;};
  };
}
