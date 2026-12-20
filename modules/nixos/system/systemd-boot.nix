{ ... }: {
  imports = [ ./bootloader-cleanup.nix ]; # Removes GRUB leftovers.

  boot.loader.systemd-boot.enable = true;
}
