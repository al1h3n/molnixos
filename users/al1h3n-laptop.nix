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
    "media" "music"
    "gaming"
    "connections" "rdp-client"
    "study" "social" "fun"
    "utilities" # "hacking"
    "niri" "noctalia"
  ];

  # Single apps on top of profiles (modules/home/registry.nix).
  apps = [
    # Apps.
    "librewolf"
    "yofi" # rofi alternatives to try (the menu: launch-menu.sh -w / -Y)
    "feh"
    "horizon"

    # CLI apps and programming.
    "yazi"
    "lsp" "shells"

    # Services.
    "airpods"
  ];
}
