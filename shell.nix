{
  pkgs ? import <nixpkgs> {},
  # INFO: Shared with the NixOS `nix.settings` value; single source of truth
  # in `dendrite/_experimental-features.nix`.
  experimentalFeatures ? import ./dendrite/_experimental-features.nix,
}: {
  default = with pkgs; pkgs.mkShell {
    NIX_CONFIG = "extra-experimental-features = ${lib.concatStringsSep " " experimentalFeatures}";
    nativeBuildInputs = [
      nix
      home-manager
      git

      eza
      sops
      ssh-to-age
      gnupg
      age
    ];
  };
}
