# WebAssembly on the web

The same C runs on the web, built for WebAssembly instead, in a worker of its
own. The browser copies each frame once, off the main thread, straight into the
module's memory.

```sh
emcc -O3 -msimd128 brightness.c --no-entry -sSTANDALONE_WASM \
  -sALLOW_MEMORY_GROWTH -sALLOW_TABLE_GROWTH \
  -sEXPORTED_FUNCTIONS=_brightness_create,_malloc,_free -o brightness.wasm
```

```dart
final task = camera.addWasmProcessor(
  const ZxWasmModule.asset('packages/brightness/web/brightness.wasm'),
  create: 'brightness_create',
  decode: (result) =>
      ByteData.sublistView(result.bytes).getFloat64(0, Endian.little),
);
```

Put the `.wasm` in your package's assets; it is fetched and compiled once.
Results, `fail`, messages and the pace of the frames are as natively. A module
has no threads of its own there, and of WASI only the clocks, random numbers and
`fd_write` to the console. The example's brightness runs so on the web.
