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
#
# Config: molnios-shared/config/walker/config.toml, linked live (writable):
# Noctalia v5's walker template keeps `theme = "noctalia"` in it and writes
# the theme itself to ~/.config/walker/themes/noctalia/.
# Distro packages (AUR walker-bin, elephant-all-bin) bring their own
# elephant service: `elephant service enable`.
{ molni, ... }:
let
  fromNix = molni.useNix "walker";
in {
  services.elephant.enable = fromNix;
  services.walker = {
    enable = fromNix;
    systemd.enable = false; # true = instant open, one resident GTK process
  };
  molni.links.".config/walker/config.toml" = "config/walker/config.toml";
}
