{ config, lib, variables, ... }: {
  # Live links: edit the theming files in the dotfiles, no rebuild.
  molni.links = {
    ".config/matugen/config.toml" = "config/theming/matugen.toml";
    ".config/wallust/wallust.toml" = "config/theming/wallust.toml";
  };
  xdg.configFile = {
    "matugen/templates/colors.sh".source =
      config.lib.file.mkOutOfStoreSymlink "${variables.shared}/matugen/templates/colors.sh";
    "matugen/templates/colors.vim".source =
      config.lib.file.mkOutOfStoreSymlink "${variables.shared}/matugen/templates/colors.vim";
  };

  home.activation.removeMatugenTemplates = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    rm -f "${config.xdg.configHome}/matugen/templates/colors.sh"
    rm -f "${config.xdg.configHome}/matugen/templates/colors.vim"
  '';
}
