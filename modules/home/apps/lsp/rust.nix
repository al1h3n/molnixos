# Rust: rust-analyzer (rustaceanvim in nvim). cargo, clippy, rustfmt it calls
# come from the project shell (shells/rust.nix), same toolchain as the build.
{ pkgs, ... }:
{
  molni.lsp.packages = [ pkgs.rust-analyzer ];
  molni.lsp.extensions = [ pkgs.vscode-extensions.rust-lang.rust-analyzer ];
  programs.lazyvim.extras.lang.rust.enable = true;
}
