# Updates, schedule, maintenance and performance.
{ config, molni, ... }:
let
  # Writable checkout the installer cloned (hosts/<name>/default.nix: flakePath).
  flakePath = molni.host.flakePath;
in {
  system.autoUpgrade = {
    enable = true;
    # Use the writable installed checkout, not a source path in /nix/store.
    flake = "${flakePath}#${molni.host.hostname}";
    upgrade = false; # --upgrade only updates channels, not flake inputs.
    dates = "daily";
  };

  # Refresh every input before building; keep flake.lock tracked in Git.
  systemd.services.nixos-upgrade.preStart = ''
    ${config.nix.package}/bin/nix flake update --flake ${flakePath}
  '';

  nix = {
    gc = {
      automatic = true;
      dates = "daily";
      options = "--delete-older-than 7d";
    };
    # Hard-link identical store files on a timer instead of during every build
    # (auto-optimise-store), which the NixOS wiki notes can slow builds down.
    optimise.automatic = true;
    settings = {
      # max-jobs = "auto" and cores = 0 (all cores) are the NixOS defaults.

      # NixOS supplies cache.nixos.org and its signing key by default.
      # Its priority (40) is ahead of these caches (41).
      substituters = [
        "https://nix-community.cachix.org"
        "https://hyprland.cachix.org"
        "https://noctalia.cachix.org"
        # nix-cachyos-kernel's Hydra (README/docs/binary-cache.md). Without it
        # every kernel update compiles locally. A flake input's own nixConfig
        # never applies to this flake, so it has to be listed here.
        "https://cache.lantian.pub/lantian"
      ];
      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      ];
      trusted-users = [ "root" "@wheel" ];
    };
  };
}
