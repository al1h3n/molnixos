# Main system-wide configuration file for MolnixOS.
# Definitions: lambda - function without a name (literally any.nix file)
# `variables` comes from lib/variables.nix (built from ./default.nix).
{ config, lib, pkgs, inputs, variables, ... }:

let
  applefonts = inputs.apple-fonts.packages.${pkgs.stdenv.hostPlatform.system};
in {
  # 1. Import files.
  imports = [
      # Hardware.
      # Per machine, never committed: molnios.sh copies /etc/nixos/hardware-configuration.nix
      # here and stages it (flakes only see files git knows about).
      (if builtins.pathExists ./hardware-configuration.nix then ./hardware-configuration.nix
       else throw ''
         hosts/${variables.host_name}/hardware-configuration.nix is missing (or not known to git).
         Run `molnios`, or by hand from the molnixos checkout:
           cp /etc/nixos/hardware-configuration.nix hosts/${variables.host_name}/
           git add -f hosts/${variables.host_name}/hardware-configuration.nix
       '')
      ../../modules/nixos/hardware
      ../../modules/nixos/hardware/mouse.nix
      ../../modules/nixos/hardware/mouse-logitech.nix # Remove Logi mouse failures during boot.
      ../../modules/nixos/hardware/swap.nix # Sets swap to amount of your RAM to enable proper hibernation.

      # GPU configuration.
      ../../modules/nixos/hardware/gpu-gaming.nix # If you're not a gamer disable it.
      ../../modules/nixos/hardware/nvidia # Uses propeitary drivers by default, change to nouveau one in specified directory by your needs.
      # ../../modules/nixos/hardware/vmware.nix
      # ../../modules/nixos/hardware/arc.nix
      # ../../modules/nixos/hardware/amd.nix


      # Pkgs
      ../../modules/nixos/desktop/doas.nix
      # ../../modules/nixos/desktop/plasma.nix
      # ../../modules/nixos/desktop/gnome.nix
      # ../../modules/nixos/desktop/xfce.nix
      # ../../modules/nixos/desktop/minegrub.nix # Theme for grub2.

      # System. (Hyprland, niri, Steam, libvirt, Tailscale, WARP, Sunshine and
      # Syncthing come with their apps - see profiles/ and modules/home/registry.nix.)
      ../../modules/nixos/system/updates.nix
      ../../modules/nixos/system/grub.nix # Supports dual-boot.
      # ../../modules/nixos/system/systemd-boot.nix # Better on modern systems and for UEFI bios.
      ../../modules/nixos/system/ly.nix
      ../../modules/nixos/system/logs.nix
      ../../modules/nixos/system/hosts.nix
      ../../modules/nixos/system/autolaunch.nix
      ../../modules/nixos/system/sudo.nix
      ../../modules/nixos/system/dns.nix
      ../../modules/nixos/system/time.nix
      ../../modules/nixos/system/polkit.nix
      ../../modules/nixos/system/xdg.nix
      ../../modules/nixos/system/executables.nix
      ../../modules/nixos/system/coding.nix
    ];


  # 2. Experimental features and session variables.
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # 3. System configuration (hardware).
  system.stateVersion = variables.version;
  # networking.hostName is set from hosts/MolniPC/default.nix by lib/default.nix.
  boot = {
    kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest;
    # kernelPackages = pkgs."linuxPackages_${variables.kernel}";
    supportedFilesystems = [ "ntfs" ];
    loader.efi.canTouchEfiVariables = true;
  };

  # `supportedFilesystems.ntfs` only ships ntfsprogs-plus + the kernel ntfs3
  # driver. udisks2 needs a mount.ntfs helper to fall back to when ntfs3
  # refuses a dirty/hibernated volume, otherwise it reports
  # "wrong fs type, bad option, bad superblock".
  system.fsPackages = [ pkgs.ntfs3g ];

  systemd = {
    settings.Manager.DefaultTimeoutStopSec = lib.mkForce "10s";
    services."user@".serviceConfig.TimeoutStopSec = lib.mkForce "10s";
  };

  services.xserver = {
    enable = true;
    autoRepeatDelay = 200;
    autoRepeatInterval = 35;
    desktopManager.xterm.enable = false;
    excludePackages = [ pkgs.xterm ];
  };

  # 4. Individual user configuration (software + informaiton).
  documentation.nixos.enable = false;
  users = {
    defaultUserShell = pkgs.fish;
    users.${variables.username} = {
      description = variables.user_description;
      isNormalUser = true;
      # "plugdev", "storage" and "optical" are Arch-isms: NixOS never creates
      # those groups, so listing them did nothing (`id` never showed them).
      # networkmanager + video: modules/nixos/hardware/default.nix.
      extraGroups = [ "wheel" "input" "libvirtd" "lp" "i2c" "uinput" ];
      shell = pkgs.fish;
    };
  };

  # virtualization.docker.enable = true;

  services = {
    displayManager.ly.enable = true;

    gvfs.enable = true;
    udisks2.enable = true;
    tumbler.enable = true; # Thumbnails.

    fstrim = { # SSD perfomance.
      enable = true;
      interval = "daily";
    };

    hardware.openrgb.enable = true; # OpenRGB

    # For org.freedesktop.portal.Settings (also lazyspotify).
    gnome.gnome-keyring.enable = true;

    # Power profiles. TLP is more advanced but less supported.
    tlp.enable = false;
    power-profiles-daemon.enable = true;
  };

  programs = {
    git.enable = true;
    zsh.enable = true;
    fish.enable = true;
    thunar = {
      enable = true;
      plugins = [ pkgs.thunar-volman ];
    };
    # For GVFS
    dconf.enable = true;
    xfconf.enable = true;

    gdk-pixbuf.modulePackages = [ pkgs.librsvg ];
  };

  nixpkgs.config.allowUnfree = true;

  environment = {
    variables = {
      NIXPKGS_ALLOW_UNFREE = "1";
      __VERSION = config.system.nixos.version;
      __STATE = config.system.stateVersion;
      SHARED_PATH = variables.shared;
      SHARED_MEDIA_PATH = variables.media; # Wallpapers.
      L_PATH = variables.lshared;

      # Wayland flags for nixpkgs' Chromium/Electron wrappers (IME, decorations).
      # Gone: __EGL_VENDOR_LIBRARY_DIRS (libglvnd's default already), NVD_BACKEND
      # (direct is nvidia-vaapi-driver's default since 0.0.14), ELECTRON_OZONE_PLATFORM_HINT(S)
      # (misspelt, and Electron 38+ picks Wayland by itself).
      NIXOS_OZONE_WL = "1";

      JAVA_HOME = "${pkgs.temurin-bin-21}";

      # GTK_THEME = variables.theme_gtk;

      EDITOR = "nvim";
      TERMINAL = "kitty";
    };

    # Already installed elsewhere, so not listed: curl, openssh, git, grub2
    # (grub-reboot) by NixOS itself; wget fastfetch btop duf bat eza fzf
    # ripgrep fd gum, yazi and nurl by the "cli", "yazi" and "nix-tools" apps
    # of the base profile (Home Manager, every OS).
    systemPackages = with pkgs; [
      # Main tools.
      libnotify killall ffmpegthumbnailer font-manager
      countryfetch neovim micro mousepad
      mpv file
      pavucontrol
      pulseaudio # Only the pactl/paplay clients; PipeWire is the server.
      impala bluetui wiremix # Wi-Fi, BlueTooth, PipeWire.
    ];
  };

  fonts = {
    fontDir.enable = true;
    packages = with pkgs; [
      nerd-fonts.jetbrains-mono
      applefonts.sf-pro
      applefonts.sf-pro-nerd
      applefonts.sf-mono-nerd
    ];
  };
}