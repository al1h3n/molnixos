# al1h3n on the laptop: same account (`login`), fewer modules.
# Only hosts that list it get it: hosts/nixOS-Laptop/default.nix has
# `users = [ "al1h3n-laptop" ]`, and `hosts` below keeps nixOS-MolniPC (which takes
# every user file) from picking it up too.
{
  login = "al1h3n";
  hosts = [ "nixOS-Laptop" ];
  description = "MolniOS owner (laptop)";

  # Bundles from profiles/ (or paths to your own profile files).
  profiles = [
    "base" "dev" "desktop"
    "virtualization"
    "media" "recording" "music"
    "gaming"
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

    # CLI apps and programming.
    "zellij" "kitty" "yazi"
    "lsp" "shells"

    # Services.
    "airpods" "activity-watch"
  ];

  # Where your dotfiles come from. Default: github:al1h3n/molnios-shared,
  # cloned to ~/.local/share/molnios/shared.
  # dotfiles = { repo = "someone/other-dotfiles"; path = "/home/me/dots"; };
}
