# topgrade (Rust, github:topgrade-rs/topgrade) - one command to update
# everything on machine. MolniOS owns system, nix and Home Manager
# steps (so they use this flake), topgrade does rest: flatpak, cargo,
# pipx, firmware, ...
#   topgrade           everything
#   molnios --update   only the MolniOS part
{ ... }: {
  programs.topgrade = {
    enable = true;
    settings = {
      misc = {
        # These would run nixos-rebuild/home-manager without our flake, or
        # upgrade distro packages second time.
        disable = [ "system" "nix" "home_manager" ];
        no_self_update = true; # nix updates topgrade itself
      };
      commands."MolniOS (repos, flake inputs, distro packages, switch)" = "molnios --update --yes";
    };
  };
}
