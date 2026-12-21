# Python: ty (Astral, Rust: type checker + LSP, far faster than pyright),
# ruff (linter + formatter + import sorter, one binary).
{ pkgs, ... }:
{
  molni.lsp.packages = with pkgs; [ ty ruff ];
  molni.lsp.extensions = with pkgs.vscode-extensions; [ astral-sh.ty charliermarsh.ruff ];
  programs.lazyvim = {
    extras.lang.python.enable = true;
    # Read by the extra at load time: ty instead of pyright.
    config.options = ''vim.g.lazyvim_python_lsp = "ty"'';
  };
}
