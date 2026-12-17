# zellij - terminal multiplexer.
# Package: registry.nix (`pkgs` on nix hosts, distro package on others).
# Config: live link into molnios-shared, made by Home Manager or, with no
# nix, by the installer from the same list.
{ ... }: {
  molni.links.".config/zellij/config.kdl" = "config/zellij/config.kdl";
}
