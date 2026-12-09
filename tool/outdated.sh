#!/usr/bin/env bash
# What can be updated, everywhere in the repository: the monthly check that
# replaces dependabot (make outdated). It only reports; nothing is changed.
#
#   pub         every package and app: their direct dependencies
#   npm         tool/ (the headless browser), website/ and
#               packages/zx_camera/website/ (the two sites)
#   actions     the GitHub Actions of .github/workflows against their latest
#               releases (needs gh)
#   engine      the zxing-cpp submodule and the Emscripten of the web engine
#
# The actions follow major tags (v7), which move on their own: only a new
# major needs a change, and flutter-action's pinned commit.
#
# usage: tool/outdated.sh
set -uo pipefail
cd "$(dirname "$0")/.." || exit

section() { printf '\n=== %s\n' "$1"; }

for dir in . example tool packages/zx_camera packages/zx_camera/example \
           packages/zx_camera/tool zxscanner; do
  [ -f "$dir/pubspec.yaml" ] || continue
  section "pub: $dir"
  (cd "$dir" && flutter pub outdated --no-dev-dependencies --no-transitive 2>&1 |
    grep -v '^Resolving\|^Downloading\|^Got dependencies\|^Showing outdated\|^\[\*\] indicates\|^$')
done

for dir in tool website packages/zx_camera/website; do
  section "npm: $dir"
  # npm outdated fails when something is outdated: that is its report.
  out=$(cd "$dir" && npm outdated)
  echo "${out:-all up-to-date}"
done

section "GitHub Actions"
if command -v gh >/dev/null; then
  grep -ho 'uses: [^ ]*@[^ ]*\( # v[0-9.]*\)\?' .github/workflows/*.yml | sort -u |
    while read -r _ ref _ comment; do
      repo=${ref%@*}
      repo=$(echo "$repo" | cut -d/ -f1-2)
      used=${comment:-${ref#*@}}
      latest=$(gh api "repos/$repo/releases/latest" --jq .tag_name 2>/dev/null || echo '?')
      printf '  %-34s %-10s latest %s\n' "$repo" "$used" "$latest"
    done
else
  echo "  needs gh"
fi

section "Engine"
zxing=$(git -C third_party/zxing-cpp describe --tags 2>/dev/null || echo '?')
latest=$(gh api repos/zxing-cpp/zxing-cpp/releases/latest --jq .tag_name 2>/dev/null || echo '?')
echo "  zxing-cpp    $zxing, latest $latest (then: make sources, corpus results)"
# shellcheck source=tool/wasm_config.sh
source tool/wasm_config.sh
latest=$(git ls-remote --tags --refs https://github.com/emscripten-core/emsdk 2>/dev/null |
  sed 's|.*/||' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1)
echo "  Emscripten   $FZX_EMSCRIPTEN_VERSION, latest ${latest:-?} (tool/wasm_config.sh)"
# shellcheck source=packages/zx_camera/tool/wasm_config.sh
source packages/zx_camera/tool/wasm_config.sh
echo "  zx_camera    Emscripten $ZXC_EMSCRIPTEN_VERSION (packages/zx_camera/tool/wasm_config.sh): bump it with the engine's"
