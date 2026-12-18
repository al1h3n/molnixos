{ inputs, pkgs, ... }: {
  home.packages = with pkgs;[
      # Hyprland ecosystem.
      hyprlock

      # Hardware.
      brightnessctl blueman

      # Backend.
      xdg-user-dirs playerctl

      # Wayland backend.
      wtype wlogout

      # UI.
      yad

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

      # wl-freeze # Freeze games.
  ];
}
