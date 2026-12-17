{
  lib,
  pkgs,
  ...
}:
with lib; {
  options.programs.ortie = {
    enable = mkEnableOption "ortie, Pimalaya's CLI to manage OAuth 2.0 tokens";

    package = mkOption {
      type = types.package;
      default = pkgs.ortie;
      defaultText = literalExpression "pkgs.ortie";
      description = "The ortie package to use.";
    };

    settings = mkOption {
      type = types.submodule {
        # INFO: Freeform TOML, himalaya-module style: every key ortie accepts
        #       (config.sample.toml) can be set, and definitions split across
        #       modules are deep-merged by the module system — lists
        #       concatenate, conflicting scalars fail the eval.
        freeformType = (pkgs.formats.toml {}).type;

        options.accounts = mkOption {
          type = types.attrsOf (types.submodule {
            freeformType = (pkgs.formats.toml {}).type;

            options.google = {
              enable = mkEnableOption "Pimalaya's Google provider preset";

              tokenFile = mkOption {
                type = types.str;
                description = ''
                  Path of the JSON file ortie stores this account's token in,
                  wired into the preset's storage read/write commands.
                '';
              };

              scopes = mkOption {
                type = types.listOf types.str;
                # INFO: mail only by default — the smallest set the neomutt/
                # himalaya stack needs, and the one the Workspace account's
                # admin already permits. Re-add calendar/contacts/tasks
                # per-account here if a consumer ever needs them.
                default = ["https://mail.google.com/"];
                description = "OAuth 2.0 scopes granted to the access token.";
              };
            };
          });
          default = {};
          description = ''
            ortie OAuth 2.0 accounts. One attribute per `-a <NAME>` account;
            declared keys (`google.*`) render provider presets, everything
            else passes through to TOML verbatim (e.g. `default = true`).
          '';
        };
      };
      default = {};
      description = ''
        ortie's TOML configuration, deep-merged across every module setting
        it. The typed `accounts` namespace is stripped before serialization
        and rendered from its typed options plus provider presets.
      '';
    };
  };
}
