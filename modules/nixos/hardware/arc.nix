# Intel Arc and Intel iGPUs from Broadwell (2015) on. Older ones: integrated-intel-old.nix.
{ pkgs, ... }: {
  hardware.graphics.extraPackages = with pkgs; [
    intel-media-driver  # VA-API (iHD) for modern Intel GPUs
    vpl-gpu-rt          # oneVPL (QSV) encode/decode
    intel-compute-runtime # OpenCL / Level Zero
  ];

  # Optional: For older Arc cards or early firmware, you may need to force probe
  # boot.kernelParams = [ "i915.force_probe=<your-gpu-id>" ];
}
