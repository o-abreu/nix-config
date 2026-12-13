{ pkgs, ... }:
{
  home.packages = with pkgs; [
    coreutils # GNU Core utilities
    duf # mount overview / disk usage
    e2fsprogs # mkfs.ext* and ext filesystem tools
    gdu # disk usage analyzer
    imagemagick # Image manipulation
    pb_cli # Output to a pastebin
    pdftk # Manipulate pdf files
    ripgrep # search for text within various files
    devenv # create development environments tailored to specific projects.
    nix-prefetch-git # prefetch git repository data (to then add to nix configs)
  ];
}
