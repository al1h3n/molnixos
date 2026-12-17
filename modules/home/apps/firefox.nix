# Prefs and policies shared with librewolf.nix live in browser-settings.nix.
{ pkgs, lib, molni, variables, ... }:
let
  b = import ./browser-settings.nix;
  # Firefox only (LibreWolf keeps WebAssembly itself on in both profiles).
  extra = {
    "toolkit.telemetry.previousBuildID" = "";
  };
in {
  # MIME associations
  # Default handler only when this is THE default browser (distro.nix `browser`);
  # installing both is fine, the other one just stays a normal app.
  xdg.mimeApps = lib.mkIf (molni.isLinux && variables.browser == "firefox") {
    enable = true;
    defaultApplications = lib.genAttrs b.mimeTypes (_: "firefox.desktop");
  };

  # Pywalfox
  home.packages = [
    pkgs.pywalfox-native
  ];

  programs.firefox = {
    enable = true;
    package = if molni.useNix "firefox" then pkgs.firefox else null;

    nativeMessagingHosts = [
      pkgs.pywalfox-native
    ];

    inherit (b) policies;

    profiles = {
      # PROFILE 1: PRIVACY
      privacy = {
        id = 0;
        name = "Privacy";

        settings = b.common // extra // b.privacy // { "javascript.options.wasm" = false; };

        extensions.packages =
          with pkgs.nur.repos.rycee.firefox-addons; [
            # Privacy
            ublock-origin
            canvasblocker
            privacy-badger
            smart-referer

            # Performance
            onetab

            # Style
            nighttab
            darkreader
          ];
      };

      # PROFILE 2: PROJECTS
      projects = {
        id = 1;
        name = "Projects";

        settings = b.common // extra // b.projects // { "javascript.options.wasm" = true; };

        extensions.packages =
          with pkgs.nur.repos.rycee.firefox-addons; [
            ublock-origin
            canvasblocker
            privacy-badger
            smart-referer
            darkreader
          ];
      };
    };
  };
}
