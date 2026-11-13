# example-arch - template for an Arch Linux machine.
#
# The installer copies this folder to hosts/<your hostname>/, fills in
# `system` and `users = [ "<your login>" ];`. It builds:
#   homeConfigurations."<user>@<host>"  - dotfiles + nix packages (no root)
#   systemConfigs.<host>                - /etc/nix/nix.conf, sweeper timer (root)
# and installs every app whose source is "native" with pacman / paru.
{
  os = "arch";
  system = "x86_64-linux";
  stateVersion = "26.05";

  # "nix":    nixpkgs wherever it works (the default).
  # "hybrid": also take GUI apps from pacman/AUR (smaller /nix, distro GPU drivers).
  preset = "nix";

  # Force a source for one app: "nix", "native" or "skip".
  # sources = { kitty = "native"; };
  sources = { };

  # The machine's role. Personal apps come from users/<login>.nix.
  profiles = [ "hyprland" "niri" ];
}
