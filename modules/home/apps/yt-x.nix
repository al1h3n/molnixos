# yt-x - YouTube in terminal (flake input).
# Subscriptions/history came back empty: yt-x hands CONFIG_BROWSER to yt-dlp
# --cookies-from-browser, and yt-dlp does not know librewolf. LibreWolf profile =
# Firefox format -> "firefox:<profile path>" works. YT_X_BROWSER overrides
# config (CONFIG_BROWSER="${YT_X_BROWSER:-$CONFIG_BROWSER}"), survives yt-x rewrites.
# Test: yt-dlp --cookies-from-browser firefox:~/.librewolf/personal \
#   --flat-playlist --playlist-items 1 --print '%(title)s' https://www.youtube.com/feed/subscriptions
{ config, pkgs, inputs, ... }:
let
  # The profile logged into YouTube. profiles.ini calls it "Personal"
  # (Default=1); "work" has no cookies.sqlite at all.
  librewolfProfile = "${config.home.homeDirectory}/.librewolf/personal";
in {
  home = {
    sessionVariables.YT_X_BROWSER = "firefox:${librewolfProfile}";
    packages = with pkgs; [ inputs.yt-x.packages.${pkgs.stdenv.hostPlatform.system}.default ];
  };
}
