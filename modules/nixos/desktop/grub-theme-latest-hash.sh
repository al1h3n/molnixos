#!/usr/bin/env bash
# Print rev + hash of the newest Graphite GRUB theme for grub-theme.nix.
# Downloads nothing when grub-theme.nix already has the newest rev
# (pass --force to prefetch anyway). Fetch is shallow + sparse: only other/grub2.
set -euo pipefail
cd "$(dirname "$0")"

# Tools from the repo's own flake.lock: no extra nixpkgs download, and no
# store paths beyond what the system already uses.
if ! command -v nix-prefetch-git >/dev/null || ! command -v git >/dev/null; then
  exec nix shell --option warn-dirty false --inputs-from ../../.. \
    nixpkgs#nix-prefetch-git nixpkgs#git -c "$0" "$@"
fi

URL=https://github.com/vinceliuice/Graphite-gtk-theme.git
REV=$(git ls-remote "$URL" HEAD | cut -f1)
CUR=$(sed -n 's/.*rev = "\([0-9a-f]\{40\}\)".*/\1/p' grub-theme.nix)

if [[ $REV == "$CUR" && ${1:-} != --force ]]; then
  echo "grub-theme.nix is up to date ($REV)."
  exit 0
fi

# nix-prefetch-git prints SRI in "hash": no jq or `nix hash convert` needed.
HASH=$(nix-prefetch-git --url "$URL" --rev "$REV" --sparse-checkout other/grub2 --quiet |
  sed -n 's/.*"hash": "\(.*\)".*/\1/p')

echo "rev = \"$REV\";"
echo "hash = \"$HASH\";"
