# C/C++: clang-tools = clangd (LSP, runs clang-tidy) + clang-format.
# Reads compile_commands.json (shells/cpp.nix exports it from CMake).
{ pkgs, ... }:
{
  molni.lsp.packages = [ pkgs.clang-tools ];
  molni.lsp.extensions = [ pkgs.vscode-extensions.llvm-vs-code-extensions.vscode-clangd ];
  programs.lazyvim.extras.lang.clangd.enable = true;
}
