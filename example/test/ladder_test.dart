// The load ladder's camera steps on zx_camera: its test cameras hand frames
// to the engine's processor, as a device's camera does.
import 'dart:typed_data';

// material.dart is deprecated since Flutter 3.47 in favour of package:material_ui,
// which needs Flutter 3.47; the example still supports Flutter 3.41.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: implementation_imports
import 'package:flutter_zxing/src/scanning/scanner_controller.dart'
    show ScannerCameraPlugin, ScannerControllerDebug;
import 'package:flutter_zxing_example/diagnostics/diag_metrics.dart';
import 'package:flutter_zxing_example/diagnostics/ladder.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';

const int _width = 1280, _height = 720;

final ZxFrame _blank = ZxFrame(
  format: ZxPixelFormat.gray,
  geometry: const ZxFrameGeometry(width: _width, height: _height, rotation: 90),
  planes: <ZxPlane>[
    ZxPlane(
      bytes: Uint8List(_width * _height)..fillRange(0, _width * _height, 255),
      width: _width,
      height: _height,
      bytesPerRow: _width,
    ),
  ],
);

void main() {
  late ZxFakeCameras cameras;
  setUp(() {
    cameras = ZxFakeCameras()..install();
    ScannerControllerDebug.cameraPlugin = ScannerCameraPlugin.zxCamera;
  });
  tearDown(() {
    cameras.uninstall();
    ScannerControllerDebug.cameraPlugin = ScannerCameraPlugin.zxCamera;
  });

  Future<LadderPageState> open(WidgetTester tester) async {
    final DiagMetrics metrics = DiagMetrics();
    addTearDown(metrics.dispose);
    final GlobalKey<LadderPageState> key = GlobalKey<LadderPageState>();
    await tester.pumpWidget(
      MaterialApp(
        home: LadderPage(key: key, metrics: metrics),
      ),
    );
    return key.currentState!;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    // The camera closes off the test clock.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
  }

  testWidgets('the camera steps run on zx_camera and say so', (
    WidgetTester tester,
  ) async {
    final LadderPageState ladder = await open(tester);
    expect(ladder.camera, ScannerCameraPlugin.zxCamera);
    expect(
      LadderStep.l3.describe(ScannerCameraPlugin.zxCamera),
      'L2 and the processor, which reads nothing',
    );
    expect(
      LadderStep.l3.describe(ScannerCameraPlugin.camera),
      'L2 and the frame stream, empty handler',
    );

    await tester.runAsync(() => ladder.setStep(LadderStep.l2));
    await tester.pump();
    expect(find.byType(ZxCameraPreview), findsOneWidget);

    // L5: the processor reads every frame's window.
    await tester.runAsync(() async {
      await ladder.setStep(LadderStep.l5);
      final DateTime end = DateTime.now().add(const Duration(seconds: 5));
      while (ladder.reads < 3 && DateTime.now().isBefore(end)) {
        if (cameras.makesFrames) {
          cameras.submit(_blank);
        }
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    expect(ladder.reads, greaterThanOrEqualTo(3));
    await tester.pump();
    expect(find.textContaining('L5'), findsWidgets);
    await close(tester);
  });

  testWidgets('the camera can be changed from the VM service', (
    WidgetTester tester,
  ) async {
    final LadderPageState ladder = await open(tester);
    await tester.runAsync(() => ladder.setCamera(ScannerCameraPlugin.camera));
    await tester.pump();
    expect(ScannerControllerDebug.cameraPlugin, ScannerCameraPlugin.camera);
    expect(ladder.camera, ScannerCameraPlugin.camera);
    await close(tester);
  });
}
