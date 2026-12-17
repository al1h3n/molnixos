# _template - Home Manager config of ONE app (modules/home/apps/<app>.nix).
# Loaded when the app is enabled on the host and registered in
# modules/home/registry.nix:
#
#   myapp = {
#     file = apps + "/myapp.nix"; # this file
#     on = [ "linux" ];           # where it makes sense
#     gui = true;
#     native = { pacman = [ "myapp" ]; apt = [ "myapp" ]; };
#   };
#
# Add "myapp" to a profile (profiles/*.nix) or to a user's `apps`.
#
# Arguments: `molni` (host facts, helpers), `variables` (paths, names),
# plus the usual pkgs, lib, config.
{ config, lib, pkgs, molni, variables, ... }:
{
  # Live dotfile: symlink into the molnios-shared checkout (edit, no rebuild).
  # Source path is relative to the dotfiles repo.
  molni.links.".config/myapp/myapp.conf" = "config/myapp/myapp.conf";

  # Dotfile that needs absolute paths: write @HOME@ / @USER@ / @SHARED@ in the
  # source, then render it per user.
  # molni.templates.".config/myapp/paths.conf" = "config/myapp/paths.conf";

  # Declarative settings instead of a dotfile:
  # xdg.configFile."myapp/extra.toml".text = ''
  #   theme = "${variables.theme_gtk}"
  # '';

  # Only when nixpkgs supplies the app on this host (not distro-native).
  # home.packages = lib.optional (molni.useNix "myapp") pkgs.myapp;

  # Systemd user service, only on hosts with systemd.
  # systemd.user.services.myapp = lib.mkIf molni.hasSystemd {
  #   Unit.Description = "myapp";
  #   Service.ExecStart = lib.getExe pkgs.myapp;
  #   Install.WantedBy = [ "default.target" ];
  # };
}
