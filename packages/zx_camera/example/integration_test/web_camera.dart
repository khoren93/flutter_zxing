// The camera of a browser, a part of web_test.dart.

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zx_camera/testing.dart';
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
    await expectLater(camera.setTorch(true), throwsA(isA<ZxCameraException>()));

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

  testWidgets('a camera chosen by its id opens at a rate it cannot do', (
    tester,
  ) async {
    final id = (await ZxCamera.devices()).first.id;
    final camera = ZxCamera(
      ZxCameraConfig(
        selector: ZxCameraSelector.device(id),
        frameRate: const ZxFrameRate(240),
      ),
    );
    addTearDown(camera.dispose);
    await camera.open();
    final state = await until(tester, camera, (state) => state.isRunning);
    expect(state.device?.id, id);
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
      matches(
        RegExp(r'^640x480 (nv12|i420|rgba|bgra) true 100x50 50x25 3750$'),
      ),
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

  // native/mean_brightness.c, built by tool/build_wasm.sh.
  const brightness = ZxWasmModule.asset('assets/wasm/mean_brightness.wasm');
  double mean(ZxNativeResult result) =>
      ByteData.sublistView(result.bytes).getFloat64(0, Endian.little);
  Uint8List step(int value) => Uint8List(4)..buffer.asInt32List()[0] = value;

  testWidgets('a processor in WebAssembly gets the frames', (tester) async {
    final camera = ZxCamera(
      const ZxCameraConfig(resolution: ZxCameraResolution.vga),
    );
    addTearDown(camera.dispose);
    final task = camera.addWasmProcessor(
      brightness,
      create: 'mean_brightness_create',
      decode: (result) => result,
    );
    final results = <ZxNativeResult>[];
    final errors = <Object>[];
    task.results.listen(results.add, onError: errors.add);
    await camera.open();
    await task.started;
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (results.length < 5) {
      if (DateTime.now().isAfter(deadline)) {
        fail('no results: ${camera.stats}, ${task.stats}, $errors');
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(errors, isEmpty);
    final first = results.first;
    expect(mean(first), inInclusiveRange(0, 1));
    expect(first.bytes.length, 8);
    expect(first.geometry.width, 640);
    expect(first.geometry.height, 480);
    expect(first.time, greaterThan(Duration.zero));
    final sequences = [for (final r in results) r.sequence];
    expect(sequences, orderedEquals([...sequences]..sort()));
    expect(task.stats.processed, greaterThanOrEqualTo(5));
    // Firefox gives a page that is not isolated a clock of about 1 ms, which
    // a small frame may take less than.
    expect(task.stats.processingTime, greaterThanOrEqualTo(Duration.zero));

    // A message it refuses is reported; one it takes changes nothing seen.
    task.send(Uint8List.fromList([1, 2, 3]));
    while (errors.isEmpty) {
      if (DateTime.now().isAfter(deadline)) fail('no error');
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(
      errors.single,
      const ZxNativeException('the step is a positive int32_t'),
    );
    task.send(step(1));
    final before = results.length;
    while (results.length < before + 3) {
      if (DateTime.now().isAfter(deadline)) fail('no more results');
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(() => task.send('text'), throwsArgumentError);
    debugPrint('wasm: ${task.stats}');
    await task.cancel();
    await task.done;
  });

  testWidgets('a processor in WebAssembly gets the copies of a platform '
      'in Dart', (tester) async {
    final cameras = ZxFakeCameras()..install();
    addTearDown(cameras.uninstall);
    final camera = ZxCamera();
    addTearDown(camera.dispose);
    await camera.open();
    final task = camera.addWasmProcessor(
      brightness,
      create: 'mean_brightness_create',
      decode: mean,
    );
    await task.started;
    task.send(step(1));
    final next = task.results.first;
    // Two columns, 0 and 255: half bright, every pixel read.
    cameras.submit(
      ZxFrame(
        format: ZxPixelFormat.gray,
        geometry: const ZxFrameGeometry(width: 2, height: 2),
        planes: [
          ZxPlane(
            bytes: Uint8List.fromList([0, 255, 0, 255]),
            width: 2,
            height: 2,
            bytesPerRow: 2,
          ),
        ],
      ),
    );
    expect(await next, 0.5);
    await task.cancel();
  });

  testWidgets('a module that cannot make the processor ends the task', (
    tester,
  ) async {
    final camera = ZxCamera();
    addTearDown(camera.dispose);
    final missing = camera.addWasmProcessor(
      brightness,
      create: 'edges_create',
      decode: mean,
    );
    await expectLater(
      missing.done,
      throwsA(
        isA<ZxCameraException>()
            .having((e) => e.code, 'code', ZxCameraErrorCode.failed)
            .having((e) => e.message, 'message', contains('edges_create')),
      ),
    );
    final nowhere = camera.addWasmProcessor(
      const ZxWasmModule.asset('assets/wasm/nowhere.wasm'),
      create: 'mean_brightness_create',
      decode: mean,
    );
    await expectLater(nowhere.done, throwsA(isA<ZxCameraException>()));
  });
}
