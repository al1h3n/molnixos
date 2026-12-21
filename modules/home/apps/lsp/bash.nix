# Shell scripts: bash-language-server (runs shellcheck on the fly), shfmt.
# LazyVim core formats sh with shfmt; no lang extra for bash, so the server
# is turned on here.
{ pkgs, ... }:
{
  molni.lsp.packages = with pkgs; [ bash-language-server shellcheck shfmt ];
  molni.lsp.extensions = [ pkgs.vscode-extensions.mads-hartmann.bash-ide-vscode ];
  programs.lazyvim.plugins.bash-lsp = ''
    return {
      "neovim/nvim-lspconfig",
      opts = { servers = { bashls = {} } },
    }
  '';
}
