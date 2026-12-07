#!/usr/bin/env bash
# Builds what the web runs in WebAssembly, standalone modules without
# JavaScript glue, not committed:
#   assets/web/zxc.wasm, the core's image conversion, which apps get in the
#     package;
#   example/assets/wasm/mean_brightness.wasm, the example's processor in C,
#     built as an app builds its own: see ZxCamera.addWasmProcessor.
# `make wasm` builds them, and so do the web tests and the web CI job.
#
# Needs Emscripten: `emcc` on PATH, or the emsdk in $EMSDK.
#
# usage: tool/build_wasm.sh [--force]
set -euo pipefail
cd "$(dirname "$0")/.."

force="${1:-}"

emcc=$(command -v emcc || true)
if [ -z "$emcc" ] && [ -n "${EMSDK:-}" ]; then
  emcc="$EMSDK/upstream/emscripten/emcc"
fi

# Whether <out> is older than any of the files after it.
stale() {
  local out=$1
  shift
  [ "$force" = "--force" ] || [ ! -f "$out" ] ||
    [ -n "$(find "$@" tool/build_wasm.sh -newer "$out" | head -1)" ]
}

build() {
  if [ -z "$emcc" ] || [ ! -x "$emcc" ]; then
    echo "No Emscripten: put emcc on PATH or set EMSDK." >&2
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
