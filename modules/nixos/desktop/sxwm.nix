# sxwm - X11 tiling window manager, as a session in the display manager.
# Config: ~/.config/sxwm/sxwmrc. Example to copy: share/sxwmrc in the package.
{ pkgs, ... }: {
  services.xserver.windowManager.session = [{
    name = "sxwm";
    start = ''
      ${pkgs.sxwm}/bin/sxwm &
      waitPID=$!
    '';
  }];
  environment.systemPackages = [ pkgs.sxwm ];
}
