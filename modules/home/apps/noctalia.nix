# Noctalia layers its own writable ~/.local/state/noctalia/settings.toml on top
# of this read-only config.toml, so store symlink here is fine: GUI changes
# still persist, they land in state file.
{ lib, pkgs, inputs, variables, config, molni, ... }:
let
  librepods = pkgs.callPackage ../../../pkgs/librepods-noctalia.nix {
    src = inputs.librepods-noctalia;
  };
in {
  # Patched fork supplies status file and control verbs used by
  # harveywuk/airpods. librepods-ctl is therefore available on PATH.
  home.packages = lib.optionals (molni.useNix "noctalia") [ pkgs.noctalia ] ++ [ librepods ];

  systemd.user.services.librepods = lib.mkIf molni.hasSystemd {
    Unit = {
      Description = "librepods AirPods daemon";
      # After graphical session (PipeWire/Bluetooth up). NOT PartOf/WantedBy
      # graphical-session.target: Hyprland<->Niri switch tears it down
      # (niri-shutdown.target Conflicts=, StopWhenUnneeded) -> librepods got
      # SIGTERM = "AirPods not recognized on Hyprland". default.target = whole login.
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${lib.getExe librepods} --headless";
      Restart = "on-failure";
      RestartSec = 5;
      UMask = "0077";
      Environment = [ "QT_LOGGING_RULES=openpods.debug=false" ];
    };
    Install.WantedBy = [ "default.target" ];
  };

  # Rendered, not linked: file holds absolute paths (avatar, wallpapers)
  # written as @HOME@ in dotfiles, so no user name lives in repo.
  molni.templates.".config/noctalia/config.toml" = "config/noctalia-v5.toml";

  # Compositor templates for compositors this host lacks only print warnings
  # ("hyprland.conf is missing"): drop them from the rendered config.
  home.activation.noctaliaCompositors = lib.hm.dag.entryAfter [ "molniTemplates" ] (
    lib.concatMapStrings (c: lib.optionalString (!molni.enabled c) ''
      run ${pkgs.gnused}/bin/sed -i -E '/^\s*builtin_ids/{s/"${c}",\s*//;s/,\s*"${c}"//}' "${config.xdg.configHome}/noctalia/config.toml"
    '') [ "hyprland" "niri" ]
  );
}
