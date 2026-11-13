# WezTerm config: a live link into molnios-shared (package: registry.nix).
{ ... }: {
  molni.links.".config/wezterm/wezterm.lua" = "config/wezterm/wezterm.lua";
}