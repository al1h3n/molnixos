{ inputs, pkgs, molni, ... }: {
  # SwayNC and wlogout import Noctalia's GTK colours by absolute path, so their
  # colors/noctalia.css is rendered from noctalia.css.in into the dotfiles
  # checkout (git-ignored there), with @HOME@ = this user's home.
  molni.templates = {
    "${molni.shared}/config/swaync/colors/noctalia.css" = "config/swaync/colors/noctalia.css.in";
    "${molni.shared}/config/wlogout/colors/noctalia.css" = "config/wlogout/colors/noctalia.css.in";
  };

  home.packages = with pkgs;[
      # hyprlock, brightnessctl, blueman: registry apps "hyprlock" and
      # "hardware-tools" (native on other distros: PAM, udev, D-Bus).

      # Backend.
      xdg-user-dirs playerctl

      # Wayland backend.
      wtype wlogout

      # UI.
      yad
      (rofi.override {
      plugins = [ rofi-emoji rofi-calc ];})

      # OCR.
      (tesseract5.override { enableLanguages = [ "eng" "rus" "chi_sim" ]; })

      # Wallpapers.
      awww mpvpaper waypaper pywal16
      wallust matugen
      # Screenshots and recorders.
      grim slurp wf-recorder satty

      # Clipboards.
      wl-clipboard wl-clip-persist cliphist

      # Bar, action managers and notifications.
      # waybar # wayle
      # quickshell
      swaynotificationcenter
      inputs.ie-r.packages.${pkgs.stdenv.hostPlatform.system}.default # Eyedropper.

      wl-freeze # Freeze games.
  ];
}
