{ ... }: {
  boot.loader.grub = {
    enable = true;
    efiSupport = true;
    device = "nodev";
    # Adds Windows (and other OSes) to the menu. The old
    # `extraConfig = "GRUB_DISABLE_OS_PROBER=false"` did nothing: that is
    # /etc/default/grub syntax, and extraConfig lands in grub.cfg.
    useOSProber = true;
  };
}
