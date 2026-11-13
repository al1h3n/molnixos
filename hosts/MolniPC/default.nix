# MolniPC - the main NixOS desktop.
#
# A host file is plain data about the machine: lib/default.nix stacks it with
# profiles/ and users/ and builds nixosConfigurations.MolniPC. `nixos-rebuild switch --flake .` picks
# this host automatically when the machine's hostname is MolniPC.
{
  os = "nixos"; # nixos | darwin | arch | debian | alpine
  system = "x86_64-linux";
  stateVersion = "26.05"; # Version you first installed. Do not bump it.
  timeZone = "Asia/Almaty";
  ramSize = 36; # GB, sets the swapfile size for hibernation.

  # v1 paths, kept so an existing install keeps working unchanged.
  # New machines use ~/.local/share/molnios/{shared,molnixos} (the defaults).
  sharedPath = "/etc/nixos/shared";
  flakePath = "/etc/nixos/molnixos";

  # System modules (NixOS options): hardware, desktop, services.
  modules = [ ./configuration.nix ];

  # What this MACHINE is for. Personal bundles (gaming, media, dev...) come
  # from the user files in users/; this host gets every user in users/.
  profiles = [ "hyprland" "niri" ];
}
