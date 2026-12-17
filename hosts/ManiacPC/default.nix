# ManiacPC - MacBook (was separate maconlyos repo).
{
  os = "darwin";
  system = "aarch64-darwin"; # Nixpkgs 26.05 was the last release for x86_64-darwin.
  stateVersion = "26.11";
  timeZone = "Asia/Almaty";

  modules = [ ../../modules/darwin ./darwin.nix ];

  # Personal apps come from users/ (Linux-only ones are skipped here quietly).
  apps = [ "mac-apps" ];
}