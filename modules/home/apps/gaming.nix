# gaming - MangoHud config. Package comes from the gaming system module
# (NixOS) or the distro (registry `native`), so nothing is installed here.
# FPS counter, enable manually. Breaks WaylandCraft's Rust init, keep it off for that instance.
{ ... }: {
  molni.links.".config/MangoHud/MangoHud.conf" = "config/mangohud-benchmark.conf";
}
