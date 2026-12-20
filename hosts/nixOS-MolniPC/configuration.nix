# MolniPC: NixOS base (modules/nixos/common.nix) + what only this machine has.
{ ... }:
{
  imports = [
    ../../modules/nixos/common.nix
    ../../modules/nixos/hardware/gpu-gaming.nix # If you're not a gamer disable it.
    ../../modules/nixos/hardware/nvidia # Proprietary driver; nouveau in that folder.
    ../../modules/nixos/system/executables.nix
  ];
}
