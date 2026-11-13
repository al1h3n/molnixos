# Package: nixpkgs on NixOS; on other distros the registry installs
# virt-manager + libvirt natively (the daemon is a system service).
{ pkgs, lib, molni, ... }: {
  home.packages = lib.optionals (molni.useNix "virt-manager") [ pkgs.virt-manager ];
  dconf.settings = {
    "org/virt-manager/virt-manager/connections" = {
      autoconnect = ["qemu:///system"];
      uris = ["qemu:///system"];
    };
  };
}