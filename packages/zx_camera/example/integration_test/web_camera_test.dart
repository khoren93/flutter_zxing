// The camera of a browser. Runs in Chrome with its fake camera:
//
//   make camera-web-test
@TestOn('browser')
library;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zx_camera/zx_camera.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<ZxCameraState> until(
    WidgetTester tester,
    ZxCamera camera,
    bool Function(ZxCameraState state) test,
  ) async {
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (!test(camera.value)) {
      if (DateTime.now().isAfter(deadline)) {
        fail('waited in vain, at ${camera.value}');
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    return camera.value;
  }

  testWidgets('the browser has a camera', (tester) async {
    expect(ZxCamera.isSupported, isTrue);
    expect(await ZxCamera.requestPermission(), ZxCameraPermission.granted);
    expect(await ZxCamera.checkPermission(), ZxCameraPermission.granted);
    final devices = await ZxCamera.devices();
    expect(devices, isNotEmpty);
    expect(devices.first.id, isNotEmpty);
  });

  testWidgets('a camera opens, shows its picture and closes', (tester) async {
    final camera = ZxCamera(
      const ZxCameraConfig(resolution: ZxCameraResolution.vga),
    );
    addTearDown(camera.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ZxCameraPreview(camera),
      ),
    );
    await camera.open();
    final state = await until(tester, camera, (state) => state.isRunning);
    expect(state.geometry?.width, 640);
    expect(state.geometry?.height, 480);
    expect(state.device?.id, isNotEmpty);
    await tester.pump();
    expect(find.byType(HtmlElementView), findsOneWidget);

    await camera.pause();
    await until(tester, camera, (s) => s.status == ZxCameraStatus.paused);
    await camera.resume();
    await until(tester, camera, (state) => state.isRunning);

    // The fake camera has no torch.
    await expectLater(
      camera.setTorch(true),
      throwsA(isA<ZxCameraException>()),
    );

    await camera.close();
    await until(tester, camera, (s) => s.status == ZxCameraStatus.closed);
    await tester.pump();
    expect(find.byType(HtmlElementView), findsNothing);
  });

  testWidgets('a camera that is not there is not found', (tester) async {
    final camera = ZxCamera(
      const ZxCameraConfig(selector: ZxCameraSelector.device('nowhere')),
    );
    addTearDown(camera.dispose);
    await expectLater(
      camera.open(),
      throwsA(
        isA<ZxCameraException>().having(
          (error) => error.code,
          'code',
          ZxCameraErrorCode.notFound,
        ),
      ),
    );
    expect(camera.value.status, ZxCameraStatus.failed);
  });

  testWidgets('a frame of your own pixels converts', (tester) async {
    // The conversion loads when the app starts.
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    late ZxFrame frame;
    for (;;) {
      frame = ZxFrame(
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
      try {
        frame.convert(ZxPixelFormat.gray);
        break;
      } on StateError {
        if (DateTime.now().isAfter(deadline)) rethrow;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
    }
    expect(frame.convert(ZxPixelFormat.rgba).bytes, [
      ...[10, 10, 10, 255],
      ...[20, 20, 20, 255],
    ]);
    final turned = frame.convert(ZxPixelFormat.gray, upright: true);
    expect(turned.bytes, [10, 20]);
  });

  testWidgets('processors get the frames of the camera', (tester) async {
    final camera = ZxCamera(
      const ZxCameraConfig(resolution: ZxCameraResolution.vga),
    );
    addTearDown(camera.dispose);
    final seen = <String>[];
    ZxFrame? kept;
    final task = camera.process((frame) {
      kept = frame;
      final y = frame.planes.first;
      var sum = 0;
      for (var x = 0; x < y.width; x++) {
        sum += y.bytes[y.bytesPerRow * (y.height ~/ 2) + x];
      }
      final part = frame.crop(const Rect.fromLTWH(10, 10, 100, 50));
      final image = part.convert(ZxPixelFormat.rgb, width: 50);
      seen.add(
        '${frame.width}x${frame.height} ${frame.format.name} '
        '${sum > 0} ${part.width}x${part.height} '
        '${image.width}x${image.height} ${image.bytes.length}',
      );
      return frame.sequence;
    });
    final sequences = <int>[];
    task.results.listen(sequences.add);
    await camera.open();
    await until(tester, camera, (state) => state.isRunning);
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (sequences.length < 5) {
      if (DateTime.now().isAfter(deadline)) {
        fail('no frames: ${camera.stats}');
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    debugPrint('frames: ${seen.first}, ${camera.stats}, ${task.stats}');
    expect(
      seen.first,
      matches(RegExp(r'^640x480 (nv12|i420|rgba|bgra) true 100x50 50x25 3750$')),
    );
    expect(sequences, orderedEquals([...sequences]..sort()));
    expect(() => kept!.planes, throwsStateError);
    await task.cancel();
  });

  testWidgets('images come in the size asked for', (tester) async {
    final camera = ZxCamera(
      const ZxCameraConfig(resolution: ZxCameraResolution.vga),
    );
    addTearDown(camera.dispose);
    final images = <ZxImage>[];
    final subscription = camera
        .images(
          format: ZxPixelFormat.rgba,
          crop: const Rect.fromLTWH(0, 0, 0.5, 1),
          width: 160,
        )
        .listen(images.add);
    await camera.open();
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (images.length < 3) {
      if (DateTime.now().isAfter(deadline)) {
        fail('no images: ${camera.stats}');
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    await subscription.cancel();
    final image = images.last;
    expect(image.width, 160);
    expect(image.height, 240);
    expect(image.bytes.length, image.bytesPerRow * 240);
    expect(image.geometry.region, const Rect.fromLTWH(0, 0, 0.5, 1));
  });
}
