# INFO: Home-Manager configuration for Foliate, the reader app. The speech
# mechanism backing Read Aloud (Piper TTS HTTP server + Speech Dispatcher
# wiring) is a standalone module in `modules/home-manager/speech-dispatcher`;
# the wiring for this machine lives in `./speech.nix`.
{
  programs.foliate.enable = true;
}
