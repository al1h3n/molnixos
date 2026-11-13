# FPS counter, enable manually. Breaks WaylandCraft's Rust init, keep it off for that instance.
{ pkgs, ... }: {
  home.packages = [ pkgs.mangohud ];
  molni.links.".config/MangoHud/MangoHud.conf" = "config/mangohud-benchmark.conf";
}
