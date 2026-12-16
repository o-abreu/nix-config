# INFO: The shared home-manager feature aggregate: every `home/features/`
#       module and every `modules/home-manager/` module, merged under
#       `dendrite.home`. Imported by each account's module in
#       `dendrite/users/` (by closure), so all users share the feature set;
#       account-specific layering happens in the user's own module.
{
  inputs,
  ...
}: {
  dendrite.home = {
    inputs,
    ...
  }: {
    imports = [
      (inputs.import-tree [../home/features])
      (inputs.import-tree [../modules/home-manager])
    ];
  };
}
