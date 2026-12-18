# Molni laptop preset.
{
  os = "nixos";
  system = "x86_64-linux";
  stateVersion = "26.11";

  timeZone = "Asia/Almaty";
  kernel = "cachyos-latest-x86_64-v2"; # modules/nixos/system/kernel.nix: zen | latest | default | cachyos-...
  ramSize = 24;
  preset = "nix";
  machineName = "MolniHP";
  osName = "MolnixOS";
  browser = "librewolf";
  modules = [ ./configuration.nix ];
  profiles = [ "base" ];
  users = [ "al1h3n-laptop" ];
}
