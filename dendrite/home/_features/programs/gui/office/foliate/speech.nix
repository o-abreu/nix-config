# INFO: Speech wiring for this machine: enables the Piper TTS backend for
# Speech Dispatcher (see `modules/home-manager/speech-dispatcher`) with the
# voices pinned as flake inputs. Foliate's Read Aloud consumes it through
# libspeechd; the module itself is Foliate-agnostic.
{
  inputs,
  ...
}:
{
  services.speech-dispatcher.piper.voices = {
    "en_US-lessac-high" = {
      model = inputs.piper-voice-lessac;
      config = inputs.piper-voice-lessac-config;
    };
    "pt_BR-faber-medium" = {
      model = inputs.piper-voice-faber;
      config = inputs.piper-voice-faber-config;
    };
  };
}
