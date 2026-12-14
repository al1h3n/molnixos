# OBS. NVENC (H.264/HEVC/AV1) = OBS's own encoder; cudaSupport only adds
# driver runpath it needs (NixOS wiki). CPU AV1 (SVT-AV1, AOM) and HEVC (x265)
# come from default ffmpeg, so no ffmpeg-full (rav1e, Intel VPL, fdk: unused).
{ pkgs, molni, ... }: {
  programs.obs-studio = {
    enable = molni.useNix "obs";
    package = pkgs.obs-studio.override {
      cudaSupport = molni.isLinux; # For NVIDIA GPUs.
    };
    plugins = with pkgs.obs-studio-plugins; [
      # obs-vaapi # For Intel GPUs.
      # obs-pipewire-audio-capture # Optional: per-application audio, not screen/window capture.
    ];
  };
}
