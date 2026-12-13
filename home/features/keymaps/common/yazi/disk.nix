# INFO: Disk tools launched from yazi. `M` is the gvfs prefix; `d` and `g`
# are free under it. Shell runs blocking so the TUIs take over the terminal.
{
  programs.yazi.keymap.mgr.prepend_keymap = [
    {
      on = [ "M" "d" ];
      run = "shell 'duf --all' --block";
      desc = "Show filesystem usage (duf)";
    }
    {
      on = [ "M" "g" ];
      run = "shell 'gdu' --block";
      desc = "Browse disk usage here (gdu)";
    }
  ];
}
