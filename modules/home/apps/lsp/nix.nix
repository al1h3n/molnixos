# Nix: nixd (LSP: completion of nixpkgs, NixOS and Home Manager options),
# nixfmt (official formatter), statix (anti-pattern linter, nvim).
#
# ~/.config/molnios/nixd.nix points nixd at THIS host's flake, so both
# editors complete options of this machine's real config. VSCodium reads it
# from config/vscode/user-settings.json ("nix.serverSettings").
{ pkgs, molni, ... }:
let
  h = molni.host;
  # Flake output holding this host's module system.
  sys = {
    nixos = ''flake.nixosConfigurations."${h.hostname}"'';
    darwin = ''flake.darwinConfigurations."${h.hostname}"'';
  }.${molni.os} or null;
  home =
    if sys != null then "${sys}.options.home-manager.users.type.getSubOptions [ ]"
    else ''flake.homeConfigurations."${h.user}@${h.hostname}".options'';
  expr = attr: "(import ~/.config/molnios/nixd.nix).${attr}";
in
{
  molni.lsp.packages = with pkgs; [ nixd nixfmt statix ];
  molni.lsp.extensions = [ pkgs.vscode-extensions.jnoortheen.nix-ide ];

  xdg.configFile."molnios/nixd.nix".text = ''
    # nixd sources for this host (molnixos: modules/home/apps/lsp/nix.nix).
    let flake = builtins.getFlake "${h.flakePath}"; in
    {
      pkgs = import flake.inputs.nixpkgs { };
      os = ${if sys != null then "${sys}.options" else "{ }"};
      home = ${home};
    }
  '';

  programs.lazyvim.extras.lang.nix = {
    enable = true;
    # Extra ships nil_ls: swap for nixd.
    config = ''
      return {
        "neovim/nvim-lspconfig",
        opts = {
          servers = {
            nil_ls = { enabled = false },
            nixd = {
              settings = {
                nixd = {
                  nixpkgs = { expr = "${expr "pkgs"}" },
                  formatting = { command = { "nixfmt" } },
                  options = {
                    nixos = { expr = "${expr "os"}" },
                    home_manager = { expr = "${expr "home"}" },
                  },
                },
              },
            },
          },
        },
      }
    '';
  };
}
