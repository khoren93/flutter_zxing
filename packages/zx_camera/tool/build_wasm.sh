#!/usr/bin/env bash
# Builds what the web runs in WebAssembly, standalone modules without
# JavaScript glue, not committed:
#   assets/web/zxc.wasm, the core's image conversion, which apps get in the
#     package;
#   example/assets/wasm/mean_brightness.wasm, the example's processor in C,
#     built as an app builds its own: see ZxCamera.addWasmProcessor.
# `make wasm` builds them, and so do the web tests (`make web-test`).
#
# Needs the Emscripten of tool/wasm_config.sh: its `emcc` on PATH, or an emsdk
# in $EMSDK with that version installed. Built again when the version there
# changes.
#
# usage: tool/build_wasm.sh [--force]
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=SCRIPTDIR/wasm_config.sh
source tool/wasm_config.sh

force="${1:-}"

version_of() { "$1" --version 2>/dev/null | head -1 | sed -E 's/.* ([0-9]+\.[0-9]+\.[0-9]+) .*/\1/'; }

# The emcc of the pinned version: from PATH, or else from $EMSDK.
emcc=""
found=""
for candidate in "$(command -v emcc || true)" "${EMSDK:+$EMSDK/upstream/emscripten/emcc}"; do
  [ -n "$candidate" ] && [ -x "$candidate" ] || continue
  version=$(version_of "$candidate")
  if [ "$version" = "$ZXC_EMSCRIPTEN_VERSION" ]; then
    emcc=$candidate
    break
  fi
  found="$found $version ($candidate)"
done
if [ -n "$emcc" ] && [ "$emcc" != "$(command -v emcc || true)" ]; then
  export EM_CONFIG="$EMSDK/.emscripten"
fi

# Whether <out> is older than any of the files after it.
stale() {
  local out=$1
  shift
  [ "$force" = "--force" ] || [ ! -f "$out" ] ||
    [ -n "$(find "$@" tool/build_wasm.sh tool/wasm_config.sh -newer "$out" | head -1)" ]
}

build() {
  if [ -z "$emcc" ]; then
    echo "Needs Emscripten $ZXC_EMSCRIPTEN_VERSION (tool/wasm_config.sh), found:${found:- none}." >&2
    echo "Put its emcc on PATH, or set EMSDK to an emsdk with it:" >&2
    echo "  emsdk install $ZXC_EMSCRIPTEN_VERSION && emsdk activate $ZXC_EMSCRIPTEN_VERSION" >&2
    exit 1
  fi
  "$emcc" "$@"
}

core=(src/zxc_image.c src/zxc_camera.c src/zxc_task.c src/zxc_os.c)
out=assets/web/zxc.wasm
if stale "$out" "${core[@]}" src/*.h src/include/*.h; then
  build -O3 -msimd128 -std=c11 -Isrc -Isrc/include "${core[@]}" \
    --no-entry -sSTANDALONE_WASM -sALLOW_MEMORY_GROWTH -sFILESYSTEM=0 \
    -sEXPORTED_FUNCTIONS=_malloc,_free,_zxc_converter_create,_zxc_convert,_zxc_free \
    -o "$out"
  echo "Built $out ($(wc -c < "$out" | tr -d ' ') bytes)."
fi

processor=example/native/mean_brightness.c
out=example/assets/wasm/mean_brightness.wasm
if stale "$out" "$processor" src/include/zxc_processor.h; then
  build -O3 -msimd128 -std=c11 -Isrc/include "$processor" \
    --no-entry -sSTANDALONE_WASM -sALLOW_MEMORY_GROWTH -sALLOW_TABLE_GROWTH \
    -sEXPORTED_FUNCTIONS=_mean_brightness_create,_malloc,_free \
    -o "$out"
  echo "Built $out ($(wc -c < "$out" | tr -d ' ') bytes)."
fi
