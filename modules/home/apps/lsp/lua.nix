# Lua: lua-language-server + stylua. LazyVim core already sets both up.
{ pkgs, ... }:
{
  molni.lsp.packages = with pkgs; [ lua-language-server stylua ];
  molni.lsp.extensions = [ pkgs.vscode-extensions.sumneko.lua ];
}
