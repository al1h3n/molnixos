# Updates, schedule, maintenance, performance.
{ pkgs, molni, ... }:
let
  # Writable checkout installer cloned (hosts/<name>/default.nix: flakePath).
  flakePath = molni.host.flakePath;
in {
  system.autoUpgrade = {
    enable = true;
    # Local checkout, not /nix/store copy: keeps git-ignored hardware-configuration.nix.
    flake = "${flakePath}#${molni.host.hostname}";
    upgrade = false; # --upgrade = channels only.
    dates = "daily";
  };

  # No local `nix flake update`: CI (.github/workflows/update-flake.yml) commits
  # newest flake.lock daily. Pull it as checkout owner (root git refuses
  # user-owned repo); offline = build current lock.
  systemd.services.nixos-upgrade.preStart = ''
    ${pkgs.util-linux}/bin/runuser -u ${molni.host.user} -- \
      ${pkgs.git}/bin/git -C ${flakePath} pull --ff-only || echo "molnixos: pull failed, using current flake.lock"
  '';

  # nixos-upgrade evaluates the flake as root, but the checkout belongs to
  # the user: Nix's libgit2 then fails with "repository path ... is not owned
  # by current user". Mark this one checkout safe system-wide (/etc/gitconfig).
  programs.git = {
    enable = true;
    config.safe.directory = flakePath;
  };

  nix = {
    gc = {
      automatic = true;
      dates = "daily";
      options = "--delete-older-than 7d";
    };
    # Hard-link identical store files on timer instead of during every build
    # (auto-optimise-store), which NixOS wiki notes can slow builds down.
    optimise.automatic = true;
    settings = {
      # max-jobs = "auto" and cores = 0 (all cores) are the NixOS defaults.

      # Binary caches: lib/caches.nix, applied by modules/nix-caches.nix.
      trusted-users = [ "root" "@wheel" ];
    };
  };
}
