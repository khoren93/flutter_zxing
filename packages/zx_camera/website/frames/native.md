# Native processors

C, C++, Rust, anything that makes C functions: a native processor runs on a
thread of its own, on the frame where it is, and no Dart code runs per frame.
Dart gets only its results.

A native processor is a struct of C functions, described by one header,
[`src/include/zxc_processor.h`](https://github.com/khoren93/flutter_zxing/blob/main/packages/zx_camera/src/include/zxc_processor.h): copy it into your
package, there is nothing to link. Your package builds its own C code, with a
build hook like [`example/hook/build.dart`](https://github.com/khoren93/flutter_zxing/blob/main/packages/zx_camera/example/hook/build.dart), which
also names the library that `@Native` finds the function in.

```c
static void process(zxc_processor* self, const zxc_frame* frame,
                    zxc_context* context) {
  const double brightness = mean(&frame->planes[0]);
  context->emit(context, &brightness, sizeof brightness);
}
```

```dart
import 'dart:ffi';

import 'package:zx_camera/ffi.dart';

@Native<Pointer<ZxcProcessor> Function()>()
external Pointer<ZxcProcessor> brightness_create();

final task = camera.addNativeProcessor(
  brightness_create(),
  decode: (result) =>
      ByteData.sublistView(result.bytes).getFloat64(0, Endian.host),
);
```

It runs on a thread of its own, on the frame where it is, and no Dart code runs
per frame. On Apple platforms the frame also carries its `CVPixelBuffer`, for
Vision, Core ML and Metal. The example has a complete one:
[`example/native/mean_brightness.c`](https://github.com/khoren93/flutter_zxing/blob/main/packages/zx_camera/example/native/mean_brightness.c) and
[`example/lib/native_brightness.dart`](https://github.com/khoren93/flutter_zxing/blob/main/packages/zx_camera/example/lib/native_brightness.dart).
