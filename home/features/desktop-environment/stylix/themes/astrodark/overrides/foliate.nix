{
  lib,
  config,
  ...
}: {
  stylix.targets.foliate.enable = lib.mkForce false;

  xdg.configFile."com.github.johnfactotum.Foliate/themes/paper.json".text = with config.lib.stylix.colors.withHashtag; let
    override = {
      bg = "#f7f1d4";
      fg = base01;
      link = base0D;
    };
  in
    builtins.toJSON {
      label = "Paper";
      light = override;
      dark = override;
    };

  dconf = {
    enable = lib.mkForce true;
    settings."com/github/johnfactotum/Foliate/viewer/view".theme = "paper.json";
  };
}
