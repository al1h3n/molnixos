{ pkgs, lib, variables, molni, ... }: {
  home.packages = lib.optionals molni.isLinux [ pkgs.libxkbcommon ]; # WaylandCraft mod reads the system keymap through it.
  programs.prismlauncher = {
    enable = true;
    package = if !molni.useNix "prismlauncher" then null else pkgs.prismlauncher.override {
      # Temurin 8 has no Apple Silicon build; keep the JDKs that exist here.
      # (tryEval: nixpkgs throws "unsupported CPU" instead of marking it.)
      jdks = lib.filter (jdk: (builtins.tryEval jdk.version).success) (with pkgs; [
        temurin-bin-8
        temurin-bin-21
        temurin-bin-26
      ]);
    };
  };

  # xdg.dataFile."PrismLauncher/prismlauncher.cfg"= {
  #   source = variables.prismlauncher;
  # };
}