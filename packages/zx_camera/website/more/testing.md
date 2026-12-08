# Testing

`package:zx_camera/testing.dart` puts cameras made of nothing in the place of
the device's: they open, fail, get interrupted and deliver the frames a test
gives them, through the real core, to the real processors.

```dart
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';

/// A gray frame of one value.
ZxFrame grayFrame(int value, {int width = 64, int height = 48}) => ZxFrame(
  format: ZxPixelFormat.gray,
  geometry: ZxFrameGeometry(width: width, height: height),
  planes: [
    ZxPlane(
      bytes: Uint8List(width * height)..fillRange(0, width * height, value),
      width: width,
      height: height,
      bytesPerRow: width,
    ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reads the brightness of a frame', () async {
    final cameras = ZxFakeCameras()..install();
    addTearDown(cameras.uninstall);

    final camera = ZxCamera();
    addTearDown(camera.dispose);
    await camera.open();
    final task = camera.process(meanBrightness);
    await task.started;
    final brightness = task.results.first;
    cameras.submit(grayFrame(128));
    expect(await brightness, closeTo(0.5, 0.01));
  });
}
```

Frames are processed in native code and in other isolates, for which the time
of a `testWidgets` stands still: wait for results in `tester.runAsync` there.

A fake camera can also be told to fail, to be interrupted or to be unplugged,
to test what the app shows then: [`ZxFakeCameras`](https://pub.dev/documentation/zx_camera/latest/testing/ZxFakeCameras-class.html)
has the whole list.
