// What is left of the API where there is neither a platform nor native code.
@TestOn('browser')
library;

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/zx_camera.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final throwsUnsupported = throwsA(
    isA<ZxCameraException>().having(
      (error) => error.code,
      'code',
      ZxCameraErrorCode.unsupported,
    ),
  );

  test('there are no cameras', () async {
    expect(ZxCamera.isSupported, isFalse);
    expect(await ZxCamera.devices(), isEmpty);
    expect(await ZxCamera.deviceChanges.isEmpty, isTrue);
    await expectLater(ZxCamera.checkPermission(), throwsUnsupported);
    await expectLater(ZxCamera.requestPermission(), throwsUnsupported);
    await expectLater(ZxCamera.openSettings(), throwsUnsupported);
    final camera = ZxCamera();
    await expectLater(camera.open(), throwsUnsupported);
    expect(camera.value.status, ZxCameraStatus.failed);
    camera.dispose();
  });

  test('there are no frames', () {
    final camera = ZxCamera();
    expect(() => camera.process((_) => 1), throwsUnsupported);
    expect(camera.images, throwsUnsupported);
    expect(camera.stats.delivered, 0);
    camera.dispose();
    expect(
      () => ZxFrame(
        format: ZxPixelFormat.gray,
        geometry: const ZxFrameGeometry(width: 1, height: 1),
        planes: [
          ZxPlane(bytes: Uint8List(1), width: 1, height: 1, bytesPerRow: 1),
        ],
      ),
      throwsUnsupportedError,
    );
  });

  test('the clock runs', () {
    expect(ZxCamera.now, greaterThanOrEqualTo(Duration.zero));
  });
}
