# registry.nix - every app MolniOS knows how to install, on every OS.
#
# A host turns an app on by listing its name in `apps = [ ... ]`
# (hosts/<name>/default.nix). lib/resolve.nix then reads the entry below and
# decides where the app comes from on that host:
#
#   "nix"    - nixpkgs (declarative, same version on every OS).
#   "native" - the distro package manager (pacman/AUR, apt, apk, Homebrew).
#              Used when nix cannot do the job well on that OS, or when the
#              host's preset is "hybrid" and the app is a GUI app.
#   skipped  - not possible on this OS; the reason is printed as a warning.
#
# The app's *configuration* (dotfiles, `file` below) is applied either way.
# That is the point: package from wherever works, config always from MolniOS.
#
# Fields (all optional except where noted):
#   file     - Home Manager module with the app's settings/dotfiles.
#   pkgs     - nixpkgs packages, installed only when the source is "nix".
#              Use this for apps without a Home Manager `programs.<x>` module.
#   on       - OS families the app makes sense on.           default [ "all" ]
#   nix      - where the nixpkgs package actually works.     default = on
#   prefer   - where the native package should win even though nix works
#              (login shells, screen lockers, compositors on rolling distros).
#   gui      - true for graphical apps (the "hybrid" preset installs these natively).
#   native   - distro package names: pacman aur apt apk brew cask mas.
#   services - native services to enable: { systemd = [ ... ]; openrc = [ ... ]; }
#   nixos, darwin, systemManager
#            - system-level module imported when the app is enabled on that
#              kind of host (e.g. steam -> programs.steam on NixOS).
#
# Families: all, linux, systemd (nixos arch debian), distro (arch debian alpine),
# nonNixos (darwin + distro), or a single OS: nixos darwin arch debian alpine.
#
# Native names marked `# verify` could not be checked against the distro
# repositories when this was written. tests/verify-native.sh checks them all.
let
  apps = ./apps;
  nixos = ../nixos;
