# export-fallback - writes fallback/<host>/ for the installer's no-nix mode.
#
#   nix run .#export-fallback                 (from the repo root; commit the result)
#   nix run .#export-fallback -- . --offline  (extra args go to `nix eval`)
#
# For every non-NixOS host it evaluates the host with preset = "native" and
# writes plain text files, so machine WITHOUT nix can still get MolniOS:
#   native-<pacman|aur|apt|apk|brew|cask>.txt   one package per line
#   services-<systemd|openrc>.txt               one unit/service per line
#   links.tsv                                   "<target in $HOME>\t<source in molnios-shared>"
#   templates.tsv                               "<target>\t<template>", rendered with @HOME@ ...
#   (paths say @HOME@ / @SHARED@ instead of the exporting user's own)
#   skipped.txt                                 apps that need nix on this OS
#   options.env                                 backups=<n>, forceLinks=<true|false>
{ writeShellApplication, jq, coreutils }:
writeShellApplication {
  name = "export-fallback";
  runtimeInputs = [ jq coreutils ];
  text = ''
    flake=''${1:-.}
    shift || true
    out="$flake/fallback"

    # One `nix eval` for everything: lib.fallback is { <host> = { native; services; links; skipped; }; }
    data=$(nix eval --json "$flake#lib.fallback" "$@")

    rm -rf "$out"
    for host in $(jq -r 'keys[]' <<<"$data"); do
      dir="$out/$host"
      mkdir -p "$dir"
      h=$(jq -c --arg h "$host" '.[$h]' <<<"$data")

      for key in $(jq -r '.native | keys[]' <<<"$h"); do
        if [ "$key" = mas ]; then
          jq -r '.native.mas | to_entries[] | "\(.value)\t\(.key)"' <<<"$h" > "$dir/native-mas.tsv"
        else
          jq -r --arg k "$key" '.native[$k][]' <<<"$h" > "$dir/native-$key.txt"
        fi
      done
      for init in $(jq -r '.services | keys[]' <<<"$h"); do
        jq -r --arg i "$init" '.services[$i][]' <<<"$h" > "$dir/services-$init.txt"
      done
      jq -r '.links | to_entries[] | "\(.key)\t\(.value)"' <<<"$h" > "$dir/links.tsv"
      jq -r '.templates | to_entries[] | "\(.key)\t\(.value)"' <<<"$h" > "$dir/templates.tsv"
      jq -r '.skipped[]' <<<"$h" > "$dir/skipped.txt"
      jq -r '.options | to_entries[] | "\(.key)=\(.value)"' <<<"$h" > "$dir/options.env"
      echo "fallback/$host: $(cd "$dir" && printf '%s ' *)"
    done
  '';
}
