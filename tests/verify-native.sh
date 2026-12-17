#!/usr/bin/env bash
# verify-native.sh - check every native package name in registry.nix against
# the real repositories (needs internet; run it on your machine or in CI).
#
#   tests/verify-native.sh            all package managers
#   tests/verify-native.sh apt apk    only these
#
#   pacman - archlinux.org JSON API      aur  - aur.archlinux.org RPC v5
#   apt    - Debian madison (trixie)     apk  - pkgs.alpinelinux.org (edge)
#   brew / cask - formulae.brew.sh API
# Exit code 1 if any name is missing.
set -euo pipefail
cd "$(dirname "$0")/.."

DEBIAN_SUITE=${DEBIAN_SUITE:-trixie}
ALPINE_BRANCH=${ALPINE_BRANCH:-edge}
only=("$@")

# { "<app>": { "pacman": [ ... ], ... } } straight from the registry.
data=$(nix eval --json --file modules/home/registry.nix --apply \
  'r: builtins.mapAttrs (_: e: removeAttrs (e.native or { }) [ "mas" ]) r')

exists_in() { # <manager> <package>
  local q
  q=$(printf %s "$2" | jq -sRr @uri)
  case "$1" in
    pacman) curl -fsS "https://archlinux.org/packages/search/json/?name=$q" | jq -e '.results | length > 0' >/dev/null ;;
    aur) curl -fsS "https://aur.archlinux.org/rpc/v5/info?arg%5B%5D=$q" | jq -e '.resultcount > 0' >/dev/null ;;
    apt) [ -n "$(curl -fsS "https://api.ftp-master.debian.org/madison?package=$q&s=$DEBIAN_SUITE&text=on")" ] ;;
    # Read whole page first: `curl | grep -q` under pipefail fails at random
    # (grep exits on first match, curl gets SIGPIPE).
    apk) grep -q "/package/$ALPINE_BRANCH/[a-z]*/[a-z0-9_]*/$2\"" <<<"$(curl -fsS "https://pkgs.alpinelinux.org/packages?name=$q&branch=$ALPINE_BRANCH")" ;;
    brew) curl -fsS -o /dev/null "https://formulae.brew.sh/api/formula/$q.json" ;;
    cask) curl -fsS -o /dev/null "https://formulae.brew.sh/api/cask/$q.json" ;;
    *) return 2 ;;
  esac
}

missing=0 checked=0
while IFS=$'\t' read -r app pm pkg; do
  if [ ${#only[@]} -gt 0 ] && [[ " ${only[*]} " != *" $pm "* ]]; then continue; fi
  checked=$((checked + 1))
  if exists_in "$pm" "$pkg"; then
    printf 'ok       %-7s %-28s (%s)\n' "$pm" "$pkg" "$app"
  else
    printf 'MISSING  %-7s %-28s (%s)\n' "$pm" "$pkg" "$app"
    missing=$((missing + 1))
  fi
  sleep 0.3 # be polite to the APIs
done < <(jq -r 'to_entries[] | .key as $app | .value | to_entries[] | .key as $pm | .value[] | "\($app)\t\($pm)\t\(.)"' <<<"$data")

echo
echo "$checked checked, $missing missing"
[ "$missing" = 0 ]
