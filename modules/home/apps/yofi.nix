# yofi - minimal layer-shell launcher (Hyprland, niri), another rofi
# alternative. nixpkgs package + Home Manager module; no daemon.
#   yofi                       apps        yofi binapps   binaries in $PATH
#   yofi -p <prompt> dialog    dmenu mode for scripts (the MolniOS menu: -Y)
# Config: every launcher passes --config-file molnios-shared/config/yofi.config.
{ pkgs, molni, ... }: {
  programs.yofi = {
    enable = true;
    package = if molni.useNix "yofi" then pkgs.yofi else null;
  };
}
