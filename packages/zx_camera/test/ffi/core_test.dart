// The core as Dart sees it: its messages, isolates that take frames, and what
// is left of both when an isolate is killed. The rest is tested in C, see
// src/test.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/src/ffi/bindings.g.dart';

Pointer<zxc_camera> createCamera() =>
    zxc_camera_create(NativeApi.postCObject.cast());

/// A camera with a running session.
final class Source {
  Source({int maxFrames = 3}) : camera = createCamera() {
    session = zxc_session_create(camera);
    zxc_session_start(session, maxFrames);
  }

  final Pointer<zxc_camera> camera;
  late final Pointer<zxc_session> session;

  /// Submits a gray frame of 4 x 2 pixels.
  void submit(int value) => expect(submitTo(session, value), isTrue);

  static bool submitTo(Pointer<zxc_session> session, int value) =>
      using((arena) {
        final pixels = arena<Uint8>(8)..asTypedList(8).fillRange(0, 8, value);
        final frame = arena<zxc_frame>();
        frame.ref
          ..format = ZXC_FORMAT_GRAY
          ..width = 4
          ..height = 2
          ..full_range = 1
          ..plane_count = 1;
        frame.ref.planes[0]
          ..data = pixels
          ..width = 4
          ..height = 2
          ..row_stride = 4
          ..pixel_stride = 1;
        return zxc_session_submit_copy(session, frame);
      });

  zxc_camera_stats stats(Arena arena) {
    final stats = arena<zxc_camera_stats>();
    zxc_camera_get_stats(camera, stats);
    return stats.ref;
  }

  int get held => using((arena) => stats(arena).held);

  void close() {
    zxc_session_end(session);
    zxc_camera_release(camera);
  }
}

/// `expect`, where there is no test: in ports and in other isolates.
void check(bool condition) {
  if (!condition) {
    throw StateError('not as expected');
  }
}

/// A port with the messages of the core as a stream.
final class Wakes {
  Wakes() {
    _port.handler = (Object? message) {
      check(message == null);
      _events.add(null);
    };
  }

  final RawReceivePort _port = RawReceivePort();
  final StreamController<void> _events = StreamController<void>();
  late final StreamIterator<void> _iterator = StreamIterator<void>(
    _events.stream,
  );

  int get nativePort => _port.sendPort.nativePort;

  Future<void> next() async => check(await _iterator.moveNext());

  Future<void> close() async {
    _port.close();
    await _iterator.cancel();
  }
}

Future<void> until(bool Function() condition) async {
  while (!condition()) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
}

/// Keeps a frame task attached for as long as the isolate lives.
final class Attachment implements Finalizable {
  Attachment(Pointer<zxc_task> task, int port) {
    // First: nothing is left behind wherever the isolate is killed.
    _finalizer.attach(this, task.cast());
    attached = zxc_task_attach(task, port);
  }

  late final bool attached;

  static final NativeFinalizer _finalizer = NativeFinalizer(
    addresses.zxc_task_detach.cast(),
  );
}

/// Takes frames and sends their first pixel, holding on to one of 99.
Future<void> takeFrames((int, SendPort) message) async {
  final (address, results) = message;
  final task = Pointer<zxc_task>.fromAddress(address);
  final wakes = Wakes();
  final attachment = Attachment(task, wakes.nativePort);
  results.send(attachment.attached ? 'ready' : 'late');
  if (!attachment.attached) {
    return wakes.close();
  }
  while (true) {
    await wakes.next();
    var frame = zxc_task_take_frame(task);
    while (frame != nullptr) {
      final value = frame.ref.planes[0].data.value;
      results.send((value, frame.ref.sequence));
      if (value == 99) {
        await Completer<void>().future;
      }
      frame = zxc_task_finish_frame(task, false)
          ? zxc_task_take_frame(task)
          : nullptr;
    }
    check(attachment.attached);
  }
}

/// Makes a camera of its own, and waits to be killed.
void ownCamera(SendPort results) {
  final camera = createCamera();
  final finalizer = NativeFinalizer(addresses.zxc_camera_release.cast());
  final owner = _Owner();
  finalizer.attach(owner, camera.cast());
  // Keeps the isolate, and with it the owner.
  RawReceivePort().handler = (_) => owner.hashCode;
  results.send(camera.address);
}

final class _Owner implements Finalizable {}

