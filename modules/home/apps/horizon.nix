# Horizon - Minecraft: Java Edition rewritten in Rust (github:horizon-rust/horizon).
# The launcher installs and updates the game itself, so only the launcher comes
# from the flake input. It is an FHS wrapper (Vulkan, Wayland, ALSA, gamemode)
# with its self-updater off: `nix flake update horizon` updates it instead.
# Built from source - no binary cache has it, the first build takes a while.
{ pkgs, inputs, ... }: {
  home.packages = [ inputs.horizon.packages.${pkgs.stdenv.hostPlatform.system}.horizon-launcher ];
}
