import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';
import 'package:zx_camera_example/main.dart';
import 'package:zx_camera_example/src/camera_page.dart';
import 'package:zx_camera_example/src/hub.dart';
import 'package:zx_camera_example/src/lanes.dart';
import 'package:zx_camera_example/src/works.dart';

ZxFrame gray(int value) => ZxFrame(
  format: ZxPixelFormat.gray,
  geometry: const ZxFrameGeometry(width: 32, height: 32),
  planes: [
    ZxPlane(
      bytes: Uint8List(32 * 32)..fillRange(0, 32 * 32, value),
      width: 32,
      height: 32,
      bytesPerRow: 32,
    ),
  ],
);

void main() {
  late ZxFakeCameras cameras;
  setUp(() => cameras = ZxFakeCameras()..install());
  tearDown(() => cameras.uninstall());

  testWidgets('opens on the camera with zx_camera and its numbers', (
    tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();
    final hub = HubScope.read(tester.element(find.byType(CameraPage)));
    expect(hub.side, Side.zx);
    expect(hub.work, Work.none);
    for (final label in ['CPU', 'Memory', 'One frame', 'Frames']) {
      expect(find.text(label), findsOneWidget);
    }
    // camera has no frames on the host: no switch.
    expect(find.textContaining('gives no frames here'), findsOneWidget);
    expect(hub.lane?.side, Side.zx);
  });

  testWidgets('does the chosen work on every frame in C', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();
    final hub = HubScope.read(tester.element(find.byType(CameraPage)));

    await tester.tap(find.text('Edges'));
    await tester.pump();
    await tester.runAsync(() => hub.settled);
    expect(hub.work, Work.edges);
    final lane = hub.lane!;
    expect(lane.work, Work.edges);

    for (var i = 0; i < 100 && lane.done < 3; i++) {
      cameras.submit(gray(i));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    expect(lane.done, greaterThanOrEqualTo(3));
    expect(lane.error.value, isNull);
    // Flat gray has no edges, and the screen says so.
    expect(lane.result, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('strong edges at 0.0 % of the pixels'), findsOneWidget);
  });

  testWidgets('Results offer diagnostics until there is a report', (
    tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Results'));
    await tester.pumpAndSettle();
    expect(find.text('No results yet'), findsOneWidget);
    expect(find.text('Run diagnostics'), findsOneWidget);
    final hub = HubScope.read(tester.element(find.text('No results yet')));
    await tester.runAsync(() => hub.settled);
    expect(hub.lane, isNull);
  });
}
