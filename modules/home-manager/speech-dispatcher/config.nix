{
  config,
  lib,
  pkgs,
  wrappers ? throw "services.speech-dispatcher.piper: missing the `wrappers` module argument (import flake.modules.homeManager.\"speech-dispatcher\")",
  ...
}: let
  # INFO: Speech Dispatcher has no Piper support built in. This module wires a
  # resident Piper HTTP server as the synthesis backend via sd_generic:
  #
  #   consumer (e.g. Foliate's Read Aloud) -> libspeechd
  #     -> speech-dispatcher -> sd_generic -> curl
  #       -> piper.http_server (systemd user service, models pinned as flake
  #          inputs) -> sox `play` (PipeWire)
  #
  # Utterances are routed by requested language through `languageVoices`. The
  # server keeps its models resident, so synthesis happens per utterance
  # without model reloads.
  #
  # NOTE: sd_generic's synthesis child hardcodes /bin/bash, which NixOS does
  # not provide; hosts/pioneer2/features/environment.nix supplies it.
  cfg = config.services.speech-dispatcher.piper;

  # INFO: `args` is a raw list rather than `flags` because the command uses
  # `-m` twice (Python module, then voice model), which an attribute set
  # cannot express.
  piperServer = let
    pyPiper = pkgs.python314.withPackages (_: pkgs.piper-tts.passthru.dependencies);
    piperVoices = pkgs.linkFarm "piper-voices" (
      lib.mapAttrsToList (voice: v: [
        {
          name = "${voice}.onnx";
          path = v.model;
        }
        {
          name = "${voice}.onnx.json";
          path = v.config;
        }
      ])
      cfg.voices
      |> lib.concatLists
    );
  in
    wrappers.wrapPackage {
      inherit pkgs;
      package = pyPiper;
      exePath = lib.getExe' pyPiper "python";
      binName = "piper-http-server";
      env.PYTHONPATH = "${pkgs.piper-tts}/lib/python${lib.versions.majorMinor pkgs.python314.version}/site-packages";
      args = [
        "-m"
        "piper.http_server"
        "--host"
        "127.0.0.1"
        "--port"
        (toString cfg.port)
        "-m"
        "${piperVoices}/${cfg.defaultVoice}.onnx"
        "--data-dir"
        "${piperVoices}"
      ];
    };

  # Speech Dispatcher's per-user config. Start from the packaged default and
  # register the generic `piper` module as default. Everything else (other
  # AddModule lines) stays commented out, so only piper is available.
  speechdConf = pkgs.runCommand "speechd.conf" {} ''
    sed \
      -e 's|^# AddModule "testing"|AddModule "piper" "sd_generic" "piper.conf"\n# AddModule "testing"|' \
      -e 's|^# DefaultModule espeak-ng|DefaultModule piper|' \
      ${pkgs.speechd}/etc/speech-dispatcher/speechd.conf > $out
  '';

  # sd_generic child command. `$DATA` is the (single-quote-escaped) utterance,
  # `$VOICE` the voice id resolved from the AddVoice table below, `$RATE` a
  # float in [-100, 100] mapped to piper's inverse `length_scale` so rate
  # sliders (e.g. Foliate's) keep working. Chunking stays on sd_generic's
  # defaults (300-char chunks split at sentence delimiters), which the
  # resident server absorbs without model reloads.
  piperModuleConf = with pkgs; let
    addVoiceLines =
      lib.mapAttrsToList (lang: voice: ''
        AddVoice "${lang}" "FEMALE1" "${voice}"
        AddVoice "${lang}" "MALE1" "${voice}"
      '')
      cfg.languageVoices
      |> lib.concatStringsSep "\n";
  in ''
    Debug 0

    GenericExecuteSynth \
      "printf %s '$DATA' | ${jq}/bin/jq -Rs --arg v "$VOICE" --arg r "$RATE" '{voice: $v, text: ., length_scale: (1 - ($r|tonumber)/200)}' | ${lib.getExe curl} -sf -H 'Content-Type: application/json' --data-binary @- http://127.0.0.1:${toString cfg.port}/synthesize | ${sox}/bin/play -q -t wav -"

    # $PUNCT is unused here; non-empty placeholders because the sd_generic
    # config parser rejects empty arguments.
    GenericPunctNone "--no-punct"
    GenericPunctSome "--some-punct"
    GenericPunctMost "--most-punct"
    GenericPunctAll "--all-punct"

    # Keep the text as UTF-8 (piper and jq expect it); the sd_generic default
    # is iso-8859-1, which would recode away composed accents.
    GenericDefaultCharset "utf-8"

    # Keys are Speech Dispatcher's normalized language codes (lowercase,
    # hyphen-separated); both plain and regional forms are mapped for
    # robustness (see `languageVoices`).
    ${addVoiceLines}

    DefaultVoice "${cfg.defaultVoice}"
  '';
in
  # INFO: `voices` is the activation switch: `null` (the default) keeps the
  # Piper backend off; setting it enables it, unless `enable` is explicitly
  # `false`.
  lib.mkIf (cfg.enable && cfg.voices != null) {
    assertions = [
      {
        assertion = cfg.voices ? ${cfg.defaultVoice};
        message = "services.speech-dispatcher.piper.defaultVoice: `${cfg.defaultVoice}` is not a key of `voices`.";
      }
    ];

    # `piper` for CLI debugging (`piper -m ...`), `play` is referenced by store
    # path in the module config but useful to have on PATH.
    home.packages = with pkgs; [piper-tts sox];

    xdg.configFile = {
      "speech-dispatcher/speechd.conf".source = speechdConf;
      "speech-dispatcher/modules/piper.conf".text = piperModuleConf;
    };

    systemd.user.services.piper-tts-server = {
      Unit = {
        Description = "Resident Piper TTS HTTP server (Speech Dispatcher backend)";
        After = ["network.target"];
      };
      Install.WantedBy = ["default.target"];
      Service = {
        ExecStart = lib.getExe' piperServer "piper-http-server";
        Restart = "on-failure";
        RestartSec = 5;
      };
    };
  }
