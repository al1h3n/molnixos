{ pkgs, lib, variables, ... }: {
  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      source ${toString variables.fish}
    '';
  };
  # No-nix mode: link the shared config.fish into place directly.
  molni.fallbackLinks.".config/fish/config.fish" = "config/fish/config.fish";
  home = {
    # Only plugins that build on this platform (fzf-fish is marked broken on
    # macOS in nixpkgs right now) - the filter keeps one list for every OS.
    packages = lib.filter
      (p: lib.meta.availableOn pkgs.stdenv.hostPlatform p && !(p.meta.broken or false))
      (with pkgs.fishPlugins; [
        tide # Theme for fish.
        fzf-fish autopair sponge plugin-git
      ]);
  };

}