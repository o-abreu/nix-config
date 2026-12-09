{
  config,
  lib,
  pkgs,
  wrappers ? throw "programs.wfrc: missing the `wrappers` module argument (import flake.modules.homeManager.wrappers)",
  ...
}: let
  cfg = config.programs.wfrc;
  recorderBinaryName = let
    name = cfg.recorder.pname or cfg.recorder.name;
  in
    assert lib.assertMsg (name == "wf-recorder" || name == "wl-screenrec")
    "programs.wfrc.recorder: package must have pname \"wf-recorder\" or \"wl-screenrec\", got \"${name}\""; name;
in {
  config = lib.mkIf cfg.enable {
    home.packages =
      wrappers.wrapPackage {
        inherit pkgs;
        inherit (cfg) package;
        runtimeInputs = with pkgs; [
          cfg.recorder
          slurp
          wl-clipboard
          libnotify
          pulseaudio
        ];
        env = with cfg.settings;
          {
            WFRC_RECORDER = recorderBinaryName;
            WFRC_FOLDER = "${config.home.homeDirectory}/${folder}";
            SCRIPT_NAME = scriptName;
            WFRC_ICON = icon;
            WFRC_NOTIFY = notify;
            WFRC_FULL_SCREEN = fullScreen;
            WFRC_AUDIO_DEV = audioDevice;
          }
          |> lib.filterAttrs (_: v: v != null)
          |> lib.mapAttrs (_: toString);
      }
      |> lib.singleton;
  };
}
