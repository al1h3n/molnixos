# sweeper.nix - al1h3n/sweeper cleaner, run at login by launchd.
#
# maconlyos downloaded sweeper.sh from a raw GitHub URL with no hash on every
# rebuild (impure, and a different repo than MolnixOS used). It now comes from
# the same pinned `sweeper` flake input as on NixOS: `nix flake update sweeper`.
{ pkgs, inputs, ... }:
let
  sweeper = pkgs.writeShellScriptBin "sweeper" (builtins.readFile "${inputs.sweeper}/sweeper.sh");
in {
  environment.systemPackages = [ sweeper ];

  launchd.user.agents.sweeper.serviceConfig = {
    Label = "com.molnios.sweeper";
    ProgramArguments = [ "${sweeper}/bin/sweeper" ];
    RunAtLoad = true; # Once per login.
    KeepAlive = false;
  };
}
