# anifetch - animated logo in fastfetch (github:Notenlish/anifetch).
# Its pinned Python dependencies are stricter than nixpkgs', so relax them.
{ pkgs, inputs, ... }: {
  home.packages = [
    (inputs.anifetch.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
      nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.python3Packages.pythonRelaxDepsHook ];
      pythonRelaxDeps = [ "wcwidth" "rich" "pynput" ];
    }))
  ];
}
