{ pkgs, variables, ... }: {
  programs.zsh = {
    enable = true;
    initContent = ''
      source ${toString variables.zsh}
      source ${toString variables.zsh_theme}
    '';
  };
  home = {
    packages = with pkgs;[
      zoxide
      sheldon # zinit
    ];
  };
  molni.links.".config/sheldon/plugins.toml" = "config/zsh/sheldon.toml";
  # No-nix mode: the shared .zshrc and theme go straight into $HOME.
  molni.fallbackLinks = {
    ".zshrc" = "config/zsh/.zshrc";
    ".p10k.zsh" = "config/zsh/.p10k.zsh";
  };
}