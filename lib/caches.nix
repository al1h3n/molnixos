# caches.nix - binary caches every MolnixOS machine uses, besides
# cache.nixos.org (Nix's own default, always on). THE one list: add a cache
# here and NixOS, nix-darwin and system-manager (modules/nix-caches.nix)
# plus the installer's first-run nix.conf (molnios-install lib/caches.sh)
# all pick it up. Plain data; read through lib/default.nix `cachesFor`.
#
#   url  - substituter URL
#   key  - its public signing key (from the cache's own docs)
#   when - optional: host context -> bool; the cache is skipped elsewhere so
#          it never adds a lookup to machines it can't help
#
# Turn all of them off for a machine/user: `caches = false;` in its host,
# profile or user file (or `molnios --no-caches`).
[
  {
    # Builds of nix-community projects (home-manager, NUR tools, ...).
    url = "https://nix-community.cachix.org";
    key = "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=";
  }
  {
    # nix-cachyos-kernel's Hydra (its docs/binary-cache.md). Without it every
    # CachyOS kernel update compiles locally (~1 hour). On every host, not
    # only CachyOS ones: NixOS applies nix.conf only AFTER a build, so a cache
    # that is already there is what makes a later kernel switch download.
    url = "https://cache.lantian.pub/lantian";
    key = "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=";
  }
  {
    # nixos-cuda's cache (NixOS wiki, CUDA page): prebuilt cudaSupport
    # packages (obs-studio, ollama-cuda, ...), which cache.nixos.org does not
    # ship because CUDA is unfree. Without it they compile locally.
    url = "https://cache.nixos-cuda.org";
    key = "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=";
  }
]
