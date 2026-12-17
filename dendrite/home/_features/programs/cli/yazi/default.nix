{
  config,
  inputs,
  lib,
  pkgs,
  hostSystem,
  ...
}: {
  # INFO: `hostSystem` (a constant passed via extraSpecialArgs — deliberately
  #       not named `system`, HM's deprecated legacy arg) is required here:
  #       `pkgs` derives from `config`, and referencing it in `imports`
  #       causes infinite recursion.
  imports = [
    (inputs.nix-yazi-plugins.legacyPackages.${hostSystem}.homeManagerModules.default)
  ];
  programs.yazi = {
    enable = true;
    shellWrapperName = "y";

    plugins = {
      inherit (pkgs.yaziPlugins) smart-paste smart-switch smart-tab toggle-pane;
      inherit (inputs) cd-git-root;
    };
    yaziPlugins = {
      enable = true;
      plugins = {
        bypass.enable = true;
        chmod.enable = true;
        copy-file-contents.enable = true;
        full-border.enable = true;
        ouch.enable = true;
        smart-filter.enable = true;
      };
    };
  };
  xdg.mimeApps.defaultApplications."inode/directory" = "yazi.desktop";
  home.sessionVariables.FILEBROWSER = "${lib.getExe config.programs.yazi.package}";
}
