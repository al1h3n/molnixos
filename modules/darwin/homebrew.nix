# homebrew.nix - Homebrew itself (nix-homebrew) and what it installs (nix-darwin).
#
#   nix-homebrew  installs brew, so the installer no longer curls install.sh.
#   homebrew.*    is the declarative list. Apps whose registry source is
#                 "native" are added by lib/default.nix automatically; the
#                 host's darwin.nix adds macOS-only casks and App Store apps.
{ molni, ... }: {
  nix-homebrew = {
    enable = true;
    user = molni.host.user;
    autoMigrate = true; # Adopt a brew that was installed with the official script.
  };

  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = true; # brew update: latest formula/cask definitions
      upgrade = true; # brew upgrade: latest versions on every switch
      cleanup = "zap"; # Remove anything not listed here. Use "none" while testing.
    };
  };
}
