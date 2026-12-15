# INFO: `_`-prefixed so import-tree never auto-imports it. Single source of
# truth for the flake's experimental features, consumed by
# `./nix-experimental.nix` (NixOS `nix.settings`) and `shell.nix` (dev shell
# `NIX_CONFIG`).
["nix-command" "flakes" "pipe-operators"]
