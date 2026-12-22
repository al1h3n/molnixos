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
        # system/nix/home_manager: would run `nh os switch -u` (local flake
        # update) or upgrade distro packages a second time. The rest come
        # from nixpkgs, so nix updates them: topgrade itself (self_update,
        # was no_self_update before topgrade 18), Claude Code, Antigravity,
        # VSCodium extensions (a Marketplace update shadows the linked ones),
        # Hyprland plugins (hyprpm).
        disable = [
          "system" "nix" "home_manager"
          "self_update" "claude_code" "antigravity" "vscodium" "hyprpm"
        ];
      };
      commands."MolniOS (repos + CI flake.lock, distro packages, switch)" = "molnios --update --yes";
    };
  };
}
