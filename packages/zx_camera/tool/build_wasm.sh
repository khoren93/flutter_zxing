#!/usr/bin/env bash
# Builds the core's image conversion for the web: assets/web/zxc.wasm, a
# standalone module without JavaScript glue. Not committed: `make wasm` builds
# it, and so do the web tests and the web CI job; apps get it in the package.
#
# Needs Emscripten: `emcc` on PATH, or the emsdk in $EMSDK.
#
# usage: tool/build_wasm.sh [--force]
set -euo pipefail
cd "$(dirname "$0")/.."

out=assets/web/zxc.wasm
sources=(src/zxc_image.c src/zxc_camera.c src/zxc_task.c src/zxc_os.c)
if [ "${1:-}" != "--force" ] && [ -f "$out" ]; then
  newer=$(find "${sources[@]}" src/*.h src/include/*.h tool/build_wasm.sh -newer "$out" | head -1)
  [ -z "$newer" ] && exit 0
fi

emcc=$(command -v emcc || true)
if [ -z "$emcc" ] && [ -n "${EMSDK:-}" ]; then
  emcc="$EMSDK/upstream/emscripten/emcc"
fi
if [ -z "$emcc" ] || [ ! -x "$emcc" ]; then
  echo "No Emscripten: put emcc on PATH or set EMSDK." >&2
  exit 1
fi

"$emcc" -O3 -msimd128 -std=c11 -Isrc -Isrc/include "${sources[@]}" \
  --no-entry -sSTANDALONE_WASM -sALLOW_MEMORY_GROWTH -sFILESYSTEM=0 \
  -sEXPORTED_FUNCTIONS=_malloc,_free,_zxc_converter_create,_zxc_convert,_zxc_free \
  -o "$out"
echo "Built $out ($(wc -c < "$out" | tr -d ' ') bytes)."
