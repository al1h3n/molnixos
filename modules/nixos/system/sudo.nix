# Passwordless sudo for a few commands (wheel group).
# Security: NOPASSWD on nvim, systemctl and ln is effectively a passwordless
# root shell (`sudo nvim` -> `:!sh`). See docs/PLAN.md X7 before keeping them.
# Removed: a second nixos-rebuild entry, nix-channel (flakes, no channels) and
# home-manager (it is a NixOS module here, there is no home-manager binary).
{ pkgs, ... }: {
  security.sudo = {
    enable = true;
    extraRules = [
      {
        groups = [ "wheel" ];
        commands = map (command: { inherit command; options = [ "NOPASSWD" ]; }) [
          "${pkgs.systemd}/bin/reboot"
          "${pkgs.systemd}/bin/poweroff"
          "/run/current-system/sw/bin/nixos-rebuild"
          "${pkgs.neovim}/bin/nvim"
          "${pkgs.systemd}/bin/systemctl"
          "/run/current-system/sw/bin/ln"
        ];
      }
    ];
  };
}
