# anifetch - animated logo in fastfetch (github:Notenlish/anifetch).
# Builds as is against our nixpkgs (checked 2026-12-16). If an update ever fails on a Python dependency pin, relax it with overrideAttrs + pythonRelaxDepsHook.
{ pkgs, inputs, ... }: {
  home.packages = [ inputs.anifetch.packages.${pkgs.stdenv.hostPlatform.system}.default ];
}