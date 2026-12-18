# nix-caches.nix - binary caches + parallel downloads, same on every OS.
#
# Added by lib/default.nix to NixOS, nix-darwin and system-manager builds, so
# /etc/nix/nix.conf always matches lib/caches.nix. `extra-` keys append to
# Nix's defaults (cache.nixos.org and its key stay first, priority 40).
{ lib, molni, ... }:
{
  nix.settings = {
    extra-substituters = molni.caches.substituters;
    extra-trusted-public-keys = molni.caches.keys;

    # Fetch more at once (defaults: 25 connections, 16 jobs, small buffer).
    # Kept even with caches = false: cache.nixos.org benefits too.
    http-connections = lib.mkDefault 128;
    max-substitution-jobs = lib.mkDefault 64;
    download-buffer-size = lib.mkDefault 268435456; # 256 MiB, no "buffer is full" stalls
  };
}
