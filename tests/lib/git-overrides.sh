#!/usr/bin/env bash
# Prints --override-input flags that re-point every locked github: input
# (including nested ones) at the same commit, fetched with plain git.
# Only for sandboxes that block GitHub tarball downloads but allow git.
# Usage: git-overrides.sh path/to/flake.lock
set -euo pipefail
jq -r '
  .nodes as $n
  | def walk_inputs($id; $prefix):
      ($n[$id].inputs // {}) | to_entries[]
      | select(.value | type == "string")            # skip "follows" edges
      | ($prefix + [.key]) as $p
      | ($n[.value]) as $node
      | (if $node.locked.type == "github" then
           "--override-input\t\($p | join("/"))\tgit+https://github.com/\($node.locked.owner)/\($node.locked.repo)?rev=\($node.locked.rev)&shallow=1"
         else empty end),
        walk_inputs(.value; $p);
    [walk_inputs(.root; [])] | unique[]
' "$1"
