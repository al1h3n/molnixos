# Laptop: NixOS base (modules/nixos/common.nix) + what only this machine has.
{ ... }:
{
  imports = [
    ../../modules/nixos/common.nix
    ../../modules/nixos/hardware/arc.nix
  ];
}
