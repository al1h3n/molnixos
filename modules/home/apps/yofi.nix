# yofi - minimal layer-shell launcher (Hyprland, niri), another rofi
# alternative. nixpkgs package + Home Manager module; no daemon.
#   yofi                       apps        yofi binapps   binaries in $PATH
#   yofi -p <prompt> dialog    dmenu mode for scripts (the MolniOS menu: -Y)
# Settings: programs.yofi.settings (~/.config/yofi/yofi.config, TOML).
{ ... }: {
  programs.yofi.enable = true;
}
