{
  config,
  inputs,
  lib,
  pkgs,
  system,
  ...
}: {
  # INFO: `system` (the legacy module arg, passed via extraSpecialArgs) is
  #       required here: `pkgs` derives from `config`, and referencing it in
  #       `imports` causes infinite recursion.
  imports = [
    (inputs.nix-yazi-plugins.legacyPackages.${system}.homeManagerModules.default)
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
