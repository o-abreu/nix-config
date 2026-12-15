# INFO: The home-manager user entry, transcribed from the old
#       `home/abreu/pioneer2/default.nix`. The inner module is an HM-class
#       module: it receives `inputs` and `tree` via `extraSpecialArgs`
#       (./home-integration.nix) and is merged into `dendrite.home` together
#       with every feature file under `home/features/`.
{
  inputs,
  ...
}: {
  dendrite.home = {
    inputs,
    config,
    ...
  }: {
    imports = [
      inputs.sops-nix.homeModules.sops
      inputs.vortriz-nur.homeModules.zotero

      (inputs.import-tree [../home/features])
      (inputs.import-tree [../modules/home-manager])
      ../home/abreu/_git.nix
      ../home/abreu/_mail
    ];

    home = {
      username = "abreu";
      homeDirectory = "/home/${config.home.username}";
      stateVersion = "25.05";
    };

    xdg = {
      mimeApps.enable = true;
      userDirs = {
        enable = true;
        setSessionVariables = false;
        createDirectories = true;
      };
    };

    sops = {
      age.keyFile = "${config.xdg.configHome}/sops/age/keys.txt";
      defaultSopsFile = "${inputs.self}/secrets/users/${config.home.username}.yaml";
    };
  };
}
