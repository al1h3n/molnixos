# Rofi config: live link into dotfiles. Its paths use ~/.local/share/molnios,
# which rofi expands itself (v1 rewrote them while evaluating, which tied
# file to flake input instead of your checkout).
{ ... }: {
  molni.links.".config/rofi/config.rasi" = "config/rofi.rasi";
}
