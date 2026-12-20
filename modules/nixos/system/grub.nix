{ pkgs, ... }: {
  imports = [ ./bootloader-cleanup.nix ]; # Removes systemd-boot leftovers.

  environment.systemPackages = [ pkgs.grub2 ]; # grub-reboot INDEX (NixOS does not add it).

  boot.loader.grub = {
    enable = true;
    efiSupport = true;
    device = "nodev";
    # Adds Windows (and other OSes) to menu. old
    # `extraConfig = "GRUB_DISABLE_OS_PROBER=false"` did nothing: that is
    # /etc/default/grub syntax, and extraConfig lands in grub.cfg.
    useOSProber = true;
  };
}
