# registry.nix - every app MolniOS knows how to install, on every OS.
#
# A host turns an app on by listing its name in `apps = [ ... ]`
# (hosts/<name>/default.nix). lib/resolve.nix then reads the entry below and
# decides where app comes from on that host:
#
#   "nix"    - nixpkgs (declarative, same version on every OS).
#   "native" - the distro package manager (pacman/AUR, apt, apk, Homebrew).
#              Used when nix cannot do the job well on that OS, or when the
#              host's preset is "hybrid" and the app is a GUI app.
#   skipped  - not possible on this OS; the reason is printed as a warning.
#
# The app's *configuration* (dotfiles, `file` below) is applied either way.
# That is point: package from wherever works, config always from MolniOS.
#
# Fields (all optional except where noted):
#   file     - Home Manager module with the app's settings/dotfiles.
#   pkgs     - nixpkgs packages, installed only when the source is "nix".
#              Use this for apps without a Home Manager `programs.<x>` module.
#   on       - OS families the app makes sense on.           default [ "all" ]
#   nix      - where the nixpkgs package actually works.     default = on
#   prefer   - where the native package should win even though nix works
#              (login shells, screen lockers, compositors on rolling distros).
#   needs    - p: [ packages ] its files/system module rely on: checked for the
#              host's platform, NOT installed. Default: pkgs.<app name> when it
#              exists and the app has no `pkgs`. Use it for apps whose module
#              installs the package (gaming, tailscale...). `needs = _: [ ];`
#              turns the check off.
#
# Every app is judged by its packages (lib/resolve.nix), not by file paths:
# one bad entry in `pkgs` is dropped with a warning, the rest installs. A bad
# `needs`, or all `pkgs` bad, drops the whole app (file, system module,
# services, links) with a warning, or uses the distro package if known.
#   gui      - true for graphical apps (the "hybrid" preset installs these natively).
#   native   - distro package names: pacman aur apt apk brew cask mas.
#   services - native services to enable: { systemd = [ ... ]; openrc = [ ... ]; }
#   nixos, darwin, systemManager
#            - system-level module imported when the app is enabled on that
#              kind of host (e.g. steam -> programs.steam on NixOS).
#
# Families: all, linux, systemd (nixos arch debian), distro (arch debian alpine),
# nonNixos (darwin + distro), or single OS: nixos darwin arch debian alpine.
#
# Every native name is checked against the real repositories by
# tests/verify-native.sh (CI). Run it after adding or renaming one.
let
  apps = ./apps;
  nixos = ../nixos;
