# Walker - GTK4 launcher, alternative to rofi. walker + elephant from
# nixpkgs and Home Manager's own modules, so no flake input is needed (
# walker flake's `programs.walker.runAsService` = `services.walker.systemd.enable`).
#
# elephant is required: since Walker 1.0 every provider (apps, files, calc,
# clipboard, custom menus) comes from elephant daemon.
# Walker's own service is optional: it keeps GTK loaded so window opens
# instantly instead of after cold start. Off while walker is only rofi
# alternative; turn it on if walker becomes the main launcher.
#   walker                     launcher
#   walker --dmenu --index     dmenu mode for scripts (the MolniOS menu: -w)
{ ... }: {
  services.elephant.enable = true;
  services.walker = {
    enable = true;
    systemd.enable = false; # true = instant open, one resident GTK process
  };
}
