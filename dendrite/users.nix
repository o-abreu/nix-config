# INFO: Per-user declarations. Each attribute describes one NixOS account and
# its home-manager configuration; `dendrite/home-integration.nix` turns the
# set into `users.users.*` and `home-manager.users.*`. Declaring a user is a
# single `dendrite/users/<name>.nix` top-level module — no lists to edit.
{
  lib,
  ...
}: {
  options.dendrite.users = lib.mkOption {
    description = ''
      User accounts of the system, by username.
    '';
    type = lib.types.attrsOf (lib.types.submodule {
      options = {
        module = lib.mkOption {
          type = lib.types.deferredModule;
          description = ''
            The account's home-manager configuration. Typically imports the
            shared `dendrite.home` aggregate plus account-specific modules
            (mail, git, sops defaults).
          '';
        };

        uid = lib.mkOption {
          type = lib.types.int;
          description = "Numeric account id.";
        };

        description = lib.mkOption {
          type = lib.types.str;
          description = "Full name (GECOS field).";
        };

        extraGroups = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [];
          description = "Supplementary groups.";
        };

        autoLogin = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = ''
            Log this account in automatically at the display manager. More
            than one user per host may set it, but only the first (by
            attribute name) wins.
          '';
        };

        passwordSecret = lib.mkOption {
          type = lib.types.str;
          description = ''
            sops secret key holding the account's password hash (wired into
            `users.users.<name>.hashedPasswordFile`).
          '';
        };
      };
    });
    default = {};
  };
}
