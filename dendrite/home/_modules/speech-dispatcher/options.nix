{
  config,
  lib,
  ...
}:
with lib;
{
  options.services.speech-dispatcher.piper = {
    enable = mkOption {
      type = types.bool;
      # INFO: `voices` is the activation switch (see below): the backend is on
      # whenever voices are configured, unless `enable` is explicitly `false`
      # (a default never overrides an explicit value).
      default = config.services.speech-dispatcher.piper.voices != null;
      description = "Whether to enable the Piper TTS backend for Speech Dispatcher.";
    };

    port = mkOption {
      type = types.port;
      default = 5111;
      description = "Port for the resident Piper HTTP server.";
    };

    voices = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            model = mkOption {
              type = types.path;
              description = "Path to the `<voice-id>.onnx` model.";
            };
            config = mkOption {
              type = types.path;
              description = "Path to the `<voice-id>.onnx.json` config.";
            };
          };
        }
      );
      default = null;
      description = ''
        Piper voices exposed to the server, keyed by voice id. Link names
        inside the data dir are the voice ids themselves, because the server
        loads `<voice-id>.onnx` (+ `.onnx.json`) lazily from `--data-dir`.

        Setting this option enables the Piper backend (unless `enable` is
        explicitly `false`); `null`, the default, keeps it off.
      '';
    };

    languageVoices = mkOption {
      type = types.attrsOf types.str;
      default = {
        "en-us" = "en_US-lessac-high";
        "en" = "en_US-lessac-high";
        "pt-br" = "pt_BR-faber-medium";
        "pt" = "pt_BR-faber-medium";
      };
      description = ''
        Speech Dispatcher language code to voice id. Keys are normalized codes
        (lowercase, hyphen-separated); both plain and regional forms are
        mapped for robustness. Each code registers FEMALE1 and MALE1 as the
        same voice.
      '';
    };

    defaultVoice = mkOption {
      type = types.str;
      default = "en_US-lessac-high";
      description = ''
        Voice id used for the server's `-m` preloaded model and Speech
        Dispatcher's `DefaultVoice`. Must be a key of `voices`.
      '';
    };
  };
}
