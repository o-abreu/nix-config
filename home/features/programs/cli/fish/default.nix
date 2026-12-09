# INFO: Smart and user-friendly command line shell. Includes features like syntax highlighting, autosuggest-as-you-type, and fancy tab completions.
{
  lib,
  osConfig,
  ...
}: {
  programs.fish = {
    enable = true;
    functions.fish_greeting = "";
    shellAbbrs =
      {
        md = "mkdir -p";
        ":q" = "exit";

        cl = "clear";
        fc = "nix flake check --show-trace";
        nd = "nix develop";
        ng = "nix-collect-garbage";
        nr = "nix run";
        ns = "nix shell";
      }
      // lib.optionalAttrs (osConfig.programs.openfortivpn.enable or false) {vpn = "openfortivpn-toggle";};
  };
}
