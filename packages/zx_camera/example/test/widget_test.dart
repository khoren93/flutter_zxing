import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';
import 'package:zx_camera_example/main.dart';

void main() {
  testWidgets('shows how bright the picture is', (tester) async {
    final cameras = ZxFakeCameras()..install();
    addTearDown(cameras.uninstall);

    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();
    expect(find.text('running'), findsOneWidget);
    expect(find.text('No frames yet'), findsOneWidget);

    final frame = ZxFrame(
      format: ZxPixelFormat.gray,
      geometry: const ZxFrameGeometry(width: 32, height: 32),
      planes: [
        ZxPlane(
          bytes: Uint8List(32 * 32)..fillRange(0, 32 * 32, 102),
          width: 32,
          height: 32,
          bytesPerRow: 32,
        ),
      ],
    );
    final brightness = find.text('Brightness 40 %');
    for (var i = 0; i < 100 && brightness.evaluate().isEmpty; i++) {
      cameras.submit(frame);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    expect(brightness, findsOneWidget);
  });
}
