{
  hmConfig,
  persistentPath,
  username,
  lib,
  ...
}:
{
  preservation.preserveAt.${persistentPath}.users.${username}.directories =
    lib.mkIf hmConfig.programs.librewolf.enable
      [
        ".librewolf"
        ".cache/librewolf"
      ];
}
