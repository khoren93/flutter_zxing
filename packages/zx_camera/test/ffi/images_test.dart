@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/src/camera/camera.dart';
import 'package:zx_camera/src/core/core.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';

import '../support/frames.dart';

/// The thread of a platform that submits frames for a second.
void _submit((int session, SendPort done) start) {
  final (session, done) = start;
  final frame = grayFrame(1);
  final watch = Stopwatch()..start();
  while (watch.elapsedMilliseconds < 1000) {
    submitCopy(session, frame);
    sleep(const Duration(milliseconds: 5));
  }
  done.send(null);
}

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

  test('copies of the frames', () async {
    final images = StreamIterator(camera.images());
    for (var i = 0; i < 3; i++) {
      final next = images.moveNext();
      cameras.submit(grayFrame(10 * i));
      expect(await next, isTrue);
      final image = images.current;
      expect(image.format, ZxPixelFormat.rgba);
      expect((image.width, image.height), (4, 2));
      expect(image.bytes, hasLength(32));
      expect(image.bytes.take(4), [10 * i, 10 * i, 10 * i, 255]);
      expect(image.sequence, i);
    }
    await images.cancel();
    await until(() => camera.stats.held == 0);
    expect(camera.stats.delivered, 3);
    expect(camera.stats.lost, 0);
  });

  test('of a window on the screen', () async {
    // A quarter turn: the top of the picture is the left of the frame.
    final images = StreamIterator(
      camera.images(
        format: ZxPixelFormat.gray,
        crop: const Rect.fromLTRB(0, 0.25, 0.5, 0.75),
        upright: true,
        height: 4,
      ),
    );
    final next = images.moveNext();
    final frame = patternFrame(rotation: 90);
    cameras.submit(frame);
    expect(await next, isTrue);
    final image = images.current;
    // 8 x 4 pixels of the frame, turned, half as large.
    expect((image.width, image.height), (2, 4));
    expect(
      image.geometry.rectToPicture(Offset.zero & image.geometry.size),
      within(distance: 1e-9, from: const Rect.fromLTRB(0, 0.25, 0.5, 0.75)),
    );
    expect(image.time, frame.time);
    await images.cancel();
  });

  test('nothing is done before it is listened to', () async {
    final stream = camera.images(format: ZxPixelFormat.gray);
    cameras.submit(grayFrame(1));
    expect(camera.stats.held, 0);
    expect(cameras.makesFrames, isFalse);
    final subscription = stream.listen((_) {});
    expect(cameras.makesFrames, isTrue);
    await subscription.cancel();
    cameras.submit(grayFrame(2));
    expect(camera.stats.held, 0);
  });

  // As `await for` with a body that waits does.
  test('a listener that stops at each image gets the newest frame', () async {
    final values = <int>[];
    late final StreamSubscription<ZxImage> subscription;
    subscription = camera.images(format: ZxPixelFormat.gray).listen((image) {
      values.add(image.bytes.first);
      subscription.pause();
    });
    cameras.submit(grayFrame(1));
    await until(() => values.length == 1);
    cameras
      ..submit(grayFrame(2))
      ..submit(grayFrame(3));
    await aWhile();
    // No image is made of the frame that waits, and the camera goes on.
    expect(values, [1]);
    expect(camera.stats.held, 1);
    expect(cameras.makesFrames, isTrue);
    subscription.resume();
    await until(() => values.length == 2);
    expect(values, [1, 3]);
    expect(camera.stats.held, 0);
    await subscription.cancel();
  });

  test('a listener that stops between images gets no old one', () async {
    final values = <int>[];
    final subscription = camera
        .images(format: ZxPixelFormat.gray)
        .listen((image) => values.add(image.bytes.first));
    cameras.submit(grayFrame(1));
    await until(() => values.length == 1);
    // It has asked for the next image by now.
    await aWhile();
    subscription.pause();
    cameras.submit(grayFrame(2));
    await aWhile();
    subscription.resume();
    await aWhile();
    expect(values, [1]);
    cameras.submit(grayFrame(3));
    await until(() => values.length == 2);
    expect(values, [1, 3]);
    await subscription.cancel();
  });

  test('a listener that stays away asks for no frames', () async {
    final values = <int>[];
    final subscription = camera
        .images(format: ZxPixelFormat.gray)
        .listen((image) => values.add(image.bytes.first));
    subscription.pause();
    expect(cameras.makesFrames, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(cameras.makesFrames, isFalse);
    cameras.submit(grayFrame(1));
    expect(camera.stats.held, 0);
    subscription.resume();
    expect(cameras.makesFrames, isTrue);
    cameras.submit(grayFrame(2));
    await until(() => values.length == 1);
    expect(values, [2]);
    await subscription.cancel();
  });

  test(
    'a listener that stopped can cancel, and ends with the camera',
    () async {
      final subscription = camera.images().listen((_) {})..pause();
      await subscription.cancel();
      expect(cameras.makesFrames, isFalse);

      var isDone = false;
      camera.images().listen((_) {}, onDone: () => isDone = true)
        ..pause()
        ..resume()
        ..pause();
      camera.dispose();
      await aWhile();
      // A stream that is paused keeps its end until it is listened to again.
      expect(isDone, isFalse);
      expect(cameras.makesFrames, isFalse);
    },
  );

  test('for one listener', () async {
    final stream = camera.images();
    final subscription = stream.listen((_) {});
    expect(() => stream.listen((_) {}), throwsStateError);
    await subscription.cancel();
  });

  test('as often as asked for', () async {
    final values = <int>[];
    final subscription = camera
        .images(format: ZxPixelFormat.gray, maxRate: 0.1)
        .listen((image) => values.add(image.bytes.first));
    for (var i = 0; i < 5; i++) {
      cameras.submit(grayFrame(i));
      await aWhile();
    }
    expect(values, [0]);
    await subscription.cancel();
  });

  test('leave others their turn when they come fast', () async {
    final session = cameraCore(camera).createSession();
    startSession(session);
    final done = ReceivePort();
    await Isolate.spawn(_submit, (session, done.sendPort));
    final images = camera.images(format: ZxPixelFormat.gray).listen((_) {
      // Slower than they come.
      sleep(const Duration(milliseconds: 20));
    });
    var turns = 0;
    final timer = Timer.periodic(
      const Duration(milliseconds: 1),
      (_) => turns++,
    );
    await done.first;
    timer.cancel();
    await images.cancel();
    endSession(session);
    expect(turns, greaterThan(5));
  });

  test('end with the camera', () async {
    final images = camera.images();
    final late = camera.images();
    final ended = images.drain<void>();
    camera.dispose();
    await ended;
    await expectLater(
      late,
      emitsInOrder([emitsError(isStateError), emitsDone]),
    );
  });

  test('stay when the camera closes', () async {
    final images = StreamIterator(camera.images(format: ZxPixelFormat.gray));
    final next = images.moveNext();
    await camera.close();
    cameras.submit(grayFrame(1));
    await camera.open();
    cameras.submit(grayFrame(2));
    expect(await next, isTrue);
    expect(images.current.bytes.first, 2);
    await images.cancel();
  });

  test('are refused', () {
    expect(
      () => camera.images(format: ZxPixelFormat.yuv420),
      throwsArgumentError,
    );
    expect(() => camera.images(width: 0), throwsA(isA<RangeError>()));
    expect(() => camera.images(height: 20000), throwsA(isA<RangeError>()));
    expect(() => camera.images(maxRate: 0), throwsArgumentError);
    expect(() => camera.images(maxRate: double.nan), throwsArgumentError);
    for (final crop in [
      const Rect.fromLTRB(1, 0, 2, 1),
      const Rect.fromLTRB(0.5, 0.5, 0.5, 1),
      const Rect.fromLTRB(double.nan, 0, 1, 1),
      Rect.largest.shift(const Offset(double.infinity, 0)),
    ]) {
      expect(() => camera.images(crop: crop), throwsArgumentError);
    }
  });
}
