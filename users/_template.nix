# Template for a new user. molnios.sh copies it to users/<your login>.nix
# the first time you run it; the file name is your login name.
{
  description = "";

  # Pick bundles from profiles/ (see profiles/_example.nix to write your own).
  profiles = [ "base" "dev" ];

  # Extra single apps (modules/home/registry.nix).
  apps = [ ];

  # Other dotfiles than github:al1h3n/molnios-shared:
  # dotfiles = { repo = "you/your-dotfiles"; };
}
