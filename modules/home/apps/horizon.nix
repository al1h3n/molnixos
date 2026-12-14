# Horizon - Minecraft: Java Edition rewritten in Rust (github:horizon-rust/horizon).
# Launcher installs and updates game itself, so only launcher comes
# from flake input. It is FHS wrapper (Vulkan, Wayland, ALSA, gamemode)
# with its self-updater off: `nix flake update horizon` updates it instead.
# Built from source - no binary cache has it, first build takes while.
{ pkgs, inputs, ... }: {
  home.packages = [ inputs.horizon.packages.${pkgs.stdenv.hostPlatform.system}.horizon-launcher ];
}
