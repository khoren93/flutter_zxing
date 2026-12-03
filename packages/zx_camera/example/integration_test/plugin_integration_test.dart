import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zx_camera/zx_camera.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the core is part of the app', (tester) async {
    final frame = ZxFrame(
      format: ZxPixelFormat.gray,
      geometry: const ZxFrameGeometry(width: 2, height: 1),
      planes: [
        ZxPlane(
          bytes: Uint8List.fromList([10, 20]),
          width: 2,
          height: 1,
          bytesPerRow: 2,
        ),
      ],
    );
    expect(frame.convert(ZxPixelFormat.rgba).bytes, [
      ...[10, 10, 10, 255],
      ...[20, 20, 20, 255],
    ]);
  });
}
