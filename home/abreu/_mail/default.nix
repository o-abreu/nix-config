{
  tree,
  ...
}: {
  # INFO: Per-account ortie configuration lives next to each mail account in
  #       ./accounts (one `programs.ortie.settings.accounts.<name>` block per
  #       file), deep-merged by the module system.
  imports = [(tree [ ./accounts ])];

  programs.ortie.enable = true;
}