in
{
  # ── Shells and terminal ────────────────────────────────────────────────
  fish = {
    file = apps + "/fish.nix";
    # A login shell from ~/.nix-profile breaks logins if nix ever breaks, and
    # it is not in /etc/shells. Distros get the native binary; the config
    # (and plugins) still come from Home Manager.
    prefer = [ "distro" ];
    native = { pacman = [ "fish" ]; apt = [ "fish" ]; apk = [ "fish" ]; };
  };
  zsh = {
    file = apps + "/zsh.nix";
    prefer = [ "distro" ];
    native = { pacman = [ "zsh" ]; apt = [ "zsh" ]; apk = [ "zsh" ]; };
  };
  cli = {
    # Everyday CLI tools, on every OS (NixOS too: no copy in environment.systemPackages).
    pkgs = p: with p; [
      curl wget git openssh
      fastfetch btop duf
      bat eza fzf ripgrep fd zoxide jq gum tealdeer
      zellij
    ];
    # Only used by the no-nix preset (nix is preferred everywhere else).
    native = {
      pacman = [ "curl" "wget" "git" "openssh" "fastfetch" "btop" "duf" "bat" "eza" "fzf" "ripgrep" "fd" "zoxide" "jq" "gum" "tealdeer" "zellij" ];
      apt = [ "curl" "wget" "git" "openssh-client" "fastfetch" "btop" "duf" "bat" "eza" "fzf" "ripgrep" "fd-find" "zoxide" "jq" "tealdeer" ]; # verify
      apk = [ "curl" "wget" "git" "openssh-client" "fastfetch" "btop" "duf" "bat" "eza" "fzf" "ripgrep" "fd" "zoxide" "jq" "gum" "tealdeer" "zellij" ]; # verify
      brew = [ "wget" "fastfetch" "btop" "duf" "bat" "eza" "fzf" "ripgrep" "fd" "zoxide" "jq" "gum" "tealdeer" "zellij" ];
    };
  };
  nix-tools = {
    # nh: one Rust CLI for `nh os|darwin|home switch`, with diffs (nvd) and nom output.
    pkgs = p: with p; [ nh nix-output-monitor nvd nurl ];
  };
  kitty = {
    file = apps + "/kitty.nix";
    pkgs = p: [ p.kitty ];
    on = [ "linux" "darwin" ];
    gui = true;
    native = { pacman = [ "kitty" ]; apt = [ "kitty" ]; apk = [ "kitty" ]; cask = [ "kitty" ]; };
  };
  wezterm = {
    file = apps + "/wezterm.nix";
    pkgs = p: [ p.wezterm ];
    on = [ "linux" "darwin" ];
    gui = true;
    native = { pacman = [ "wezterm" ]; cask = [ "wezterm" ]; };
  };
  lazyvim = {
    file = apps + "/lazyvim.nix";
    # No-nix preset: plain neovim only (the LazyVim setup itself needs nix).
    native = { pacman = [ "neovim" ]; apt = [ "neovim" ]; apk = [ "neovim" ]; brew = [ "neovim" ]; };
  };
  yazi = {
    file = apps + "/yazi.nix";
    # RAR support comes from the overlay in lib/default.nix.
    pkgs = p: [ p.yazi ];
    native = { pacman = [ "yazi" ]; apk = [ "yazi" ]; brew = [ "yazi" ]; }; # apk: verify
  };
  lsp = { file = apps + "/lsp.nix"; };
  shells = { file = apps + "/shells.nix"; };
  vibecoding = { file = apps + "/vibecoding.nix"; };
  yt-x = { file = apps + "/yt-x.nix"; on = [ "linux" "darwin" ]; };
  config-cleanup = { file = apps + "/config-cleanup.nix"; on = [ "linux" ]; };

  # ── Look and feel (Linux desktops) ─────────────────────────────────────
  cursor = { file = apps + "/cursor.nix"; on = [ "linux" ]; };
  fonts = { file = apps + "/fonts.nix"; };
  ui = { file = apps + "/ui.nix"; on = [ "linux" ]; };
  icons = { file = apps + "/icons.nix"; on = [ "linux" ]; };
  icons-papirus = { file = apps + "/icons-papirus.nix"; on = [ "linux" ]; };
  # Builds two icon themes from their GitHub master branch (pinned by hash).
  icons-custom = { file = apps + "/icons-custom.nix"; on = [ "linux" ]; };
  theming = { file = apps + "/theming.nix"; on = [ "linux" ]; };
  xdg = { file = apps + "/xdg.nix"; on = [ "linux" ]; };
  associations = { file = apps + "/associations.nix"; on = [ "linux" ]; };

  # ── Wayland desktop ────────────────────────────────────────────────────
  hyprland = {
    file = apps + "/hyprland.nix";
    nixos = nixos + "/desktop/hyprland.nix";
    on = [ "linux" ];
    gui = true;
    # Arch and Alpine ship current Hyprland; Debian's is too old for the Lua
    # config, so Debian uses the nixpkgs build (+ Home Manager's GPU module).
    prefer = [ "arch" "alpine" ];
    native = { pacman = [ "hyprland" "xdg-desktop-portal-hyprland" ]; apk = [ "hyprland" ]; };
  };
  hyprlock = {
    # Config: molnios-shared/config/hypr/hyprlock*.conf (passed with -c).
    pkgs = p: [ p.hyprlock ];
    on = [ "linux" ];
    gui = true;
    # A nix-built screen locker cannot check passwords on other distros: PAM's
    # unix_chkpwd helper has to be setuid root, and nix cannot install that.
    nix = [ "nixos" ];
    native = { pacman = [ "hyprlock" ]; apk = [ "hyprlock" ]; };
  };
  snappy-switcher = { file = apps + "/snappy-switcher.nix"; on = [ "linux" ]; gui = true; };
  niri = {
    file = apps + "/niri.nix";
    nixos = nixos + "/desktop/niri.nix";
    on = [ "linux" ];
    gui = true;
    prefer = [ "arch" ];
    native = { pacman = [ "niri" "xwayland-satellite" ]; };
  };
  noctalia = { file = apps + "/noctalia.nix"; on = [ "linux" ]; gui = true; native = { aur = [ "noctalia-shell" ]; }; };
  window-manager = { file = apps + "/window-manager.nix"; on = [ "linux" ]; gui = true; };
  hardware-tools = {
    # Need udev rules / a system D-Bus service, which a user's nix profile cannot add.
    on = [ "linux" ];
    nix = [ "nixos" ];
    pkgs = p: [ p.brightnessctl p.blueman ];
    native = {
      pacman = [ "brightnessctl" "blueman" ];
      apt = [ "brightnessctl" "blueman" ];
      apk = [ "brightnessctl" "blueman" ];
    };
  };
  rofi = { file = apps + "/rofi.nix"; on = [ "linux" ]; };
  # rofi alternatives (nixpkgs + Home Manager modules, no flakes).
  walker = { file = apps + "/walker.nix"; on = [ "linux" ]; gui = true; };
  yofi = { file = apps + "/yofi.nix"; on = [ "linux" ]; gui = true; };
  waypaper = { file = apps + "/waypaper.nix"; on = [ "linux" ]; };
  feh = { file = apps + "/feh.nix"; on = [ "linux" ]; }; # programs.feh installs it
  thunar = {
    file = apps + "/thunar.nix";
    on = [ "linux" ];
    gui = true;
    # NixOS installs Thunar system-wide (programs.thunar); other distros need
    # gvfs for trash/mounts, which is a system service.
    nix = [ "nixos" ];
    native = { pacman = [ "thunar" "gvfs" ]; apt = [ "thunar" "gvfs" ]; apk = [ "thunar" "gvfs" ]; };
  };
  peazip = { file = apps + "/peazip.nix"; on = [ "linux" ]; gui = true; };
  airpods = { file = apps + "/airpods.nix"; on = [ "systemd" ]; };
  mangohud = { file = apps + "/mangohud.nix"; on = [ "linux" ]; };
  polkit-hypr = { file = apps + "/polkit-hypr.nix"; on = [ "systemd" ]; };

  # ── GUI apps ───────────────────────────────────────────────────────────
  librewolf = {
    file = apps + "/librewolf.nix";
    on = [ "linux" "darwin" ];
    nix = [ "linux" ];
    gui = true;
    native = { aur = [ "librewolf-bin" ]; cask = [ "librewolf" ]; };
  };
  firefox = {
    file = apps + "/firefox.nix";
    on = [ "linux" "darwin" ];
    nix = [ "linux" ];
    gui = true;
    native = { pacman = [ "firefox" ]; apt = [ "firefox-esr" ]; apk = [ "firefox" ]; cask = [ "firefox" ]; };
  };
  qbittorrent = {
    file = apps + "/qbittorrent.nix";
    pkgs = p: [ p.qbittorrent-enhanced ];
    on = [ "linux" "darwin" ];
    nix = [ "linux" ];
    gui = true;
    native = { pacman = [ "qbittorrent" ]; apt = [ "qbittorrent" ]; apk = [ "qbittorrent" ]; cask = [ "qbittorrent" ]; };
  };
  spicetify = { file = apps + "/spicetify.nix"; on = [ "linux" "darwin" ]; gui = true; };
  vscodium = {
    file = apps + "/vscodium.nix";
    pkgs = p: [ p.vscodium ];
    on = [ "linux" "darwin" ];
    gui = true;
    native = { aur = [ "vscodium-bin" ]; cask = [ "vscodium" ]; };
  };
  prismlauncher = {
    file = apps + "/prismlauncher.nix";
    on = [ "linux" "darwin" ];
    gui = true;
    native = { pacman = [ "prismlauncher" ]; cask = [ "prismlauncher" ]; };
  };
  # Launcher of the Rust Minecraft rewrite, from the `horizon` flake input.
  horizon = { file = apps + "/horizon.nix"; on = [ "linux" ]; gui = true; };
  obs = {
    file = apps + "/obs.nix";
    on = [ "linux" "darwin" ];
    nix = [ "linux" ];
    gui = true;
    native = { pacman = [ "obs-studio" ]; apt = [ "obs-studio" ]; apk = [ "obs-studio" ]; cask = [ "obs" ]; };
  };
  virt-manager = {
    file = apps + "/virt-manager.nix";
    nixos = nixos + "/system/virtualization.nix";
    on = [ "linux" ];
    gui = true;
    # The GUI is useless without the libvirt daemon, which is a system service.
    prefer = [ "distro" ];
    native = {
      pacman = [ "virt-manager" "libvirt" "qemu-desktop" "dnsmasq" ];
      apt = [ "virt-manager" "libvirt-daemon-system" ];
      apk = [ "virt-manager" "libvirt-daemon" "qemu-system-x86_64" ]; # verify
    };
    services = { systemd = [ "libvirtd.socket" ]; openrc = [ "libvirtd" ]; };
  };
  mac-apps = { file = apps + "/mac-apps.nix"; on = [ "darwin" ]; };

  # ── App groups (were all in home/user.nix) ─────────────────────────────
  multimedia = {
    on = [ "linux" ];
    pkgs = p: with p; [
      songrec imagemagickBig yt-dlp
      nsxiv geeqie # gthumb uses pixbuf, not imagemagickBig
      cliamp # Listen to a variety of sources.
      blanket # Like Elpy on Linux.
    ];
  };
  utilities = {
    on = [ "linux" ];
    pkgs = p: with p; [
      cpu-x cava tealdeer zenity pay-respects piper openrgb-with-all-plugins jq
      dupeguru # To remove duplicated files. Add game directories to exceptions.
      bitwarden-desktop # Password manager.
      gopeed # Fast downloader.
      zellij # Terminal multiplexer.
      gparted speedtest-cli
      gowall # Wallpaper tools. Doesn't fit well with waypaper.
    ];
  };
  anifetch = { file = apps + "/anifetch.nix"; on = [ "linux" ]; }; # animated fastfetch
  setrixtui = { file = apps + "/setrixtui.nix"; on = [ "linux" ]; }; # terminal Tetris (flake input)
  fun = {
    on = [ "linux" ];
    pkgs = p: with p; [
      pokemon-colorscripts
      cool-retro-term # RMB to change profile.
      genact # Random logs.
      hollywood # Crazy ass random hacker stuff.
      cbonsai lavat pipes-rs cmatrix unimatrix
      mapscii # Map.
      toilet tuilet # Rich print.
      tty-clock termdown globe-cli
    ];
  };
  study = {
    on = [ "linux" ];
    pkgs = p: with p; [
      (anki.withAddons (with ankiAddons; [ passfail2 anki-connect review-heatmap ]))
      dialect # Translator
      noteshrink # Photos of copybooks -> clean, compressed scans.
      speedread # Read plain text fast.
      zathura # PDF viewer.
      stirling-pdf-desktop # PDF editor.
    ];
  };
  notes = {
    on = [ "linux" "darwin" ];
    gui = true;
    pkgs = p: [ p.obsidian ];
    native = { pacman = [ "obsidian" ]; cask = [ "obsidian" ]; };
  };
  gaming-tools = {
    on = [ "linux" ];
    pkgs = p: with p; [
      protontricks # Fix tool if a game does not start.
      protonplus # Manage Proton versions (better protonup-qt).
    ];
  };
  art = {
    on = [ "linux" ];
    gui = true;
    pkgs = p: with p; [
      gimp krita
      losslesscut-bin # Cut videos without re-encoding.
    ];
    native = { pacman = [ "gimp" "krita" ]; apt = [ "gimp" "krita" ]; apk = [ "gimp" "krita" ]; };
  };
  social = {
    on = [ "linux" ];
    gui = true;
    pkgs = p: with p; [
      _64gram # telegram-desktop
      goofcord # Discord client: Vencord, Equicord... Optimized.
    ];
  };
  sharing = {
    on = [ "linux" ];
    gui = true;
    pkgs = p: with p; [
      localsend
      warp # Online file transfer (GNOME Warp, not Cloudflare).
    ];
  };
  remote-desktop = { on = [ "linux" ]; gui = true; pkgs = p: [ p.moonlight-qt ]; native = { cask = [ "moonlight" ]; }; };
  security = { on = [ "linux" ]; pkgs = p: with p; [ johnny john ]; }; # John the Ripper, GUI + CLI
  topgrade = {
    # Updates what MolniOS does not manage (flatpak, cargo, firmware...),
    # and runs `molnios --update` for the rest. See apps/topgrade.nix.
    file = apps + "/topgrade.nix";
    native = { pacman = [ "topgrade" ]; brew = [ "topgrade" ]; };
  };

  # ── System-level apps: a NixOS module on NixOS, the distro elsewhere ──
  steam = {
    on = [ "linux" "darwin" ];
    # Needs 32-bit libs, udev rules and an FHS env: the NixOS module, or the distro.
    nix = [ "nixos" ];
    nixos = nixos + "/system/gaming.nix"; # programs.steam + gamemode + mangohud
    gui = true;
    native = { pacman = [ "steam" ]; apt = [ "steam-installer" ]; cask = [ "steam" ]; };
  };
  gamemode = {
    on = [ "linux" ];
    nix = [ "nixos" ];
    nixos = nixos + "/system/gaming.nix";
    native = { pacman = [ "gamemode" "lib32-gamemode" ]; apt = [ "gamemode" ]; };
  };
  tailscale = {
    on = [ "linux" ];
    nix = [ "nixos" ];
    nixos = nixos + "/system/expose.nix"; # tailscale + Sunshine ports on tailscale0
    native = { pacman = [ "tailscale" ]; apk = [ "tailscale" ]; };
    services = { systemd = [ "tailscaled.service" ]; openrc = [ "tailscale" ]; };
  };
  cloudflare-warp = {
    on = [ "linux" "darwin" ];
    nix = [ "nixos" ];
    nixos = nixos + "/system/vpn.nix";
    native = { aur = [ "cloudflare-warp-bin" ]; cask = [ "cloudflare-warp" ]; };
    services = { systemd = [ "warp-svc.service" ]; };
  };
  sunshine = { on = [ "nixos" ]; nixos = nixos + "/system/rdp.nix"; }; # game streaming host
  syncthing = { on = [ "nixos" ]; nixos = nixos + "/system/syncthing.nix"; };

  # ── Optional, off by default (listed so hosts can turn them on) ────────
  activity-watch = { file = apps + "/activity-watch.nix"; on = [ "systemd" ]; };
  ollama = { file = apps + "/ollama.nix"; on = [ "linux" ]; };
  variety = { file = apps + "/variety.nix"; on = [ "linux" ]; gui = true; };
}
