{
  config,
  lib,
  ...
}:
let
  cfg = config.programs.yazi.plugins;
  plugin = "lazygit";
in
{
  programs.yazi.keymap.mgr.prepend_keymap = lib.mkIf (lib.hasAttr plugin cfg) [
    {
      on = [ "t" "l" ];
      run = "plugin ${plugin}";
      desc = "Open lazygit";
    }
  ];
}
