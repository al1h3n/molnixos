# Example of combining INTEL iGPU and NVIDIA GPU (laptops): the iGPU draws the
# desktop, `nvidia-offload <app>` runs one app on the NVIDIA GPU.
# Import next to ./nvidia (and ./arc.nix for the Intel side).
{ ... }: {
  hardware.nvidia.prime = {
    intelBusId = "PCI:0:2:0"; # Run `lspci | grep VGA` to confirm
    nvidiaBusId = "PCI:1:0:0";
    offload = {
      enable = true;
      enableOffloadCmd = true; # Adds the `nvidia-offload` wrapper.
    };
  };
}
