{ ... }: {
  # Live link: edit in dotfiles, no rebuild. (matugen needs none: every call
  # passes -c $MOLNIOS_DIR/config/theming/matugen.toml.)
  molni.links.".config/wallust/wallust.toml" = "config/theming/wallust.toml";
}
