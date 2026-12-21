# LSP servers, formatters, linters: editors only, no terminal commands.
#
# lsp/<lang>.nix adds:
#   molni.lsp.packages   - binaries. nvim: wrapper PATH (programs.lazyvim.extraPackages).
#                          VSCodium: codium wrapper PATH (apps/vscodium.nix).
#   molni.lsp.extensions - VSCodium extensions (Home Manager links them).
#   programs.lazyvim.*   - LazyExtras lang.<x>, no toolchain (installDependencies off).
# Both wrappers use --suffix PATH: project shell (~/.config/shells) versions win.
# Compilers, runtimes, debuggers: ~/.config/shells/*.nix (apps/shells.nix).
{ config, lib, ... }:
{
  imports = [
    ./lsp/bash.nix
    ./lsp/cpp.nix
    ./lsp/go.nix
    ./lsp/lua.nix
    ./lsp/nix.nix
    ./lsp/python.nix
    ./lsp/rust.nix
  ];

  options.molni.lsp = {
    packages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "LSP servers, formatters and linters, on editor PATH only.";
    };
    extensions = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "VSCodium extensions for the languages above.";
    };
  };

  config.programs.lazyvim.extraPackages = config.molni.lsp.packages;
}
