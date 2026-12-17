{
  inputs,
  lib,
  ...
}: {
  imports = [inputs.nixvim.homeModules.nixvim];

  # INFO: Many plugin authors do not bother to add a LICENSE file to their plugins. When LICENSE is absent, nixpkgs defensively assumes that the software is unfree.
  nixpkgs.config.allowUnfreePredicate = pkg: pkg.name or "" |> lib.hasPrefix "vimplugin-";

  programs = {
    nixvim = {
      enable = true;
      defaultEditor = true;
      nixpkgs.useGlobalPackages = true;
      viAlias = true;

      # INFO: Nixvim-class plugin modules authored for this flake (note: NOT
      #       HM-class — they use nixvim's extended `lib.nixvim`, which only
      #       exists inside this module system). Nested under `_modules/` so
      #       the `_`-filter of import-tree keeps them out of the
      #       `dendrite.home` aggregate sweep; imported here by re-rooting
      #       the tree locally, which sidesteps the filter (it applies to
      #       paths relative to the root). Private helpers like
      #       `presenterm/_options.nix` stay filtered out and are reached
      #       through their importer instead.
      imports = [(inputs.import-tree ./_modules)];
    };
  };
  xdg.configFile = {
    "nvim/lua/util/dot.lua".source = ./util/dot/init.lua;

    # INFO: Loaded by neotest-ctest through the Lua loader, which searches every
    # runtimepath entry. This is what makes the `unity` framework name in
    # `plugins.neotest.adapters.ctest.settings.frameworks` resolve without
    # patching the nixpkgs package. See
    # `util/lua/neotest-ctest/framework/unity.lua` and the matching
    # `unity-check.lua`, which asserts the treesitter queries against a fixture.
    "nvim/lua/neotest-ctest/framework/unity.lua".source = ./util/lua/neotest-ctest/framework/unity.lua;
    "nvim/lua/neotest-ctest/framework/unity-check.lua".source = ./util/lua/neotest-ctest/framework/unity-check.lua;
  };
}
