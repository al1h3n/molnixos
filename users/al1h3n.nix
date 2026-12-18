# A user = this file. Its NAME is the login name (users/<login>.nix), so the
# name is written nowhere else: hosts include every user in users/ unless they
# list `users = [ ... ]` themselves.
#
# Everything here follows person to every machine (NixOS, macOS, Arch...).
# Machine-specific things (hardware, desktop) belong in hosts/<name>/ instead.
# Apps machine cannot run are skipped there quietly (e.g. Hyprland on macOS).
{
  login = "al1h3n";
  hosts = [ "nixOS-MolniPC" ];
  description = "MolniOS owner";

  # Bundles from profiles/ (or paths to your own profile files).
  profiles = [
    "base" "dev" "desktop"
    "virtualization"
    "media" "music" "recording"
    "gaming" "minecraft" #  "gaming-launchers" "steam"
    "connections" "rdp-client" "rdp-server"
    "study" "art" "social" "fun"
    "utilities" # "hacking"
    "hyprland" "niri" "noctalia"
  ];

  # Single apps on top of profiles (modules/home/registry.nix).
  apps = [
    # Apps.
    "librewolf"
    "walker" "yofi" # rofi alternatives to try (the menu: launch-menu.sh -w / -Y)
    "feh"
    "gaming-launchers"

    # CLI apps and programming.
    "zellij" "kitty" "yazi"
    "lsp" "shells"
    # "ocr"

    # Services.
    "airpods" "activity-watch"
  ];

  # Where your dotfiles come from. Default: github:al1h3n/molnios-shared,
  # cloned to ~/.local/share/molnios/shared.
  # dotfiles = { repo = "someone/other-dotfiles"; path = "/home/me/dots"; };
}
