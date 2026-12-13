import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';
import 'package:zx_camera_example/native_brightness.dart';

/// Two columns of different brightness.
ZxFrame columns(int left, int right, {ZxPixelFormat? format}) => ZxFrame(
  format: format ?? ZxPixelFormat.gray,
  geometry: const ZxFrameGeometry(width: 2, height: 2),
  planes: [
    if (format == null)
      ZxPlane(
        bytes: Uint8List.fromList([left, right, left, right]),
        width: 2,
        height: 2,
        bytesPerRow: 2,
      )
    else
      ZxPlane(
        bytes: Uint8List(16),
        width: 2,
        height: 2,
        bytesPerRow: 8,
        bytesPerPixel: 4,
      ),
  ],
);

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

  test('sends the brightness of every frame', () async {
    final task = addNativeBrightness(camera);
    final results = StreamIterator(task.results);
    for (final value in [0, 51, 255]) {
      final next = results.moveNext();
      cameras.submit(columns(value, 0));
      expect(await next, isTrue);
      expect(results.current, value / 255);
    }
    await task.cancel();
    expect(await results.moveNext(), isFalse);
    expect(task.stats.processed, 3);
    expect(task.stats.failed, 0);
    expect(camera.stats.held, 0);
  });

  test('takes a message between two frames', () async {
    final task = addNativeBrightness(camera);
    final results = StreamIterator(task.results);
    cameras.submit(columns(0, 255));
    expect(await results.moveNext(), isTrue);
    expect(results.current, 0);

    setStep(task, 1);
    cameras.submit(columns(0, 255));
    expect(await results.moveNext(), isTrue);
    expect(results.current, 0.5);

    expect(() => task.send('text'), throwsArgumentError);
    await task.cancel();
    // Nobody is there any more.
    setStep(task, 2);
  });

  test('reports what it cannot do', () async {
    final task = addNativeBrightness(camera);
    final errors = <Object>[];
    final seen = task.results.handleError(errors.add).drain<void>();
    setStep(task, -1);
    while (errors.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(errors.single, isA<ZxNativeException>());
    expect('${errors.single}', contains('the step is a positive int32_t'));
    await task.cancel();
    await seen;
  });

  test('takes green for brightness in RGBA', () async {
    final task = addNativeBrightness(camera);
    final results = StreamIterator(task.results);
    final frame = columns(0, 0, format: ZxPixelFormat.rgba);
    // Red and blue do not count, green does; the step of 2 reads the first
    // pixel alone.
    frame.planes.first.bytes.setAll(0, [255, 51, 255, 255]);
    cameras.submit(frame);
    expect(await results.moveNext(), isTrue);
    expect(results.current, 51 / 255);
    await task.cancel();
  });

  test('gets frames as often as it is asked to', () async {
    final task = addNativeBrightness(camera, maxRate: 1);
    expect(task.maxRate, 1);
    final results = StreamIterator(task.results);
    cameras.submit(columns(10, 0));
    expect(await results.moveNext(), isTrue);
    for (var i = 0; i < 5; i++) {
      cameras.submit(columns(20, 0));
    }
    expect(task.stats.skipped, 0);
    task.maxRate = null;
    cameras.submit(columns(30, 0));
    expect(await results.moveNext(), isTrue);
    expect(results.current, 30 / 255);
    // The frame counts once the processor is done with it, which can be
    // just after its result has come.
    final watch = Stopwatch()..start();
    while (task.stats.processed < 2 && watch.elapsed.inSeconds < 5) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(task.stats.processed, 2);
  });

  test('is silent while it is off', () async {
    final task = addNativeBrightness(camera);
    final results = <double>[];
    task.results.listen(results.add);
    cameras.submit(columns(10, 0));
    while (results.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    cameras.submit(columns(20, 0));
    task.enabled = false;
    expect(task.enabled, isFalse);
    cameras.submit(columns(30, 0));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    task.enabled = true;
    cameras.submit(columns(40, 0));
    while (results.length < 2) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(results, [10 / 255, 40 / 255]);
  });

  test('ends with the camera', () async {
    final task = addNativeBrightness(camera);
    camera.dispose();
    await task.done;
    expect(() => addNativeBrightness(camera), throwsStateError);
    expect(
      () => addNativeBrightness(ZxCamera(), maxRate: 0),
      throwsArgumentError,
    );
  });
}
