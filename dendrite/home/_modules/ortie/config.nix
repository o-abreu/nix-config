{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.ortie;

  # Thunderbird's Google OAuth registration — a *verified* app (no
  # unverified-app block, no user cap), taken verbatim from Thunderbird's
  # shipped source (`mailnews/base/src/OAuth2Providers.sys.mjs` in
  # comm-central). The Workspace account (`usp.br`) already allowed exactly
  # this client when Thunderbird used OAuth2 on it. Public desktop client:
  # the "secret" is an identifier, not an authenticator (RFC 8252).
  # CAVEAT: Mozilla rotates these credentials occasionally — when auth starts
  # failing with `invalid_client` after a Thunderbird update, re-fetch the
  # pair from that file and bump it here.
  googlePreset = account: {
    client-id = "REDACTED-GOOGLE-CLIENT-ID";
    client-secret.raw = "REDACTED-GOOGLE-CLIENT-SECRET";

    extras.access_type = "offline";
    auto-refresh = true;
    endpoints = {
      authorization = "https://accounts.google.com/o/oauth2/v2/auth";
      token = "https://oauth2.googleapis.com/token";
    };
    # INFO: account-level, not under `endpoints` — ortie refuses a `scopes`
    # field there ("unknown field", verified against ortie 2.1.0).
    inherit (account.google) scopes;
    storage = {
      read.command = "cat ${account.google.tokenFile} 2>/dev/null || true";
      write.command = "umask 077; cat > ${account.google.tokenFile}";
    };
  };

  # INFO: The typed `google` namespace never reaches the TOML: an account
  #       renders as its freeform keys, deep-merged (`recursiveUpdate`, so a
  #       freeform `extras.*` survives beside the preset's) with the preset
  #       when `google.enable`.
  renderAccount = account:
    lib.recursiveUpdate
    (builtins.removeAttrs account ["google"])
    (lib.optionalAttrs account.google.enable (googlePreset account));

  finalSettings = (builtins.removeAttrs cfg.settings ["accounts"])
  // (
    if cfg.settings.accounts == {}
    then {}
    else {accounts = lib.mapAttrs (_: renderAccount) cfg.settings.accounts;}
  );
in {
  config = lib.mkIf cfg.enable {
    home.packages = [cfg.package];

    xdg.configFile."ortie/config.toml" = lib.mkIf (finalSettings != {}) {
      source = (pkgs.formats.toml {}).generate "ortie-config.toml" finalSettings;
    };
  };
}
