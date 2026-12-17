# _template - a profile: reusable bundle of apps and modules (profiles/<name>.nix).
# Files starting with "_" are not loaded. Copy to profiles/<name>.nix, or keep it
# next to a host/user and reference by path: `profiles = [ ./my-profile.nix ];`.
# Reference by name from hosts, users or other profiles: `profiles = [ "<name>" ]`.
# Each profile applies once, even when several others include it.
{
  # Build on other profiles.
  profiles = [ "base" ];

  # Registry apps (modules/home/registry.nix).
  apps = [ "kitty" ];

  # Your own modules, per kind of system. Paths are relative to this file.
  homeModules = [ ]; # Home Manager, every OS
  nixosModules = [ ]; # NixOS hosts only
  darwinModules = [ ]; # macOS hosts only
  systemModules = [ ]; # Arch/Debian (system-manager) only

  # Different dotfiles: another repo, or another folder for the checkout.
  # dotfiles = { repo = "someone/their-dotfiles"; branch = "dev"; path = "/home/me/dots"; };
  # installer = { repo = "me/my-installer"; branch = "dev"; };

  # Different config file for one app (relative to the dotfiles checkout).
  # links = { ".config/kitty/kitty.conf" = "config/kitty/minimal.conf"; };

  # Package source per app: "nix", "native" or "skip".
  # sources = { kitty = "native"; };

  # Any other key (preset, timeZone, ...): last layer wins.
}
