# wiki.nixos.org/wiki/AMD_GPU
# Mesa (radeonsi for OpenGL, RADV for Vulkan) is the driver: AMDGPU-PRO and
# AMDVLK were removed from nixpkgs, and hardware.graphics already ships Mesa.
{ ... }: {
  services.xserver.videoDrivers = [ "amdgpu" ];

  hardware.amdgpu = {
    initrd.enable = true; # Load amdgpu in stage 1: native resolution from the start.
    opencl.enable = true; # ROCm OpenCL (Blender, DaVinci, hashcat...).
    overdrive.enable = true; # Lets CoreCtrl change clocks and voltages.
  };

  # Tuning your GPU (AMD exclusive).
  programs.corectrl.enable = true;
}
