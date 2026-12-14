# lazyvim - nvim configuration.
# You can't join xdg.configFile."nvim" = {}; in user modules.
{ lib, config, variables, ... }:
let
  sym = rel: lib.mkForce (config.lib.file.mkOutOfStoreSymlink "${variables.shared}/lazyvim/${rel}");
  mkLangSet = lang: lib.setAttrByPath [ "lang" lang ] {
    enable = true;
    installDependencies = true;
    installRuntimeDependencies = true;
  };

  # Any LazyExtras lang works. VSCodium = IDE, nvim = configs: each extra pulls
  # whole toolchain into nvim PATH (lang.go: go, delve, golangci-lint...), so
  # only cheap ones on. Uncomment to get LSP back.
  # lang.nix installs nothing (uses nixd/nixpkgs-fmt from apps/lsp/nix.nix).
  langList = [
    "nix"
    "json"
    # "python"
    # "rust"
    # "go"
    # "clangd"
    # "cmake"
  ];
  allLangs = lib.foldl' lib.recursiveUpdate {} (map mkLangSet langList);
in {
  programs.lazyvim = {
    # Available options "github.com/pfassina/lazyvim-nix/blob/main/nix/options.nix"
    enable = true;
    extras = allLangs;
  };
  xdg.configFile."nvim/lua/plugins/theme.lua".source = sym "theme.lua";
  xdg.configFile."nvim/lua/plugins/dashboard.lua".source = sym "dashboard.lua";
  xdg.configFile."nvim/lua/config/autocmds.lua".source = sym "autocmds.lua";
}