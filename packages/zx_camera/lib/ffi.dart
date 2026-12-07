/// Frames for native code: processors in C, C++ or Rust, and pointers to the
/// pixels for code that calls native libraries.
///
/// Not for the web, where `ZxCamera.addWasmProcessor` runs the same C built
/// for WebAssembly.
library;

export 'src/ffi/native_processor.dart';
export 'src/frames/native_result.dart';
