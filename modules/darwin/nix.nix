# nix.nix - store maintenance and caches (was maconlyos/system/updates.nix).
#
# `services.nix-daemon.enable` was removed from nix-darwin; the daemon is
# managed by `nix.enable` (default true). If you install Determinate Nix
# instead of upstream Nix, set `nix.enable = false;` in the host's darwin.nix.
{ ... }: {
  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      max-jobs = "auto";
      cores = 0;
      extra-substituters = [ "https://nix-community.cachix.org" ];
      extra-trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
    };
    gc = {
      automatic = true;
      interval = { Hour = 4; Minute = 0; }; # Daily.
      options = "--delete-older-than 10d";
    };
    optimise.automatic = true; # Replaces auto-optimise-store on macOS.
  };
  nixpkgs.config.allowUnfree = true;
}
