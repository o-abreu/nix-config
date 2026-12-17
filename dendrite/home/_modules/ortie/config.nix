{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.ortie;

  # Pimalaya's Google Desktop application (public PKCE client; the secret is
  # documented upstream in the ortie README's Google section and is not
  # confidential). Tokens live in the preserved state dir, so neomutt,
  # himalaya and the scheduled-send jobs can all read them without a keyring.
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
