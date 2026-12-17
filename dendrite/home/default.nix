# INFO: The shared home-manager feature aggregate: every module under
#       `_features/` (HM-class feature tree) and `_modules/` (HM-class custom
#       modules), merged under `dendrite.home`. Imported by each account's
#       module in `dendrite/users/` (by closure), so all users share the
#       feature set; account-specific layering happens in the user's own
#       module. The `_` prefixes keep both trees out of any higher-level
#       `import-tree` sweep (e.g. `flake.nix` over `./dendrite`); they are
#       re-rooted here explicitly. Lower-class trees that need a different
#       module system (nixvim plugin modules) nest under their consumer
#       (`_features/programs/cli/nixvim/_modules`) and are likewise immune
#       to this sweep.
{
  dendrite.home = {inputs, ...}: {
    imports = [
      (inputs.import-tree [./_features])
      (inputs.import-tree [./_modules])
    ];
  };
}
