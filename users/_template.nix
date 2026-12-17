# _template - one person. molnios.sh copies this to users/<login>.nix the first
# time you run it. The FILE NAME is the login: no user name is written anywhere
# else. Follows you to every machine; per-machine tweaks live in the host file
# (`exclude`, `excludeProfiles`, `userOverrides.<login>`).
{
  description = "";

  # Account name when it differs from the file name (one person, several
  # files for different machines). Default: the file name.
  # login = "alice";
  # Only these hosts may use this file (others skip it when they take every user).
  # hosts = [ "MolniLaptop" ];

  # Bundles from profiles/ (profiles/_template.nix shows how to write one).
  # A path works too: ./my-profile.nix
  profiles = [ "base" "dev" ];

  # Extra single apps (modules/home/registry.nix).
  apps = [ ];

  # Other dotfiles than distro.nix `dotfilesRepo`:
  # dotfiles = { repo = "you/your-dotfiles"; branch = "dev"; path = "/home/you/dots"; };
  # Installer fork or branch (provides the `molnios` command):
  # installer = { repo = "you/your-installer"; branch = "dev"; };

  # Replace one app's config with another file from the dotfiles repo:
  # links = { ".config/kitty/kitty.conf" = "config/kitty/minimal.conf"; };

  # Force a package source per app: "nix" | "native" | "skip".
  # sources = { kitty = "native"; };

  # Own Home Manager modules (paths), loaded on every OS:
  # homeModules = [ ./my-home.nix ];

  # Different home folder / dotfile cache (defaults: /home/<login> or /Users/<login>):
  # home = "/data/home/you";
}
