# defaults.nix - macOS settings (was maconlyos/system/macos.nix).
# Options: https://nix-darwin.github.io/nix-darwin/manual
#
# Fixed from maconlyos:
#   - typographic quotes (“Dark”) were a Nix syntax error;
#   - `{ config, pkgs }` without `...` made the module fail to load;
#   - AutomaticallyInstallMacOSUpdates is under SoftwareUpdate, not NSGlobalDomain;
#   - iCal's option is "first day of week";
#   - the custom /Applications activation script is gone: nix-darwin links
#     apps into "/Applications/Nix Apps" itself now.
{ ... }: {
  system.defaults = {
    dock = {
      autohide = true;
      orientation = "bottom"; # left.
      show-recents = false;
      minimize-to-application = true;
      persistent-apps = [
        "/Applications/Firefox.app"
        "/Applications/Nix Apps/VSCodium.app"
        "/Applications/Nix Apps/Obsidian.app"
        "/Applications/Nix Apps/Vesktop.app"
        "/Applications/Nix Apps/Spotify.app"
        "/Applications/Nix Apps/kitty.app"
        "/Applications/OBS.app"
      ];
    };

    finder = {
      AppleShowAllExtensions = true;
      AppleShowAllFiles = true;
      FXEnableExtensionChangeWarning = false;
      ShowExternalHardDrivesOnDesktop = true;
      ShowPathbar = true;
      FXDefaultSearchScope = "SCcf"; # Search the current folder.
    };

    iCal."first day of week" = "Monday";
    screencapture.type = "jpg";
    loginwindow.GuestEnabled = false;
    SoftwareUpdate.AutomaticallyInstallMacOSUpdates = false;

    NSGlobalDomain = {
      AppleICUForce24HourTime = true;
      AppleIconAppearanceTheme = "RegularDark";
      AppleInterfaceStyle = "Dark";
      AppleMeasurementUnits = "Centimeters";
      AppleMetricUnits = 1;
      AppleShowAllExtensions = true;
      AppleShowScrollBars = "Always";
      AppleTemperatureUnit = "Celsius";
      NSAutomaticCapitalizationEnabled = false;
      NSAutomaticSpellingCorrectionEnabled = false;
      NSDocumentSaveNewDocumentsToCloud = false;

      InitialKeyRepeat = 15;
      KeyRepeat = 2;
      ApplePressAndHoldEnabled = false;
    };
  };

  system.keyboard = {
    enableKeyMapping = true;
    remapCapsLockToControl = true; # Same as kb_options = ctrl:nocaps on Linux.
  };
}
