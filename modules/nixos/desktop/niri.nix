{ pkgs, inputs, variables, ... }: {
  programs.niri = {
    enable = true;
    # niri-glass is niri 26.04 with liquid-glass render path patched in.
    # Not cached anywhere, so niri crate compiles locally on every bump.
    # package = inputs.niri-glass.packages.${pkgs.stdenv.hostPlatform.system}.niri-glass;
  };
  environment.systemPackages = [ pkgs.xwayland-satellite ];
  # config.kdl includes niri.kdl, then Noctalia's colours.
  environment.sessionVariables.NIRI_CONFIG = "/home/${variables.username}/.config/niri/config.kdl";
}
