#!/usr/bin/env bash
# eval-all.sh - evaluate every host's final derivation (nothing is built).
#
# Catches what `nix flake check` alone does not: missing options, packages
# that do not exist on platform, wrong paths, type errors in any module.
#
#   tests/eval-all.sh                 evaluate everything
#   tests/eval-all.sh MolniPC         only hosts matching a pattern
#
# Environment:
#   MOLNI_GIT_FETCH=1      fetch github: inputs with git (CI sandboxes that
#                          block GitHub tarballs)
#   MOLNI_STUB_FONTS=1     replace apple-fonts with tests/stubs/apple-fonts
#                          (that input downloads from Apple during evaluation)
set -euo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
filter=${1:-}

# Flakes only see git-tracked files, so test throwaway copy that also has
# stub hardware-configuration.nix for every NixOS host.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# Files deleted but not yet committed are still in the index: skip them.
git -C "$repo" ls-files -z --cached --others --exclude-standard \
  | (cd "$repo" && while IFS= read -r -d '' f; do [ -e "$f" ] && printf '%s\0' "$f"; done) \
  | (cd "$repo" && xargs -0 cp --parents -t "$work")
git -C "$work" init -q
for dir in "$work"/hosts/*/; do
  [ -f "$dir/default.nix" ] || continue
  if grep -q 'os = "nixos"' "$dir/default.nix" && [ ! -e "$dir/hardware-configuration.nix" ]; then
    cat > "$dir/hardware-configuration.nix" <<'NIX'
{ ... }: {
  # Test stub - real file comes from nixos-generate-config.
  fileSystems."/" = { device = "/dev/disk/by-label/nixos"; fsType = "ext4"; };
  fileSystems."/boot" = { device = "/dev/disk/by-label/boot"; fsType = "vfat"; };
}
NIX
  fi
done
git -C "$work" add -A
# hardware-configuration.nix is git-ignored in real checkouts; stubs must be staged by force.
git -C "$work" add -f hosts/*/hardware-configuration.nix 2>/dev/null || true

flags=(--no-write-lock-file)
if [ "${MOLNI_GIT_FETCH:-0}" = 1 ]; then
  # 1. Inputs that are not in flake.lock yet (added by v2): newest commit via
  #    git. Locking them in the copy also records *their* inputs (nested).
  lockflags=()
  for spec in nix-darwin=nix-darwin/nix-darwin nix-homebrew=zhaofengli/nix-homebrew \
              system-manager=numtide/system-manager molnios-shared=al1h3n/molnios-shared; do
    name=${spec%%=*}
    if ! jq -e --arg n "$name" '.nodes.root.inputs[$n]' "$repo/flake.lock" >/dev/null; then
      lockflags+=(--override-input "$name" "git+https://github.com/${spec#*=}?shallow=1")
    fi
  done
  [ ${#lockflags[@]} -eq 0 ] || nix flake lock "$work" "${lockflags[@]}" 2>/dev/null
  # 2. Every github: node in the (now complete) lock -> the same commit via git.
  mapfile -t ov < <("$repo/tests/lib/git-overrides.sh" "$work/flake.lock" | grep -v $'\tapple-fonts' | tr '\t' '\n')
  flags+=("${ov[@]}")
fi
if [ "${MOLNI_STUB_FONTS:-0}" = 1 ]; then
  git -C "$work/tests/stubs/apple-fonts" init -q && git -C "$work/tests/stubs/apple-fonts" add -A
  flags+=(--override-input apple-fonts "path:$work/tests/stubs/apple-fonts")
fi

evaluate() { # <label> <attribute>
  [[ -z "$filter" || "$1" == *"$filter"* ]] || return 0
  local start end
  start=$(date +%s.%N)
  if out=$(nix eval "${flags[@]}" --json "$work#$2" 2>&1); then
    end=$(date +%s.%N)
    printf 'PASS  %-34s %6.1fs\n' "$1" "$(awk -v a="$start" -v b="$end" 'BEGIN { print b - a }')"
  else
    printf 'FAIL  %s\n' "$1"
    grep -A4 -E "error:" <<<"$out" | grep -v "^\s*…\|^\s*at \|^\s*[0-9]*|" | head -8 | sed "s/^/      /"
    failed=1
  fi
}
failed=0

names() { nix eval "${flags[@]}" --json "$work#$1" --apply builtins.attrNames 2>/dev/null | jq -r '.[]'; }

evaluate "unit tests" "checks.x86_64-linux.unit.drvPath"
evaluate "lib.hosts (installer data)" "lib.hosts"
for h in $(names nixosConfigurations); do
  evaluate "nixos   $h" "nixosConfigurations.$h.config.system.build.toplevel.drvPath"
done
for h in $(names darwinConfigurations); do
  evaluate "darwin  $h" "darwinConfigurations.$h.system.drvPath"
done
for h in $(names homeConfigurations); do
  evaluate "home    $h" "homeConfigurations.\"$h\".activationPackage.drvPath"
done
for h in $(names systemConfigs); do
  evaluate "system  $h" "systemConfigs.$h.drvPath"
done

echo
[ "$failed" = 0 ] && echo "all evaluations passed" || echo "some evaluations FAILED"
exit "$failed"
