# Prefs and policies shared with firefox.nix live in browser-settings.nix.
{ pkgs, lib, molni, variables, ... }:
let
  b = import ./browser-settings.nix;
in {
  # Default handler only when this is THE default browser (distro.nix `browser`);
  # installing both is fine, the other one just stays a normal app.
  xdg.mimeApps = lib.mkIf (molni.isLinux && variables.browser == "librewolf") {
    enable = true;
    defaultApplications = lib.genAttrs b.mimeTypes (_: "librewolf.desktop");
  };

  home.packages = [
    pkgs.pywalfox-native
  ];

  programs.librewolf = {
    enable = true;
    package = if molni.useNix "librewolf" then pkgs.librewolf else null;

    nativeMessagingHosts = [
      pkgs.pywalfox-native
    ];

    inherit (b) policies;

    profiles = {
      # PROFILE 1: PRIVACY
      privacy = {
        id = 0;
        name = "Privacy";
        settings = b.common // b.privacy;

        extensions.packages =
          with pkgs.nur.repos.rycee.firefox-addons; [
            ublock-origin
            canvasblocker
            privacy-badger
            smart-referer
            onetab
            darkreader
          ];
      };

      # PROFILE 2: PROJECTS
      projects = {
        id = 1;
        name = "Projects";
        # LibreWolf asks before every WebGL page; off for this profile.
        settings = b.common // b.projects // { "librewolf.webgl.prompt" = false; };

        extensions.packages =
          with pkgs.nur.repos.rycee.firefox-addons; [
            ublock-origin
            smart-referer
            darkreader
          ];
      };
    };
  };
}
