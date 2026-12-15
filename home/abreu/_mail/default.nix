{
  config,
  ...
}: {
  # INFO: Per-account ortie configuration lives next to each mail account in
  #       ./accounts (one `programs.ortie.settings.accounts.<name>` block per
  #       file), deep-merged by the module system.
  imports = [
    ./accounts/usp.nix
    ./accounts/grace.nix
    ./accounts/disroot.nix
  ];

  programs.ortie.enable = true;
}
