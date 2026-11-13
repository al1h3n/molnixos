# example-alpine - template for an Alpine Linux machine.
#
# Alpine has no systemd (OpenRC) and uses musl, so:
#   - only Home Manager runs here (system-manager needs systemd);
#   - apps that rely on systemd user services are skipped automatically;
#   - the "hybrid" preset takes GUI apps from apk, which ships Mesa built for
#     this system - nix GUI apps would need extra GPU-driver setup.
{
  os = "alpine";
  system = "x86_64-linux";
  stateVersion = "26.05";
  preset = "hybrid";
  sources = { };

  # The machine's role. Personal apps come from users/<login>.nix.
  profiles = [ "hyprland" ];
}
