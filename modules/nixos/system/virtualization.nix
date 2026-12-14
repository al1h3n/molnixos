# libvirtd lazy: only sockets at boot; first client (virt-manager, virsh)
# socket-activates daemon. No VMs = nothing runs, boot/shutdown never wait.
{ pkgs, lib, ... }: {
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      verbatimConfig = ''
      cgroup_device_acl = [
        "/dev/null", "/dev/full", "/dev/zero",
        "/dev/random", "/dev/urandom",
        "/dev/ptmx", "/dev/kvm",

        "/dev/dri/card1",
        "/dev/dri/renderD128",

        "/dev/nvidia0",
        "/dev/nvidiactl",
        "/dev/nvidia-modeset",
        "/dev/nvidia-uvm",
        "/dev/nvidia-uvm-tools"
      ]
    '';
    };
  };

  systemd.services = {
    # Two units NixOS module pulls into multi-user.target. Dropping
    # them is what turns "always running" into "on demand"; libvirtd.socket
    # stays in sockets.target and does activation.
    libvirtd.wantedBy = lib.mkForce [ ];
    libvirt-guests.wantedBy = lib.mkForce [ ];
    libvirtd.serviceConfig = {
      TimeoutStopSec = lib.mkOverride 0 "10s";
      ExecStopPost = [ "-${pkgs.libvirt}/bin/virsh net-destroy default" ];
      LoadCredentialEncrypted = lib.mkForce [ ];
    };
    libvirtd-network-default = {
      description = "libvirt default network autostart - MolniOS";
      after = [ "libvirtd.service" ];
      wantedBy = [ "libvirtd.service" ];
      serviceConfig.Type = "oneshot";
      script = ''
        ${pkgs.libvirt}/bin/virsh net-autostart default || true
        ${pkgs.libvirt}/bin/virsh net-start default || true
      '';
    };
  };
}
