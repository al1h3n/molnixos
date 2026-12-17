# nixOS-MolniPC - main NixOS desktop.
#
# Host file is plain data about machine: lib/default.nix stacks it with
# profiles/ and users/ and builds nixosConfigurations.nixOS-MolniPC. `nixos-rebuild switch --flake .` picks
# this host automatically when machine's hostname is nixOS-MolniPC.
{
  os = "nixos"; # nixos | darwin | arch | debian | alpine
  system = "x86_64-linux";
  stateVersion = "26.11"; # Version you first installed. Do not bump it.
  timeZone = "Asia/Almaty";
  kernel = "cachyos-bore-lto-x86_64-v3"; # modules/nixos/system/kernel.nix: zen | latest | default | cachyos-...
  ramSize = 32; # GB, sets the swapfile size for hibernation.

  # v1 paths, kept so existing install keeps working unchanged.
  # New machines use ~/.local/share/molnios/{shared,molnixos} (the defaults).
  sharedPath = "/etc/nixos/shared";
  flakePath = "/etc/nixos/molnixos";

  # System modules (NixOS options): hardware, desktop, services.
  modules = [ ./configuration.nix ];

  # What this MACHINE is for. Personal bundles (gaming, media, dev...) come
  # from the user files in users/; this host gets every user in users/.
  profiles = [ "hyprland" "niri" ];
}
