// The API on the web, without a camera: what does not need one. The camera of
// a browser is tested in Chrome and Firefox with their fake cameras by the
// example's web tests (`make web-test`).
@TestOn('browser')
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/zx_camera.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the browser has cameras', () {
    expect(ZxCamera.isSupported, isTrue);
  });

  test('a frame of your own pixels can be read', () {
    final frame = ZxFrame(
      format: ZxPixelFormat.gray,
      geometry: const ZxFrameGeometry(width: 2, height: 1),
      planes: [
        ZxPlane(
          bytes: Uint8List.fromList([3, 4]),
          width: 2,
          height: 1,
          bytesPerRow: 2,
        ),
      ],
    );
    expect(frame.planes.single.bytes, [3, 4]);
  });

  test('a disposed camera takes no processor', () {
    final camera = ZxCamera()..dispose();
    expect(
      () => camera.addWasmProcessor(
        const ZxWasmModule.asset('assets/edges.wasm'),
        create: 'edges_create',
        decode: (result) => result,
      ),
      throwsStateError,
    );
    expect(() => camera.process((_) => 1), throwsStateError);
  });

  test('the clock runs', () {
    expect(ZxCamera.now, greaterThanOrEqualTo(Duration.zero));
  });
}
