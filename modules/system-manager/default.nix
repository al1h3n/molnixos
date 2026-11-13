# system-manager - the system-level part of MolniOS on Arch and Debian.
#
# github.com/numtide/system-manager applies NixOS-style config on another
# distro, but only for /etc files and systemd units. Packages that need more
# (drivers, PAM, setuid, kernel modules) stay with pacman/apt - see the
# `native` lists in modules/home/registry.nix.
#
# Apply:  nix run github:numtide/system-manager -- switch --flake <flake> --sudo
# (the installer does this; it picks systemConfigs.<hostname> by itself).
{ lib, pkgs, inputs, ... }:
let
  # Same pinned cleaner as modules/nixos/system/packages/sweeper.nix.
  sweeper = pkgs.writeShellApplication {
    name = "sweeper";
    runtimeInputs = with pkgs; [ coreutils findutils fontconfig systemd util-linux ];
    text = builtins.readFile "${inputs.sweeper}/sweeper.sh";
  };
in
{
  # /etc/nix/nix.conf: flakes + the same binary caches as NixOS.
  nix = {
    enable = true;
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      trusted-users = [ "root" "@wheel" "@sudo" ];
      extra-substituters = [
        "https://nix-community.cachix.org"
        "https://hyprland.cachix.org"
        "https://noctalia.cachix.org"
      ];
      extra-trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      ];
    };
  };

  environment.systemPackages = [ sweeper ];

  # Runs as root shortly after boot, never during `switch` (same as NixOS).
  systemd.services.sweeper = {
    description = "Sweeper cleaner by al1h3n";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = lib.getExe sweeper;
    };
  };
  systemd.timers.sweeper = {
    description = "Run sweeper shortly after boot";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "10min";
      Unit = "sweeper.service";
    };
  };
}
