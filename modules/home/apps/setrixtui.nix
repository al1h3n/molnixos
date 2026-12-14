# Setrixtui - Tetris in the terminal (github:Mjoyufull/Setrixtui), from its flake.
{ pkgs, inputs, ... }: {
  home.packages = [ inputs.setrixtui.packages.${pkgs.stdenv.hostPlatform.system}.default ];
}
