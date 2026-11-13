# OBS module - AMD supported by default.
{ pkgs, lib, molni, ... }: {
  programs.obs-studio = {
    enable = molni.useNix "obs";
    package = pkgs.obs-studio.override {
      cudaSupport = molni.isLinux; # For NVIDIA GPUs.
      ffmpeg = pkgs.ffmpeg-full;
    };
    plugins = with pkgs.obs-studio-plugins; [
      # obs-vaapi # For Intel GPUs.
      # obs-pipewire-audio-capture # Optional: per-application audio, not screen/window capture.
    ];
  };
}
