{config, ...}: {
  sops.secrets = {
    "invidious/hmac-key" = {};
    "invidious/db-password" = {};
  };

  services.invidious = {
    enable = true;
    address = "127.0.0.1"; # INFO: localhost only, no firewall exposure
    port = 4567;

    database = {
      createLocally = true;
      passwordFile = config.sops.secrets."invidious/db-password".path;
    };

    # INFO: inv-sig-helper emulates YouTube's client JavaScript so videos
    # stay playable. Sandboxed, but it runs untrusted JS fetched from
    # YouTube — acceptable for a private, localhost-only instance.
    sig-helper.enable = true;

    settings = {
      registration_enabled = false; # INFO: private instance
      default_user_preferences.local = true; # INFO: proxy video/images through the server
    };

    hmacKeyFile = config.sops.secrets."invidious/hmac-key".path;
  };
}
