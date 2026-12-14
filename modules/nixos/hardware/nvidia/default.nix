{ ... }: {
  imports = [
    ./propietary.nix
    # ./nouveau.nix
  ];

  # XWayland GLX through NVIDIA, not Mesa (Hyprland wiki, NVIDIA page).
  environment.variables.__GLX_VENDOR_LIBRARY_NAME = "nvidia";

  # QEMU/virt-manager OpenGL (virgl) on the NVIDIA EGL driver.
  systemd.services.libvirtd.environment = {
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    EGL_PLATFORM = "device";
  };

  # Fix for systemctl sleep-ish functions.
  # mem_sleep_default=s2idle kept deliberately: this box has no working S3 with
  # the NVIDIA driver. Drop it if `cat /sys/power/mem_sleep` shows [deep] works,
  # since s2idle draws noticeably more power.
  boot.kernelParams = [ "mem_sleep_default=s2idle" ];
}
