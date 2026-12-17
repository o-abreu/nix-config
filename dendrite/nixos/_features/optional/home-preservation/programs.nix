{
  hmConfigs,
  persistentPath,
  lib,
  ...
}: {
  preservation.preserveAt.${persistentPath}.users =
    lib.mkMerge
    (lib.mapAttrsToList
      (
        username: hmConfig: {
          ${username} =
            with hmConfig.programs;
            let
              inherit (lib) optional optionals;
              prefix = hmConfig.home.homeDirectory + "/";
            in {
              directories =
                optional bat.enable ".cache/bat"
                ++ optional direnv.enable ".local/share/direnv"
                ++ optional fish.enable ".cache/fish"
                ++ optional gpg.enable {
                  directory = lib.removePrefix prefix gpg.homedir;
                  mode = "0700";
                }
                ++ optional (nixvim.plugins.vim-slime.enable or false) ".local/share/jupyter"
                ++ optionals librewolf.enable [
                  ".librewolf"
                  ".cache/librewolf"
                ]
                ++ optionals (nixvim.enable or false) [
                  ".local/share/nvim"
                  ".local/state/nvim"
                  ".cache/nvim"
                ]
                ++ optional noctalia.enable ".cache/noctalia"
                ++ optional obs-studio.enable ".config/obs-studio"
                ++ optionals opencode.enable [
                  ".local/share/opencode"
                  ".local/state/opencode"
                  ".cache/opencode"
                  {
                    directory = ".config/asta-cli";
                    mode = "0700";
                  }
                  {
                    directory = ".config/zotero-mcp";
                    mode = "0700";
                  }
                ]
                ++ optional qalculate.enable ".local/share/qalculate"
                ++ optional tealdeer.enable ".cache/tealdeer"
                ++ optional thunderbird.enable ".thunderbird"
                ++ optionals neomutt.enable [
                  ".cache/neomutt"
                  ".config/neomutt/lists"
                  ".local/state/mail"
                ]
                # INFO: ortie module deferred with the mail stack — guarded so
                #       the option's absence doesn't break this module.
                ++ optional (hmConfig.programs.ortie.enable or false)
                  ".local/state/ortie"
                ++ optionals wezterm.enable [
                  ".local/share/wezterm"
                  ".cache/wezterm"
                ]
                ++ optional wfrc.enable wfrc.settings.folder
                ++ optionals zathura.enable [
                  ".local/share/zathura"
                  ".cache/zathura"
                ]
                ++ optionals (zotero.enable && (zotero.settings ? dataDir)) [
                  {
                    directory = zotero.settings.dataDir;
                    mode = "0700";
                  }
                  ".zotero/zotero"
                ]
                ++ optional zoxide.enable ".local/share/zoxide";

              files =
                optional lazygit.enable ".local/state/lazygit/state.yml"
                ++ optional qalculate.enable ".config/qalculate/qalc.cnf";
            };
        }
      )
      hmConfigs);
}