void main() {
  test('the clock runs', () async {
    final before = zxc_now();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(zxc_now() - before, greaterThanOrEqualTo(19000000));
  });

  test('images come to the isolate that asked for them', () async {
    final source = Source();
    final wakes = Wakes();
    final task = zxc_task_create(source.camera, wakes.nativePort);
    using((arena) {
      final options = arena<zxc_image_options>();
      options.ref
        ..format = ZXC_FORMAT_RGBA
        ..right = 1
        ..bottom = 1;
      expect(zxc_task_run_images(task, options), ZXC_OK);
    });
    for (var i = 0; i < 3; i++) {
      source.submit(100 + i);
      await wakes.next();
      using((arena) {
        final result = arena<zxc_result>();
        expect(zxc_task_take_result(task, result), ZXC_TOOK_RESULT);
        final Uint8List bytes = result.ref.data.asTypedList(
          result.ref.size,
          finalizer: addresses.zxc_free.cast(),
        );
        expect(bytes, hasLength(4 * 2 * 4));
        expect(bytes.sublist(0, 4), [100 + i, 100 + i, 100 + i, 255]);
        expect(result.ref.width, 4);
        expect(result.ref.height, 2);
        expect(result.ref.sequence, i);
        expect(zxc_task_take_result(task, result), ZXC_TOOK_NOTHING);
      });
    }
    zxc_task_cancel(task);
    await wakes.next();
    using((arena) {
      expect(zxc_task_take_result(task, arena()), ZXC_TOOK_END);
      final stats = source.stats(arena);
      expect(stats.delivered, 3);
      expect(stats.lost, 0);
      expect(stats.held, 0);
    });
    zxc_task_release(task);
    source.close();
    await wakes.close();
  });

  test('an isolate takes frames, until it is killed with one', () async {
    final source = Source();
    final wakes = Wakes();
    final task = zxc_task_create(source.camera, wakes.nativePort);
    final results = ReceivePort();
    final exit = ReceivePort();
    final messages = StreamIterator<Object?>(results);
    zxc_task_expect_isolate(task);
    final isolate = await Isolate.spawn(takeFrames, (
      task.address,
      results.sendPort,
    ), onExit: exit.sendPort);
    Future<Object?> message() async {
      expect(await messages.moveNext(), isTrue);
      return messages.current;
    }

    expect(await message(), 'ready');
    for (var i = 0; i < 5; i++) {
      source.submit(i);
      expect(await message(), (i, i));
    }
    await until(() => source.held == 0);

    source.submit(99);
    expect(await message(), (99, 5));
    source
      ..submit(1)
      ..submit(2);
    expect(source.held, 2);
    isolate.kill(priority: Isolate.immediate);
    await exit.first;
    await until(() => source.held == 0);
    // Whoever started it lets go of the task as well, for it may have been
    // killed before it could: only the first one counts.
    zxc_task_detach(task);

    // The task has ended, and no frame is kept for it.
    source.submit(3);
    expect(source.held, 0);
    using((arena) {
      expect(zxc_task_take_result(task, arena()), ZXC_TOOK_END);
      final stats = arena<zxc_task_stats>();
      zxc_task_get_stats(task, stats);
      expect(stats.ref.processed, 5);
      expect(stats.ref.skipped, 1);
    });
    zxc_task_release(task);
    source.close();
    await messages.cancel();
    await wakes.close();
  });

  test('an isolate may start when the task has gone', () async {
    final source = Source();
    final task = zxc_task_create(source.camera, 0);
    final results = ReceivePort();
    final exit = ReceivePort();
    zxc_task_expect_isolate(task);
    zxc_task_release(task);
    source.close();
    await Isolate.spawn(takeFrames, (
      task.address,
      results.sendPort,
    ), onExit: exit.sendPort);
    expect(await results.first, 'late');
    await exit.first;
  });

  test('a camera goes with its isolate, its session stays safe', () async {
    final results = ReceivePort();
    final exit = ReceivePort();
    final isolate = await Isolate.spawn(
      ownCamera,
      results.sendPort,
      onExit: exit.sendPort,
    );
    final camera = Pointer<zxc_camera>.fromAddress(await results.first as int);
    final session = zxc_session_create(camera);
    zxc_session_start(session, 2);
    expect(Source.submitTo(session, 1), isTrue);
    isolate.kill(priority: Isolate.immediate);
    await exit.first;
    // Tells the platform that the camera was disposed of.
    expect(Source.submitTo(session, 1), isFalse);
    zxc_session_end(session);
  });

  test('a message to an isolate that is gone does nothing', () async {
    final source = Source();
    final wakes = Wakes();
    final task = zxc_task_create(source.camera, wakes.nativePort);
    await wakes.close();
    using((arena) {
      final options = arena<zxc_image_options>();
      options.ref
        ..format = ZXC_FORMAT_GRAY
        ..right = 1
        ..bottom = 1;
      expect(zxc_task_run_images(task, options), ZXC_OK);
    });
    source.submit(1);
    await until(() => source.held == 0);
    zxc_task_release(task);
    source.close();
  });
}
