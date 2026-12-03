import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/zx_camera.dart';

void main() {
  test('needs no binding before it is used', () {
    expect(ZxCamera.isSupported, isNotNull);
    expect(ZxCamera().value, const ZxCameraState());
  });
}