in
{
  # ── Shells and terminal ────────────────────────────────────────────────
  fish = {
    file = apps + "/fish.nix";
    # Login shell from ~/.nix-profile breaks logins if nix ever breaks, and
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
    ] ++ p.lib.optionals p.stdenv.hostPlatform.isLinux [
      impala bluetui wiremix # Wi-Fi (iwd), Bluetooth, PipeWire TUIs.
    ];
    # Only used by no-nix preset (nix is preferred everywhere else).
    native = {
      pacman = [ "curl" "wget" "git" "openssh" "fastfetch" "btop" "duf" "bat" "eza" "fzf" "ripgrep" "fd" "zoxide" "jq" "gum" "tealdeer" ];
      apt = [ "curl" "wget" "git" "openssh-client" "fastfetch" "btop" "duf" "bat" "eza" "fzf" "ripgrep" "fd-find" "zoxide" "jq" "tealdeer" ];
      apk = [ "curl" "wget" "git" "openssh-client-default" "fastfetch" "btop" "duf" "bat" "eza" "fzf" "ripgrep" "fd" "zoxide" "jq" "gum" "tealdeer" ];
      brew = [ "wget" "fastfetch" "btop" "duf" "bat" "eza" "fzf" "ripgrep" "fd" "zoxide" "jq" "gum" "tealdeer" ];
    };
  };
  nix-tools = {
    # Cheat sheet: molnios-shared documentation/nix.md.
    pkgs = p: with p; [
      nh # nh os|darwin|home switch, nh clean, nh search: compact build view, package diff, self-sudo.
      nix-output-monitor # nom: build tree + progress for nom build/shell/develop, nom-shell.
      nvd # Package diff of two generations / store paths (nvd diff old new).
      nurl # Fetcher call + hash from a URL: nurl https://github.com/o/r [rev].
      nix-search-tv # Fuzzy search of nixpkgs, NixOS + Home Manager options (`nq` in fish/zsh).
    ];
  };
  zellij = {
    # Terminal multiplexer. Nix where it can, distro package otherwise.
    # Config: every launcher passes -c (molnios-shared/config/zellij/config.kdl).
    pkgs = p: [ p.zellij ];
    native = { pacman = [ "zellij" ]; apk = [ "zellij" ]; brew = [ "zellij" ]; }; # Debian: none, nix only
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
    needs = p: [ p.neovim ];
    # No-nix preset: plain neovim only (LazyVim setup itself needs nix).
    native = { pacman = [ "neovim" ]; apt = [ "neovim" ]; apk = [ "neovim" ]; brew = [ "neovim" ]; };
  };
  yazi = {
    file = apps + "/yazi.nix";
    # RAR support comes from overlay in lib/default.nix.
    pkgs = p: [ p.yazi ];
    native = { pacman = [ "yazi" ]; apk = [ "yazi" ]; brew = [ "yazi" ]; };
  };
  lsp = { file = apps + "/lsp.nix"; }; # Servers/linters + extras for LazyVim and VSCodium (dev profile).
  shells = { file = apps + "/shells.nix"; };
  vibecoding = { file = apps + "/vibecoding.nix"; };
  yt-x = { file = apps + "/yt-x.nix"; on = [ "linux" "darwin" ]; };
  config-cleanup = { file = apps + "/config-cleanup.nix"; on = [ "linux" ]; };

  # ── Look and feel (Linux desktops) ─────────────────────────────────────
  cursor = { file = apps + "/cursor.nix"; on = [ "linux" ]; };
  fonts = { file = apps + "/fonts.nix"; };
  ui = { file = apps + "/ui.nix"; on = [ "linux" ]; };
  kvantum = {
    # Optional Qt style engine + Kvantum Manager. ui.nix uses Fusion so
    # Noctalia colours apply; Kvantum themes use their own colours.
    on = [ "linux" ];
    gui = true;
    pkgs = p: [ p.qt6Packages.qtstyleplugin-kvantum p.libsForQt5.qtstyleplugin-kvantum p.gruvbox-kvantum ];
    native = { pacman = [ "kvantum" ]; };
  };
  icons = { file = apps + "/icons.nix"; on = [ "linux" ]; };
  icons-papirus = { file = apps + "/icons-papirus.nix"; on = [ "linux" ]; needs = p: [ p.papirus-icon-theme ]; };
  # Builds two icon themes from their GitHub master branch (NOT pinned: impure, see ai-docs ISSUES 7).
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
    # config, so Debian uses nixpkgs build (+ Home Manager's GPU module).
    prefer = [ "arch" "alpine" ];
    native = { pacman = [ "hyprland" "xdg-desktop-portal-hyprland" ]; apk = [ "hyprland" ]; };
  };
  hyprlock = {
    # Config: molnios-shared/config/hypr/hyprlock*.conf (passed with -c).
    pkgs = p: [ p.hyprlock ];
    on = [ "linux" ];
    gui = true;
    # Nix-built screen locker cannot check passwords on other distros: PAM's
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
  noctalia = { file = apps + "/noctalia.nix"; on = [ "linux" ]; gui = true; native = { pacman = [ "noctalia" ]; }; };
  window-manager = { file = apps + "/window-manager.nix"; on = [ "linux" ]; gui = true; };
  hardware-tools = {
    # Need udev rules / system D-Bus service, which user's nix profile cannot add.
    on = [ "linux" ];
    nix = [ "nixos" ];
    pkgs = p: [ p.brightnessctl p.blueman ];
    native = {
      pacman = [ "brightnessctl" "blueman" ];
      apt = [ "brightnessctl" "blueman" ];
      apk = [ "brightnessctl" "blueman" ];
    };
  };
  rofi = {
    file = apps + "/rofi.nix";
    pkgs = p: [ (p.rofi.override { plugins = [ p.rofi-emoji p.rofi-calc ]; }) ];
    on = [ "linux" ];
    gui = true;
    # Debian: plain rofi 1.7 only (X11 build, runs through XWayland; no emoji/calc plugins).
    native = {
      pacman = [ "rofi" "rofi-emoji" "rofi-calc" ];
      apt = [ "rofi" ];
      apk = [ "rofi" "rofi-emoji" "rofi-calc" ];
    };
  };
  # rofi alternatives (nixpkgs + Home Manager modules, no flakes).
  walker = {
    file = apps + "/walker.nix";
    needs = p: [ p.walker p.elephant ];
    on = [ "linux" ];
    gui = true;
    native = { aur = [ "walker-bin" "elephant-all-bin" ]; };
  };
  yofi = { file = apps + "/yofi.nix"; on = [ "linux" ]; gui = true; native = { aur = [ "yofi-bin" ]; apk = [ "yofi" ]; }; };
  waypaper = { file = apps + "/waypaper.nix"; on = [ "linux" ]; };
  feh = {
    file = apps + "/feh.nix";
    pkgs = p: [ p.feh ];
    on = [ "linux" ];
    gui = true;
    native = { pacman = [ "feh" ]; apt = [ "feh" ]; apk = [ "feh" ]; };
  };
  thunar = {
    file = apps + "/thunar.nix";
    on = [ "linux" ];
    gui = true;
    # NixOS installs Thunar system-wide (programs.thunar); other distros need
    # gvfs for trash/mounts, which is system service.
    nix = [ "nixos" ];
    native = { pacman = [ "thunar" "gvfs" ]; apt = [ "thunar" "gvfs" ]; apk = [ "thunar" "gvfs" ]; };
  };
  peazip = { file = apps + "/peazip.nix"; on = [ "linux" ]; gui = true; };
  airpods = { file = apps + "/airpods.nix"; on = [ "systemd" ]; };
  polkit-hypr = { file = apps + "/polkit-hypr.nix"; on = [ "systemd" ]; };

  # ── GUI apps ───────────────────────────────────────────────────────────
  librewolf = {
    file = apps + "/librewolf.nix";
    on = [ "linux" "darwin" ];
    nix = [ "linux" ];
    gui = true;
    native = { pacman = [ "librewolf" ]; cask = [ "librewolf" ]; };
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
    # Package installed by apps/vscodium.nix (wrapped with LSP PATH); `needs`
    # defaults to p.vscodium.
    file = apps + "/vscodium.nix";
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
    needs = p: [ p.obs-studio ];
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
    # GUI is useless without libvirt daemon, which is system service.
    prefer = [ "distro" ];
    native = {
      pacman = [ "virt-manager" "libvirt" "qemu-desktop" "dnsmasq" ];
      apt = [ "virt-manager" "libvirt-daemon-system" ];
      apk = [ "virt-manager" "libvirt-daemon" "qemu-system-x86_64" ];
    };
    services = { systemd = [ "libvirtd.socket" ]; openrc = [ "libvirtd" ]; };
  };
  mac = { file = apps + "/mac.nix"; on = [ "darwin" ]; };

  # ── App groups (were all in home/user.nix) ─────────────────────────────
  multimedia = {
    file = apps + "/multimedia.nix";
    on = [ "linux" ];
    pkgs = p: with p; [
      mpv # Default audio/video player (system/xdg.nix).
      font-manager # Its Font Viewer launcher is hidden (multimedia.nix).
      ffmpegthumbnailer
      songrec imagemagick yt-dlp # imagemagickBig only adds Ghostscript (PS/EPS); PDFs: poppler
      nsxiv geeqie # gthumb uses pixbuf, not imagemagick
      cliamp # Listen to a variety of sources.
      blanket # Like Elpy on Linux.
    ];
  };
  utilities = {
    on = [ "linux" ];
    pkgs = p: with p; [
      cpu-x tealdeer zenity pay-respects piper openrgb-with-all-plugins
      dupeguru # To remove duplicated files. Add game directories to exceptions.
      bitwarden-desktop # Password manager.
      gopeed # Fast downloader.
      gparted speedtest-cli
      gowall # Wallpaper tools. Doesn't fit well with waypaper.
    ];
  };
  anifetch = { file = apps + "/anifetch.nix"; on = [ "linux" ]; }; # animated fastfetch
  fun-cli-utilities = {
    on = [ "linux" ];
    pkgs = p: with p; [
      pokemon-colorscripts
      genact # Random logs.
      hollywood # Crazy ass random hacker stuff.
      cbonsai lavat pipes-rs cmatrix unimatrix
      cava
      mapscii # Map.
      toilet tuilet # Rich print.
      setrixtui # Falling-sand Tetris (pkgs/setrixtui.nix).
      tty-clock termdown globe-cli countryfetch
    ];
  };
  fun = {
    on = [ "linux" ];
    pkgs = p: with p; [
      cool-retro-term # RMB to change profile.
    ];
  };
  study = {
    on = [ "linux" ];
    pkgs = p: with p; [
      (anki.withAddons (with ankiAddons; [ passfail2 anki-connect review-heatmap ]))
      zathura # PDF viewer.
    ];
  };
  study-misc = {
    on = [ "linux" ];
    pkgs = p: with p; [
      dialect # Translator
      noteshrink # Photos of copybooks -> clean, compressed scans.
      speedread # Read plain text fast.
    ];
  };
  ocr = {
    # Tesseract with its languages (apps/ocr.nix; nix languages are set there).
    file = apps + "/ocr.nix";
    needs = p: [ p.tesseract5 ];
    on = [ "linux" "darwin" ];
    # Same languages from the distro. chi_sim: tesseract-data-chi_sim,
    # tesseract-ocr-chi-sim, tesseract-ocr-data-chi_sim (brew: in tesseract-lang).
    native = {
      pacman = [ "tesseract" "tesseract-data-eng" "tesseract-data-rus" ];
      apt = [ "tesseract-ocr" "tesseract-ocr-eng" "tesseract-ocr-rus" ];
      apk = [ "tesseract-ocr" "tesseract-ocr-data-eng" "tesseract-ocr-data-rus" ];
      brew = [ "tesseract" "tesseract-lang" ]; # tesseract has eng; tesseract-lang adds the rest
    };
  };
  notes = {
    on = [ "linux" "darwin" ];
    gui = true;
    # notion-app is aarch64-darwin only: other platforms drop it with a warning.
    pkgs = p: [ p.obsidian p.notion-app ];
    native = { pacman = [ "obsidian" ]; cask = [ "obsidian" "notion" ]; };
  };
  proton = {
    on = [ "linux" ];
    pkgs = p: with p; [
      protontricks # Fix tool if a game does not start.
      protonplus # Manage Proton versions (better protonup-qt).
    ];
  };
  gaming-launchers = {
    on = [ "linux" "darwin" ];
    nix = [ "linux" ]; # heroic in nixpkgs is Linux-only
    gui = true;
    pkgs = p: [ p.heroic ]; # Epic, GOG and Amazon games.
    native = { aur = [ "heroic-games-launcher-bin" ]; cask = [ "heroic" ]; };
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
      dorion # goofcord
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
  moonlight = { on = [ "linux" ]; gui = true; pkgs = p: [ p.moonlight-qt ]; native = { cask = [ "moonlight" ]; }; };
  hacking = { on = [ "linux" ]; pkgs = p: with p; [ johnny john ]; }; # John the Ripper, GUI + CLI
  topgrade = {
    # Updates what MolniOS does not manage (flatpak, cargo, firmware...),
    # and runs `molnios --update` for the rest. See apps/topgrade.nix.
    file = apps + "/topgrade.nix";
    native = { aur = [ "topgrade-bin" ]; brew = [ "topgrade" ]; }; # left Arch repos: AUR
  };

  # ── System-level apps: NixOS module on NixOS, distro elsewhere ──
  steam = {
    on = [ "linux" "darwin" ];
    # Needs 32-bit libs, udev rules and FHS env: NixOS module, or distro.
    nix = [ "nixos" ];
    nixos = nixos + "/system/steam.nix"; # programs.steam
    gui = true;
    native = {
      pacman = [ "steam" ];
      apt = [ "steam-installer" ];
      cask = [ "steam" ];
    };
  };
  gaming = {
    file = apps + "/gaming.nix"; # MangoHud config
    on = [ "linux" ];
    nix = [ "nixos" ];
    nixos = nixos + "/system/gaming.nix"; # programs.gamemode + mangohud
    needs = p: [ p.gamemode p.mangohud ];
    native = {
      pacman = [ "gamemode" "lib32-gamemode" "mangohud" ];
      apt = [ "gamemode" "mangohud" ];
    };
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

  # ── Full desktop environments (NixOS only; add the name to `apps`) ─────
  gnome = { on = [ "nixos" ]; nixos = nixos + "/desktop/gnome.nix"; needs = _: [ ]; };
  plasma = { on = [ "nixos" ]; nixos = nixos + "/desktop/plasma.nix"; needs = _: [ ]; };
  xfce = { on = [ "nixos" ]; nixos = nixos + "/desktop/xfce.nix"; needs = _: [ ]; };
  # Lightweight X11 tiling WM for old machines. Needs the sxwm flake input
  # and overlay (flake.nix, lib/default.nix) uncommented first.
  # sxwm = { on = [ "nixos" ]; nixos = nixos + "/desktop/sxwm.nix"; gui = true; };

  # ── Optional, off by default (listed so hosts can turn them on) ────────
  activity-watch = { file = apps + "/activity-watch.nix"; on = [ "systemd" ]; needs = p: [ p.aw-server-rust ]; };
  ollama = { file = apps + "/ollama.nix"; on = [ "linux" ]; };
  variety = { file = apps + "/variety.nix"; on = [ "linux" ]; gui = true; };

  # One app per entry. Where nixpkgs or a package manager lacks one, the
  # resolver warns on that host (same as notion-app off aarch64-darwin).
  blender = {
    on = [ "linux" "darwin" ];
    gui = true;
    pkgs = p: [ p.blender ];
    native = { pacman = [ "blender" ]; apt = [ "blender" ]; apk = [ "blender" ]; cask = [ "blender" ]; };
  };

  # Office suites: pick one.
  libreoffice = {
    on = [ "linux" "darwin" ];
    gui = true;
    # libreoffice-fresh does not build on macOS; libreoffice-bin is the macOS one.
    pkgs = p: [ (if p.stdenv.hostPlatform.isDarwin then p.libreoffice-bin else p.libreoffice-fresh) ];
    native = { pacman = [ "libreoffice-fresh" ]; apt = [ "libreoffice" ]; apk = [ "libreoffice" ]; cask = [ "libreoffice" ]; };
  };
  freeoffice = {
    # SoftMaker FreeOffice (unfree). nixpkgs: x86_64-linux only. Debian has it
    # only from SoftMaker's own repository, Alpine not at all.
    on = [ "linux" "darwin" ];
    gui = true;
    pkgs = p: [ p.freeoffice ];
    native = { aur = [ "freeoffice" ]; cask = [ "softmaker-freeoffice" ]; };
  };
  openoffice = {
    # Apache OpenOffice: not in nixpkgs, Debian or Alpine.
    on = [ "linux" "darwin" ];
    nix = [ ];
    needs = _: [ ];
    gui = true;
    native = { aur = [ "openoffice-bin" ]; cask = [ "openoffice" ]; };
  };

  # PDF editors.
  stirling-pdf = {
    on = [ "linux" "darwin" ];
    gui = true;
    pkgs = p: [ p.stirling-pdf-desktop ];
    native = { aur = [ "stirling-pdf-desktop-bin" ]; cask = [ "stirling-pdf" ]; };
  };
  masterpdfeditor = {
    # Unfree. nixpkgs: Linux only.
    on = [ "linux" "darwin" ];
    gui = true;
    pkgs = p: [ p.masterpdfeditor ];
    native = { aur = [ "masterpdfeditor" ]; cask = [ "master-pdf-editor" ]; };
  };

  zotero = {
    # Reference manager. Not in Debian.
    on = [ "linux" "darwin" ];
    gui = true;
    pkgs = p: [ p.zotero ];
    native = { pacman = [ "zotero" ]; apk = [ "zotero" ]; cask = [ "zotero" ]; };
  };
  upscayl = {
    # AI image upscaler. nixpkgs: x86_64-linux and aarch64-darwin.
    on = [ "linux" "darwin" ];
    gui = true;
    pkgs = p: [ p.upscayl ];
    native = { aur = [ "upscayl-bin" ]; cask = [ "upscayl" ]; };
  };
  appflowy = {
    # Notes (Notion-like, unfree). nixpkgs: x86_64-linux and aarch64-darwin.
    on = [ "linux" "darwin" ];
    gui = true;
    pkgs = p: [ p.appflowy ];
    native = { aur = [ "appflowy-bin" ]; cask = [ "appflowy" ]; };
  };
  deskreen = {
    # Use another device's browser as a second screen. nixpkgs: Linux only.
    on = [ "linux" "darwin" ];
    gui = true;
    pkgs = p: [ p.deskreen ];
    native = { aur = [ "deskreen-bin" ]; cask = [ "deskreen" ]; };
  };
  rusty-rain = {
    # Matrix rain in the terminal. Not in nixpkgs: AUR only.
    nix = [ ];
    needs = _: [ ];
    native = { aur = [ "rusty-rain" ]; };
  };
  superfile = {
    # TUI file manager.
    pkgs = p: [ p.superfile ];
    native = { pacman = [ "superfile" ]; brew = [ "superfile" ]; };
  };

  # Bars (noctalia already has one).
  waybar = {
    on = [ "linux" ];
    gui = true;
    pkgs = p: [ p.waybar p.pulseaudio ]; # pulseaudio: pactl for mechabar's volume.sh
    native = { pacman = [ "waybar" ]; apt = [ "waybar" ]; apk = [ "waybar" ]; };
  };
  pavucontrol = {
    # PipeWire/Pulse volume mixer (GUI). wiremix (cli app) is the TUI one.
    on = [ "linux" ];
    gui = true;
    pkgs = p: [ p.pavucontrol ];
    native = { pacman = [ "pavucontrol" ]; apt = [ "pavucontrol" ]; apk = [ "pavucontrol" ]; };
  };
  mousepad = {
    # Simple GUI text editor.
    on = [ "linux" ];
    gui = true;
    pkgs = p: [ p.mousepad ];
    native = { pacman = [ "mousepad" ]; apt = [ "mousepad" ]; apk = [ "mousepad" ]; };
  };
  wayle = {
    # Wayland desktop shell (bar, panels).
    on = [ "linux" ];
    gui = true;
    pkgs = p: [ p.wayle ];
    native = { aur = [ "wayle-bin" ]; };
  };
}
