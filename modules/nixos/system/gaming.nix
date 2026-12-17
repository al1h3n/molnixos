{ pkgs, ... }: {
  environment.systemPackages = [ pkgs.mangohud ];
  programs = {
    gamemode.enable = true; # Needs to be manually run with gamemoderun
  };
}