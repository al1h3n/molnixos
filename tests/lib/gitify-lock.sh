#!/usr/bin/env bash
# gitify-lock.sh <flake.lock> - rewrite every github: node to the same commit
# fetched with plain git (same narHash, so nix still verifies the content).
# Only for sandboxes/CI that block GitHub tarball downloads but allow git.
set -euo pipefail
tmp=$(mktemp)
jq '.nodes |= with_entries(
      if .value.locked.type? == "github" then
        .value.locked |= ({
          type: "git",
          url: "https://github.com/\(.owner)/\(.repo)",
          rev: .rev,
          narHash: .narHash,
          lastModified: .lastModified,
          shallow: true
        })
        # `original` stays as written in flake.nix, or nix would re-lock.
      else . end)' "$1" >"$tmp"
mv "$tmp" "$1"
