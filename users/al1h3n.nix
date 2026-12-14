# A user = this file. Its NAME is the login name (users/<login>.nix), so the
# name is written nowhere else: hosts include every user in users/ unless they
# list `users = [ ... ]` themselves.
#
# Everything here follows the person to every machine (NixOS, macOS, Arch...).
# Machine-specific things (hardware, desktop) belong in hosts/<name>/ instead.
# Apps a machine cannot run are skipped there quietly (e.g. Hyprland on macOS).
{
  description = "MolniOS owner";

  # Bundles from profiles/ (or paths to your own profile files).
  profiles = [
    "base" "dev"
    "media" "gaming" "connections" "virtualization"
    "study" "art" "social" "fun" "security" "utilities"
  ];

  # Single apps on top of the profiles (modules/home/registry.nix).
  apps = [
    "librewolf"
    "walker" "yofi" # rofi alternatives to try (the menu: launch-menu.sh -w / -Y)
  ];

  # Where your dotfiles come from. Default: github:al1h3n/molnios-shared,
  # cloned to ~/.local/share/molnios/shared.
  # dotfiles = { repo = "someone/other-dotfiles"; path = "/home/me/dots"; };
}
