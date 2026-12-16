{
  hmConfigs,
  persistentPath,
  lib,
  ...
}: {
  preservation.preserveAt.${persistentPath}.users =
    lib.mkMerge
    (lib.mapAttrsToList
      (
        username: hmConfig: {
          ${username}.files =
            lib.mkIf
            (hmConfig ? sops && hmConfig.sops.age.keyFile != null)
            [
              {
                file = lib.removePrefix "${hmConfig.home.homeDirectory}/" hmConfig.sops.age.keyFile;
                mode = "0600";
                how = "symlink";
                configureParent = true;
              }
            ];
        }
      )
      hmConfigs);
}
