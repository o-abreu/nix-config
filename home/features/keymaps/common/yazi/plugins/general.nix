{config, ...}: {
  # INFO: The flake checkout path, formerly an `extraSpecialArgs.flakePath`
  # pass-thru (removed with the dendritic migration).
  programs.yazi.keymap.mgr.prepend_keymap = let
    flakePath = "${config.home.homeDirectory}/.config/nix-config";
  in [
    # Shortcuts
    {
      on = [ "g" "n" ];
      run = "cd ${flakePath}";
      desc = "Go to Nix configuration";
    }

    # Issuing commands
    {
      on = "!";
      for = "unix";
      run = ''shell "$SHELL" --block'';
      desc = "Open $SHELL here";
    }
  ];
}
