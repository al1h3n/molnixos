# Rofi config: live link into dotfiles. Its paths use ~/.local/share/molnios,
# which rofi expands itself.
{ ... }: {
  molni.links.".config/rofi/config.rasi" = "config/rofi.rasi";
}
