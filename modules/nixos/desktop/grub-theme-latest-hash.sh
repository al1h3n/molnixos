#!/usr/bin/env bash
# Print the fetchFromGitHub call of the newest Graphite GRUB theme for
# grub-theme.nix (nurl: newest commit, shallow sparse fetch of other/grub2).
# Says so and downloads nothing when grub-theme.nix already has it.
set -euo pipefail
cd "$(dirname "$0")"
command -v nurl >/dev/null || exec nix shell --inputs-from ../../.. nixpkgs#nurl -c "$0" "$@"

URL=https://github.com/vinceliuice/Graphite-gtk-theme
REV=$(git ls-remote "$URL" HEAD | cut -f1)
if grep -q "$REV" grub-theme.nix && [[ ${1:-} != --force ]]; then
  echo "grub-theme.nix is up to date ($REV)."
  exit 0
fi
nurl "$URL" "$REV" -a forceFetchGit true -a sparseCheckout '[ "other/grub2" ]'
