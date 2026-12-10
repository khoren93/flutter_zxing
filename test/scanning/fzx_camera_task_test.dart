// The engine's processor on a zx_camera camera: zx_camera's test cameras hand
// frames to the native processor on its own thread, as a device's camera
// does.
@Tags(<String>['native'])
@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/src/engine/engine.dart';
import 'package:flutter_zxing/src/engine/engine_protocol.dart';
import 'package:flutter_zxing/src/scanning/camera/fzx_camera_task.dart';
import 'package:flutter_zxing/src/scanning/camera/fzx_processor.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';

/// A gray frame of [width] × [height] with a QR code of [text] at [left],
/// [top], 4 pixels a module; blank without [text].
Future<ZxFrame> _frame(
  String? text,
  int left,
  int top, {
  int width = 320,
  int height = 240,
  int rotation = 0,
}) async {
  final Uint8List gray = Uint8List(width * height)
    ..fillRange(0, width * height, 255);
  if (text != null) {
    await _draw(gray, width, text, left, top);
  }
  return ZxFrame(
    format: ZxPixelFormat.gray,
    geometry: ZxFrameGeometry(width: width, height: height, rotation: rotation),
    planes: <ZxPlane>[
      ZxPlane(bytes: gray, width: width, height: height, bytesPerRow: width),
    ],
  );
}

Future<void> _draw(
  Uint8List gray,
  int width,
  String text,
  int left,
  int top,
) async {
  final EngineSymbol qr = await BarcodeEngine.shared.write(
    utf8.encode(text),
    binary: false,
    format: 'QRCode',
    options: '',
  );
  for (int y = 0; y < qr.height * 4; y++) {
    for (int x = 0; x < qr.width * 4; x++) {
      if (qr.modules[(y ~/ 4) * qr.width + x ~/ 4] != 0) {
        gray[(top + y) * width + left + x] = 0;
      }
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ZxFakeCameras cameras;
  late ZxCamera camera;
  setUp(() async {
    cameras = ZxFakeCameras()..install();
    camera = ZxCamera();
    await camera.open();
  });
  tearDown(() {
    camera.dispose();
    cameras.uninstall();
  });

  test('reads the frames of the camera, and only finds wake Dart', () async {
    final ZxFrameTask<FzxCameraResult> task = addFzxProcessor(camera);
    await task.started;
    final StreamIterator<FzxCameraResult> results =
        StreamIterator<FzxCameraResult>(task.results);

    final ZxFrame code = await _frame('zx_camera', 40, 40);
    cameras.submit(code);
    expect(await results.moveNext(), isTrue);
    final FzxCameraResult found = results.current;
    expect(found.barcodes!.barcodes.single.text, 'zx_camera');
    expect(found.cut, isNotNull);
    expect((found.width, found.height), (320, 240));

    // A blank frame: one result, the codes gone; then nothing.
    final ZxFrame blank = await _frame(null, 0, 0);
    cameras.submit(blank);
    expect(await results.moveNext(), isTrue);
    expect(results.current.barcodes, isNull);

    // The window and once: the left half of the picture of a frame turned
    // by 180°, whose right half holds the code.
    task.send(
      fzxCameraSettings(
        const EngineReadOptions(),
        window: const Rect.fromLTRB(0, 0, 0.5, 1),
        once: true,
      ),
    );
    final ZxFrame turned = await _frame('turned', 200, 40, rotation: 180);
    cameras.submit(turned);
    expect(await results.moveNext(), isTrue);
    expect(results.current.barcodes!.barcodes.single.text, 'turned');
    expect(results.current.colors, isNotNull);
    expect(results.current.window, const Rect.fromLTWH(160, 0, 160, 240));
    await task.cancel();
    await results.cancel();
  });
}
