{ pkgs, variables, ... }: {
  home.packages = [ pkgs.(rofi.override { plugins = [ rofi-emoji rofi-calc ];}) ];
  xdg.configFile."rofi/config.rasi".text = builtins.replaceStrings
    [ "~/.local/share/molnios" ][ variables.lshared ]
    (builtins.readFile variables.rofi);
}