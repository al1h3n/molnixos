#!/usr/bin/env bash
# Print rev + per-theme hashes of the newest adi1090x/plymouth-themes for
# boot-theme.nix. Downloads nothing when boot-theme.nix already has the newest
# rev (--force: fetch anyway). nurl fetches each theme folder sparse, all at once.
set -euo pipefail
cd "$(dirname "$0")"
command -v nurl >/dev/null || exec nix shell --inputs-from ../../.. nixpkgs#nurl -c "$0" "$@"

URL=https://github.com/adi1090x/plymouth-themes
THEMES=(pack_1/abstract_ring pack_2/green_blocks pack_2/dna)
REV=$(git ls-remote "$URL" HEAD | cut -f1)
if grep -q "$REV" boot-theme.nix && [[ ${1:-} != --force ]]; then
  echo "boot-theme.nix is up to date ($REV)."
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for theme in "${THEMES[@]}"; do
  nurl "$URL" "$REV" -H -a forceFetchGit true -a sparseCheckout "[ \"$theme\" ]" >"$tmp/${theme##*/}" &
done
wait

echo "rev = \"$REV\";"
for theme in "${THEMES[@]}"; do
  printf '%s = {\n  path = "%s";\n  hash = "%s";\n};\n' "${theme##*/}" "$theme" "$(cat "$tmp/${theme##*/}" 2>/dev/null || echo FETCH FAILED)"
done
