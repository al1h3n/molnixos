# User-wide hyprland module.
# On Arch/Alpine compositor comes from pacman/apk (registry: prefer), and
# Home Manager only writes the config: package = null.
{ pkgs, lib, variables, molni, ... }:
let
  fromNix = molni.useNix "hyprland";
in {
  # Enabling Hyprland.
  wayland.windowManager.hyprland = {
    enable = true;
    package = if fromNix then pkgs.hyprland else null;
    portalPackage = if fromNix then pkgs.xdg-desktop-portal-hyprland else null;
    # Keeps graphical-session.target active, as required by capture portal.
    systemd.enable = molni.hasSystemd;
    configType = "lua";
    # Let Home Manager generate session hooks while loading live shared config.
    extraConfig = ''
      dofile(${builtins.toJSON variables.hyprland})
    '';
    xwayland.enable = true;
  };

  # No-nix mode: Home Manager would generate hyprland.lua; link the shared one.
  molni.fallbackLinks.".config/hypr/hyprland.lua" = "config/hyprland/hyprland.lua";

  # Packages.
  xdg.portal.extraPortals = lib.optionals fromNix [ pkgs.xdg-desktop-portal-hyprland ];
  home.packages = with pkgs; [
    hyprmod
    hyprmoncfg
  ] ++ lib.optionals fromNix [
    # Plugins must be built against exact Hyprland that loads them, so
    # they only work with nixpkgs Hyprland.
    hyprglass
    hypr3d # Loaded by the shared Lua config from the Home Manager profile.
    # Config autocompletion - lua-language-server
  ];
}
