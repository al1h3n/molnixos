# lazyvim - nvim configuration.
# You can't join xdg.configFile."nvim" = {}; in user modules.
#
# Language extras (nix, python, rust, go, clangd, bash) + their servers come
# from the `lsp` app (dev profile, modules/home/apps/lsp.nix).
{ lib, config, variables, ... }:
let
  sym = rel: lib.mkForce (config.lib.file.mkOutOfStoreSymlink "${variables.shared}/lazyvim/${rel}");
in {
  programs.lazyvim = {
    # Available options "github.com/pfassina/lazyvim-nix/blob/main/nix/options.nix"
    enable = true;
    # jsonls only; installRuntimeDependencies would also pull toolchains
    # (lang.nix dragged cargo + rustc into nvim PATH).
    extras.lang.json = {
      enable = true;
      installDependencies = true;
    };
  };
  xdg.configFile."nvim/lua/plugins/theme.lua".source = sym "theme.lua";
  xdg.configFile."nvim/lua/plugins/dashboard.lua".source = sym "dashboard.lua";
  xdg.configFile."nvim/lua/config/autocmds.lua".source = sym "autocmds.lua";
}
