# Go: gopls (LSP), gofumpt + goimports (formatters), golangci-lint (linter).
# go itself: shells/go.nix.
{ pkgs, ... }:
{
  molni.lsp.packages = with pkgs; [ gopls gofumpt gotools golangci-lint ];
  molni.lsp.extensions = [ pkgs.vscode-extensions.golang.go ];
  programs.lazyvim.extras.lang.go.enable = true;
}
