# variables.nix - names and dotfile paths built from a host's facts, passed to
# every module as `variables`. Host facts and helpers live in `molni.*`
# (lib/default.nix). Keep only keys that a module reads.
#
# Two kinds of paths, and difference matters:
#   LIVE  - "${shared}/..."  a plain string pointing into the molnios-shared
#           checkout on disk. Used for out-of-store symlinks and for scripts
#           that run later. Edit the file, see the change - no rebuild.
#   STORE - "${src}/..."     the same file, but from the molnios-shared flake
#           input (a copy in /nix/store). Needed for anything *read while
#           evaluating* (builtins.readFile, `source = ...`), because flakes may
#           not read arbitrary absolute paths. That is what makes `--impure`
#           unnecessary. Update it with `nix flake update molnios-shared`.
{ host, src }:
rec {
  version = host.stateVersion;
  kernel = host.kernel;

  username = host.user;
  user_description = host.description or host.user;
  host_name = host.hostname;
  ram_size = host.ramSize; # GB, only used by modules/nixos/hardware/swap.nix
  zone = host.timeZone;

  shared = host.sharedPath + "/config"; # LIVE checkout of molnios-shared

  lshared = host.lshared; # ~/.local/share/molnios
  media = host.mediaPath;

  cursor_name = host.cursor;
  cursor = host.sharedPath + "/cursors/${cursor_name}";
  theme_gtk = host.gtkTheme; # gruvbox-dark

  # Default browser: set in a host/user file, else the first of firefox, librewolf in `apps`.
  browser =
    if host.browser != "" then host.browser
    else if builtins.elem "firefox" host.apps then "firefox"
    else if builtins.elem "librewolf" host.apps then "librewolf"
    else "";
  hosts = "${src}/config/hosts"; # STORE: read by networking.extraHosts

  zsh = "${shared}/zsh/.zshrc";
  zsh_theme = "${shared}/zsh/.p10k.zsh";

  hyprland = "${shared}/hyprland/hyprland.lua";
  niri = "${shared}/niri";
  sddm = "${src}/config/sddm.conf"; # STORE

  fish = "${shared}/fish/config.fish";
}
