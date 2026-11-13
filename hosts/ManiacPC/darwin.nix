# darwin.nix - ManiacPC's own system settings (was maconlyos/configuration.nix).
# Shared macOS settings live in modules/darwin/.
{ pkgs, variables, ... }: {
  # The `nix-darwin` state version, not the NixOS one. Do not bump it.
  system.stateVersion = 6;
  time.timeZone = "Asia/Almaty";

  users.users.${variables.username}.shell = pkgs.zsh;
  programs.zsh.enable = true;
  programs.fish.enable = true;

  environment = {
    variables = {
      L_PATH = variables.lshared;
      SHARED_MEDIA_PATH = variables.media;
      JAVA_HOME = "${pkgs.temurin-bin-21}";
    };
    systemPackages = with pkgs; [
      # Programming.
      gcc python3 pipx temurin-bin-21 temurin-bin-25
      # Main tools.
      neovim
    ];
  };

  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];

  # macOS-only apps. Cross-platform apps come from the registry instead.
  homebrew = {
    casks = [
      # Utilities
      "mounty" "the-unarchiver" "iina" "stats"
      # Gaming (Steam: the "steam" app, profile gaming)
      "logitech-g-hub" # maconlyos had "logi-g-hub", which is not a cask (needs Rosetta 2)
      # "whisky" - archived upstream on 2025-05-11. Community fork:
      # "frankea/whisky/whisky" (needs the frankea/whisky tap).
    ];
    # App Store apps: find ids with `mas search <name>`.
    masApps = {
      "Yoink" = 457622435;
      "Xcode" = 497799835;
      "Word" = 462054704;
      "Excel" = 462058435;
      "PowerPoint" = 462062816;
    };
  };
}
