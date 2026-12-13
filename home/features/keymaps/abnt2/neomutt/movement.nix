# INFO: ABNT2 home-row rotation for neomutt (hjkl -> jklç), mirroring
# `../nixvim/movement.nix`: k down, l up, j left/back, ç right/open.
# `ç` and the multi-key `gg` are macros — `bind` takes single-byte keys only
# — and `g` is reserved with noop per neomutt's bind-warnings advice. The
# screener/compose workflow binds live in `keymaps/common/neomutt.nix`.
{
  ...
}: {
  programs.neomutt.binds = [
    {
      map = ["index" "browser" "attach"];
      key = "k";
      action = "next-entry";
    }
    {
      map = ["index" "browser" "attach"];
      key = "l";
      action = "previous-entry";
    }
    {
      map = ["browser" "attach"];
      key = "j";
      action = "exit";
    }
    {
      map = ["pager"];
      key = "k";
      action = "next-line";
    }
    {
      map = ["pager"];
      key = "l";
      action = "previous-line";
    }
    {
      map = ["pager"];
      key = "j";
      action = "exit";
    }
    {
      map = ["pager"];
      key = "G";
      action = "bottom";
    }
    {
      map = ["index"];
      key = "G";
      action = "last-entry";
    }
  ];

  programs.neomutt.macros = [
    {map = ["index"]; key = "ç"; action = "<display-message>";}
    {map = ["pager"]; key = "ç"; action = "<next-page>";}
    {map = ["browser"]; key = "ç"; action = "<enter>";}
    {map = ["attach"]; key = "ç"; action = "<view-attach>";}
    {map = ["index" "pager"]; key = "g"; action = "noop";}
    {map = ["index" "pager"]; key = "gg"; action = "<first-entry>";}
  ];
}
