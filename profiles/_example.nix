# _example - how to write your own profile. Files starting with "_" are not
# loaded as profiles; copy this to profiles/<name>.nix (or next to your host,
# then use it as `profiles = [ ./my-profile.nix ];`).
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
  # dotfiles = { repo = "someone/their-dotfiles"; path = "/home/me/dots"; };

  # Different config file for one app (relative to the dotfiles checkout).
  # links = { ".config/kitty/kitty.conf" = "config/kitty/minimal.conf"; };

  # Package source per app: "nix", "native" or "skip".
  # sources = { kitty = "native"; };
}
