#!/usr/bin/env bash
# Print rev + per-theme hashes of the newest adi1090x/plymouth-themes for
# boot-theme.nix. Downloads nothing when boot-theme.nix already has the newest
# rev (pass --force to prefetch anyway). Each theme is a shallow sparse fetch
# of its own folder, and all themes are fetched at the same time.
set -euo pipefail
cd "$(dirname "$0")"

# Tools from the repo's own flake.lock: no extra nixpkgs download.
if ! command -v nix-prefetch-git >/dev/null || ! command -v git >/dev/null; then
  exec nix shell --option warn-dirty false --inputs-from ../../.. \
    nixpkgs#nix-prefetch-git nixpkgs#git -c "$0" "$@"
fi

URL=https://github.com/adi1090x/plymouth-themes.git
THEMES=(pack_1/abstract_ring pack_2/green_blocks pack_2/dna)

REV=$(git ls-remote "$URL" HEAD | cut -f1)
CUR=$(sed -n 's/.*rev = "\([0-9a-f]\{40\}\)".*/\1/p' boot-theme.nix)

if [[ $REV == "$CUR" && ${1:-} != --force ]]; then
  echo "boot-theme.nix is up to date ($REV)."
  exit 0
fi

echo "rev = \"$REV\";"
echo

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Parallel fetches; each writes its own file, printed in order afterwards.
pids=()
for theme in "${THEMES[@]}"; do
  nix-prefetch-git --url "$URL" --rev "$REV" --sparse-checkout "$theme" --quiet \
    >"$tmp/${theme##*/}" &
  pids+=($!)
done

fail=0
for pid in "${pids[@]}"; do wait "$pid" || fail=1; done

for theme in "${THEMES[@]}"; do
  name=${theme##*/}
  hash=$(sed -n 's/.*"hash": "\(.*\)".*/\1/p' "$tmp/$name")
  echo "$name = {"
  echo "  path = \"$theme\";"
  echo "  hash = \"${hash:-FETCH FAILED}\";"
  echo "};"
done
exit "$fail"
