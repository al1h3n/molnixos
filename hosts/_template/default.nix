# _template - copy this folder to hosts/<hostname>/ for a new machine.
# The folder name is the machine's hostname, unless `machineName` below sets
# another one (the flake lists the host under both names, so
# `nixos-rebuild switch --flake .` still finds it). Folders starting with "_"
# are never loaded.
#
# This file is plain data (no functions, no imports). lib/default.nix stacks it
# on top of distro.nix `defaults`, so list only what differs.
#
# Layering, last wins for single values, lists add up:
#   distro defaults -> host profiles -> THIS FILE -> user profiles -> users/<login>.nix
#   -> userOverrides.<login> below
{
  # ── Required ─────────────────────────────────────────────────────────────
  os = "nixos"; # nixos | darwin | arch | debian | alpine
  system = "x86_64-linux"; # aarch64-linux | aarch64-darwin | ...
  stateVersion = "26.11"; # Release you FIRST installed. Never bump it.

  # ── Optional: any of distro.nix `defaults` ───────────────────────────────
  # timeZone = "Europe/Berlin";
  # ramSize = 16; # GB, hibernation swapfile
  # kernel = "zen"; # zen | latest | default | cachyos-<variant> (modules/nixos/system/kernel.nix)
  # caches = false; # skip lib/caches.nix binary caches (or: molnios --no-caches)
  # forceLinks = false; # own copies of niri/VSCodium configs (molnios -fl 0)
  # backups = 3; # .backup copies kept per file, 0 = none (molnios -bk 3)
  # machineName = "MyPC"; # network hostname; default: this folder's name
  # preset = "nix"; # nix | hybrid | native (non-NixOS only matters)
  # osName = "MolnixOS";
  # browser = "librewolf"; # default browser; "" = first of firefox, librewolf in apps

  # ── NixOS only: system modules ───────────────────────────────────────────
  # See ./configuration.nix. Needs ./hardware-configuration.nix next to it
  # (cp /etc/nixos/hardware-configuration.nix . && git add -f ...).
  modules = [ ./configuration.nix ];

  # ── What this MACHINE is for ─────────────────────────────────────────────
  # Bundles from profiles/. Personal ones belong in users/<login>.nix.
  profiles = [ "base" ];

  # ── Lighter / different per user on THIS machine only ────────────────────
  # users = [ "alice" ]; # default: every users/*.nix
  # Try apps the registry does not list for this OS (macOS, x86_64-darwin ...).
  # Each one is checked against nixpkgs (meta.platforms) first: it is used when
  # a package exists, otherwise skipped WITH a warning on every switch/update.
  # tryUnsupported = true;                 # every such app
  # tryUnsupported = [ "hyprlock" ];       # only these
  # exclude = [ "gaming-tools" "prismlauncher" ]; # single apps this host never gets
  # excludeProfiles = [ "gaming" ]; # whole profiles this host never gets
  # userOverrides.alice = { # extra layer, applied last, only for alice here
  #   profiles = [ "study" ];
  #   apps = [ "librewolf" ];
  #   sources = { kitty = "native"; };
  # };
}
