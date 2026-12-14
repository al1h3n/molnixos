# For ones older than Broadwell (2015). For newer use arc.nix (even if you have integrated Intel GPU)
# hardware.graphics.enable comes from hardware/default.nix.
{ pkgs, ... }: {
  hardware.graphics.extraPackages = with pkgs; [
    intel-vaapi-driver # VA-API (i965), formerly vaapiIntel
    libvdpau-va-gl # VDPAU for old apps, on top of VA-API
  ];

  # Set environment variable for VA-API
  environment.sessionVariables = { LIBVA_DRIVER_NAME = "i965"; };
}
