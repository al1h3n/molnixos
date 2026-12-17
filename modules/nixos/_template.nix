# _template - one NixOS system module (modules/nixos/{system,hardware,desktop}/<name>.nix).
# Import it from a host's configuration.nix, or attach it to a registry app
# with `nixos = ./path.nix;` so it loads whenever the app is enabled.
# modules/darwin/ and modules/system-manager/ follow the same shape.
{ config, lib, pkgs, variables, ... }:
let
  cfg = config.molni.myservice;
in
{
  # Own switch, so hosts toggle it with one line.
  options.molni.myservice.enable = lib.mkEnableOption "my service";

  config = lib.mkIf cfg.enable {
    services.openssh.enable = true; # replace with the real settings
    # Read the primary user from variables, never hard-code a name:
    users.users.${variables.username}.extraGroups = [ "wheel" ];
  };
}
