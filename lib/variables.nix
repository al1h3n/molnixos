# variables.nix - the old `variables` attrset, rebuilt from a host file.
#
# Every module from MolnixOS v1 reads `variables.<name>`. Rather than rewrite
# them all, v2 still passes `variables` to every module, built from the host's
# facts here. New code should prefer `molni.*` (see lib/default.nix).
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
  channel = "unstable";
  kernel = host.kernel;

  username = host.user;
  user_description = host.description or host.user;
  host_name = host.hostname;
  os_name_custom = host.osName;
  ram_size = host.ramSize; # GB, only used by modules/nixos/hardware/swap.nix
  zone = host.timeZone;

  shared_root = host.sharedPath; # LIVE checkout of molnios-shared
  shared = shared_root + "/config"; # LIVE

  lshare = "${host.home}/.local/share";
  lshared = host.lshared; # ~/.local/share/molnios
  media = host.mediaPath;

  cursor_name = host.cursor;
  cursors_dir = shared_root + "/cursors";
  cursor = cursors_dir + "/${cursor_name}";
  icons = "${shared}/icons/MacTahoe-dark";
  theme_gtk = host.gtkTheme; # gruvbox-dark

  # Default browser: set in a host/user file, else the first of firefox, librewolf in `apps`.
  browser =
    if host.browser != "" then host.browser
    else if builtins.elem "firefox" host.apps then "firefox"
    else if builtins.elem "librewolf" host.apps then "librewolf"
    else "";
  minegrub_splash = host.splash;
  hosts = "${src}/config/hosts"; # STORE: read by networking.extraHosts

  shells = "${shared}/shells";

  zsh = "${shared}/zsh/.zshrc";
  zsh_theme = "${shared}/zsh/.p10k.zsh";
  sheldon = "${src}/config/zsh/sheldon.toml"; # STORE

  dunst = "${shared}/dunst";
  fastfetch = "${shared}/fastfetch.jsonc";
  fastfetch_ascii = "${shared}/fastfetch-ascii";
  feh = "${shared}/feh";

  hyprland = "${shared}/hyprland/hyprland.lua";
  hyprpaper = "${shared}/hyprpaper";
  hyprlock = "${shared}/hyprlock";
  rofi = "${src}/config/rofi.rasi"; # STORE: builtins.readFile in rofi.nix

  niri = "${shared}/niri";
  niriconf = "${niri}/niri.kdl";

  kitty = "${shared}/kitty/kitty.conf";
  wezterm = "${shared}/wezterm/wezterm.lua";

  ly = "${shared}/ly";
  qbittorrent = "${src}/config/qbittorrent.ini"; # STORE

  sddm = "${src}/config/sddm.conf"; # STORE
  swaync = "${shared}/swaync.json";
  swaync_style = "${shared}/swaync-style.css";

  waypaper = "${shared}/waypaper.ini";
  waypaper_style = "${shared}/waypaperstyle.css";

  peazip = "${shared}/peazip.cfg";
  prismlauncher = "${shared}/prismlauncher.cfg";
  spicetify = "${shared}/spicetify";

  fish = "${shared}/fish/config.fish";

  mangohud = "${src}/config/mangohud-benchmark.conf"; # STORE
  yazi = "${shared}/yazi";

  wallust = "${src}/config/theming/wallust.toml"; # STORE
  matugen = "${src}/config/theming/matugen.toml"; # STORE
  noctalia5 = "${shared}/noctalia-v5.toml";
}
