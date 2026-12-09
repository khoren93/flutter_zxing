@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';

import '../support/frames.dart';

int _first(ZxFrame frame) => frame.planes.first.bytes.first;

/// The value of a frame; it fails with 13, has nothing to say about 0, and its
/// result cannot be sent with 14.
Object? _picky(ZxFrame frame) => switch (_first(frame)) {
  0 => null,
  13 => throw const FormatException('unlucky'),
  14 => ReceivePort(),
  final value => value,
};

Uint8List _bytes(ZxFrame frame) => frame.planes.first.bytes;

final class _Reuse extends ZxFrameProcessor<Uint8List> {
  final Uint8List _buffer = Uint8List(1);

  @override
  Uint8List process(ZxFrame frame) => _buffer..first = _first(frame);
}

/// Returns the messages since the frame before.
final class _Echo extends ZxFrameProcessor<List<int>> {
  List<int> _received = [];

  @override
  void receive(Object? message) => _received.addAll(message! as List<int>);

  @override
  List<int> process(ZxFrame frame) {
    final received = _received;
    _received = [];
    return received;
  }
}

/// Says what happens to it.
final class _Reporter extends ZxFrameProcessor<String> {
  _Reporter(this._log);

  final SendPort _log;
  String _name = 'no name';

  @override
  Future<void> start() async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    _log.send('start');
  }

  @override
  Future<String> process(ZxFrame frame) async {
    final before = _first(frame);
    if (before == 50) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    } else if (before == 51) {
      sleep(const Duration(milliseconds: 100));
    }
    return '$_name ${before == _first(frame) ? before : 'changed'}';
  }

  @override
  void receive(Object? message) {
    if (message == 'fail') {
      throw const FormatException('receive');
    }
    _name = message! as String;
  }

  @override
  void stop() {
    _log.send('stop');
    if (_name == 'bad') {
      throw const FormatException('stop');
    }
  }
}

// Closures that hold nothing but this: they are sent to another isolate.

_Reporter Function() _reporter(SendPort log) =>
    () => _Reporter(log);

int Function(ZxFrame) _add(int offset) =>
    (frame) => _first(frame) + offset;

/// Goes wrong in many ways.
final class _Bad extends ZxFrameProcessor<int> {
  _Bad({this.inStart = false, this.loops = false});

  final bool inStart;
  final bool loops;
  ZxFrame? _kept;
  ZxFrame? _keptPart;
  ZxPlane? _keptPlane;

  @override
  void start() {
    if (inStart) {
      throw const FormatException('start');
    }
  }

  @override
  FutureOr<int?> process(ZxFrame frame) {
    switch (_first(frame)) {
      case 1:
        // Not awaited.
        unawaited(Future.error(const FormatException('lost')));
        return 1;
      case 2:
        _kept = frame;
        _keptPart = frame.crop(const Rect.fromLTWH(0, 0, 2, 2));
        _keptPlane = frame.planes.first;
        return 2;
      case 3:
        for (final use in [
          () => _kept!.planes,
          () => _kept!.crop(const Rect.fromLTWH(0, 0, 2, 2)),
          () => _kept!.convert(ZxPixelFormat.gray),
          () => _keptPart!.planes,
          () => _keptPlane!.bytes,
        ]) {
          try {
            use();
            return 0;
          } on StateError {
            // As it should be.
          }
        }
        return 3;
      case 4:
        while (loops) {}
        return Completer<int>().future;
      case 6:
        sleep(const Duration(milliseconds: 200));
        return 6;
    }
    return null;
  }
}

/// Kills its own isolate, as a hot restart kills every isolate but the app's.
int? _killed(ZxFrame frame) {
  Isolate.current.kill(priority: Isolate.immediate);
  return null;
}

/// Runs a camera that nobody closes, until the isolate is killed.
Future<void> _runCamera(SendPort log) async {
  final camera = ZxCamera();
  final task = camera.addProcessor(_reporter(log));
  // Keeps the isolate, and with it the camera and the task.
  ReceivePort().listen((_) => log.send('$camera $task'));
}

/// Runs a camera and is gone before its processor has started.
void _runCameraAndGo(SendPort log) {
  ZxCamera().addProcessor(_reporter(log));
  Isolate.current.kill(priority: Isolate.immediate);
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
  tearDown(() async {
    camera.dispose();
    cameras.uninstall();
  });

  /// Submits a frame of [value] and returns its result.
  Future<T> first<T extends Object>(ZxFrameTask<T> task, int value) async {
    await task.started;
    final result = task.results.first;
    cameras.submit(grayFrame(value));
    final first = await result;
    // This is still the event of the result.
    await pumpEventQueue();
    return first;
  }

  /// What comes, errors included.
  List<Object> listenTo(ZxFrameTask<Object> task) {
    final events = <Object>[];
    task.results.listen(events.add, onError: (Object e) => events.add(e));
    return events;
  }

  /// Submits frames, for which no event is handled here.
  void submitAll(ZxFrameTask<Object> task, List<int> values) {
    for (final value in values) {
      final processed = task.stats.processed;
      cameras.submit(grayFrame(value));
      final watch = Stopwatch()..start();
      while (task.stats.processed == processed &&
          watch.elapsedMilliseconds < 1000) {}
    }
  }

  test('processes frames', () async {
    final task = camera.process(_first);
    expect(await first(task, 7), 7);
    final events = listenTo(task);
    for (final value in [1, 2, 3]) {
      cameras.submit(grayFrame(value));
      await until(() => events.length == value);
    }
    expect(events, [1, 2, 3]);
    expect(camera.stats.lost, 0);
    await task.cancel();
    await task.done;
    expect(task.stats.processed, 4);
    expect(task.stats.failed, 0);
    expect(task.stats.resultsLost, 0);
    // They work when it has ended.
    task
      ..enabled = false
      ..maxRate = 3
      ..send(1);
    await task.cancel();
  });

  test('a closure takes what it needs along', () async {
    final offset = DateTime.now().millisecond;
    final task = camera.process(_add(offset));
    expect(await first(task, 7), 7 + offset);
  });

  test('a closure that cannot be sent ends the task', () async {
    final port = ReceivePort();
    final task = camera.process((frame) => port.hashCode);
    await expectLater(task.done, throwsArgumentError);
    await task.started;
    await expectLater(task.results, emitsDone);
    port.close();
  });

  test('errors, nothing, and what cannot be sent', () async {
    final task = camera.process(_picky);
    await first(task, 7);
    final events = listenTo(task);
    for (final (i, value) in [13, 1, 14, 2].indexed) {
      cameras.submit(grayFrame(value));
      await until(() => events.length == i + 1);
    }
    expect(events, [
      isA<FormatException>().having((e) => e.message, 'message', 'unlucky'),
      1,
      isA<RemoteError>().having((e) => '$e', 'text', contains('unsendable')),
      2,
    ]);
    cameras.submit(grayFrame(0));
    await until(() => task.stats.processed == 6);
    await aWhile();
    expect(events, hasLength(4));
    expect(task.stats.failed, 1);
  });

  test('starts, takes messages, and stops', () async {
    final port = ReceivePort();
    final log = <Object?>[];
    port.listen(log.add);
    final task = camera.addProcessor(_reporter(port.sendPort));
    // Before it is ready.
    task.send('early');
    expect(await first(task, 7), 'early 7');
    expect(log, ['start']);

    final events = listenTo(task);
    task.send('second');
    // A message comes between two frames, but not before a frame submitted
    // after it: the two come by different ports. Frames until it is there.
    var value = 8;
    for (; ; value++) {
      cameras.submit(grayFrame(value));
      await until(() => events.isNotEmpty);
      final event = events.removeLast();
      if (event == 'second $value') break;
      expect(event, 'early $value');
    }
    task.send('fail');
    await until(() => events.length == 1);
    cameras.submit(grayFrame(value + 1));
    await until(() => events.length == 2);
    expect(events, [
      isA<FormatException>().having((e) => e.message, 'message', 'receive'),
      'second ${value + 1}',
    ]);
    expect(() => task.send(port), throwsArgumentError);

    final cancelled = task.cancel();
    expect(log, ['start']);
    await cancelled;
    await pumpEventQueue();
    expect(log, ['start', 'stop']);
    port.close();
  });

  test('what cannot be sent before it is ready is refused at once', () async {
    final port = ReceivePort();
    final task = camera.addProcessor(_reporter(port.sendPort));
    expect(() => task.send(port), throwsArgumentError);
    task.send('after it');
    expect(await first(task, 7), 'after it 7');
    port.close();
  });

  test('messages are sent as they are, also before it is ready', () async {
    final task = camera.addProcessor(_Echo.new);
    final message = [1];
    task.send(message);
    message.first = 2;
    expect(await first(task, 7), [1]);
    task.send(message);
    message.first = 3;
    expect(await first(task, 8), [2]);
  });

  test('messages come in order', () async {
    final task = camera.addProcessor(_Echo.new);
    for (var i = 0; i < 50; i++) {
      task.send([i]);
      // Some before it is ready, some while it becomes so, some after.
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    expect(await first(task, 7), [for (var i = 0; i < 50; i++) i]);
  });

  test('messages come in order, when it becomes ready meanwhile', () async {
    final task = camera.addProcessor(_Echo.new);
    Timer(const Duration(milliseconds: 200), () => task.send([2]));
    // It becomes ready, then the time is up. Both are handled after this.
    sleep(const Duration(milliseconds: 400));
    task.send([1]);
    await aWhile();
    expect(await first(task, 7), [1, 2]);
  });

  test('a message comes before a frame that waits', () async {
    final port = ReceivePort();
    final task = camera.addProcessor(_reporter(port.sendPort));
    await first(task, 7);
    final events = listenTo(task);
    for (final (i, value) in [50, 51].indexed) {
      cameras.submit(grayFrame(value));
      await aWhile();
      task.send('$i');
      cameras.submit(grayFrame(8));
      await until(() => events.length == 2 * i + 2);
    }
    expect(events, ['no name 50', '0 8', '0 51', '1 8']);
    port.close();
  });

  test('waits for the frame in work when it is cancelled', () async {
    final port = ReceivePort();
    final log = <Object?>[];
    port.listen(log.add);
    final task = camera.addProcessor(_reporter(port.sendPort));
    await first(task, 7);
    final events = listenTo(task);
    cameras.submit(grayFrame(50));
    await aWhile();
    expect(camera.stats.held, 1);
    task.send('bad');
    final cancelled = task.cancel();
    task.send('too late');
    await cancelled;
    // The message before it has been received, the one after it has not.
    expect(events, ['no name 50', isA<FormatException>()]);
    expect(log, ['start', 'stop']);
    expect(camera.stats.held, 0);
    port.close();
  });

  test('an error of stop is told', () async {
    final port = ReceivePort();
    final task = camera.addProcessor(_reporter(port.sendPort));
    await first(task, 7);
    final events = listenTo(task);
    task.send('bad');
    await task.cancel();
    expect(events, [isA<FormatException>()]);
    port.close();
  });

  test('cancelled at once', () async {
    final port = ReceivePort();
    final log = <Object?>[];
    port.listen(log.add);
    final task = camera.addProcessor(_reporter(port.sendPort));
    await task.cancel();
    await task.started;
    await pumpEventQueue();
    expect(log, ['start', 'stop']);
    port.close();
  });

  test('an error of start ends the task', () async {
    final task = camera.addProcessor(() => _Bad(inStart: true));
    await task.started;
    await expectLater(
      task.done,
      throwsA(
        isA<FormatException>().having((e) => e.message, 'message', 'start'),
      ),
    );
    cameras.submit(grayFrame(1));
    expect(camera.stats.held, 0);
    await task.cancel();
  });

  test('an error nobody caught is told', () async {
    final task = camera.addProcessor(_Bad.new);
    await first(task, 6);
    final events = listenTo(task);
    cameras.submit(grayFrame(1));
    await until(() => events.length == 2);
    expect(
      events,
      unorderedEquals([
        1,
        isA<FormatException>().having((e) => e.message, 'message', 'lost'),
      ]),
    );
    cameras.submit(grayFrame(1));
    await until(() => events.length == 4);
  });

  test('its isolate killed from outside ends it quietly', () async {
    final task = camera.process(_killed);
    await task.started;
    cameras.submit(grayFrame(1));
    await expectLater(task.results, emitsDone);
    // Nobody waits for `done`: its error is not reported as unhandled, which
    // would fail this test.
    await pumpEventQueue();
    expect(camera.stats.held, 0);
    await expectLater(task.done, throwsStateError);
  });

  test('a frame is not valid when it has been processed', () async {
    final task = camera.addProcessor(_Bad.new);
    await first(task, 6);
    final events = listenTo(task);
    cameras.submit(grayFrame(2));
    await until(() => events.length == 1);
    cameras.submit(grayFrame(3));
    await until(() => events.length == 2);
    expect(events, [2, 3]);
  });

  test('a frame is kept as long as its future takes', () async {
    final task = camera.addProcessor(_Bad.new);
    await first(task, 6);
    cameras.submit(grayFrame(4));
    await until(() => camera.stats.held == 1);
    await aWhile();
    expect(camera.stats.held, 1);
    task.cancel().ignore();
  });

  test('one that does not end is killed', () async {
    final tasks = [
      camera.addProcessor(() => _Bad(loops: false)),
      camera.addProcessor(() => _Bad(loops: true)),
    ];
    for (final task in tasks) {
      await first(task, 6);
    }
    cameras.submit(grayFrame(4));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(camera.stats.held, 1);
    final watch = Stopwatch()..start();
    await Future.wait([for (final task in tasks) task.cancel()]);
    expect(watch.elapsed.inSeconds, inInclusiveRange(4, 8));
    await until(() => camera.stats.held == 0);
    for (final task in tasks) {
      await task.done;
    }
  }, timeout: const Timeout(Duration(seconds: 40)));

  test('is silent while it is off', () async {
    final task = camera.addProcessor(_Bad.new);
    await first(task, 6);
    final events = listenTo(task);
    cameras.submit(grayFrame(6));
    await aWhile();
    task.enabled = false;
    cameras.submit(grayFrame(6));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(events, isEmpty);
    task.enabled = true;
    cameras.submit(grayFrame(6));
    await until(() => events.isNotEmpty);
    await aWhile();
    expect(events, [6]);
  });

  test('gets frames as often as it is asked to', () async {
    final task = camera.process(_first, maxRate: 0.1);
    expect(task.maxRate, 0.1);
    await first(task, 1);
    expect(task.stats.processed, 1);
    expect(() => task.maxRate = 0, throwsArgumentError);
    expect(task.maxRate, 0.1);
    task.maxRate = null;
    expect(await first(task, 2), 2);
    expect(() => camera.process(_first, maxRate: -1), throwsArgumentError);
  });

  test('a slow one skips frames', () async {
    final slow = camera.addProcessor(_Bad.new);
    final fast = camera.process(_first);
    await first(slow, 6);
    await first(fast, 6);
    final before = slow.stats.skipped;
    final events = listenTo(fast);
    for (var i = 1; i <= 5; i++) {
      cameras.submit(grayFrame(6));
      await until(() => events.length == i);
    }
    expect(slow.stats.skipped - before, greaterThanOrEqualTo(3));
    expect(
      slow.stats.processingTime,
      greaterThan(const Duration(milliseconds: 100)),
    );
  });

  test('only the last results wait for a busy isolate', () async {
    final task = camera.process(_first);
    await first(task, 1);
    final events = listenTo(task);
    submitAll(task, [for (var value = 1; value <= 30; value++) value]);
    expect(events, isEmpty);
    await until(() => events.length == 9);
    expect(events, [1, for (var value = 23; value <= 30; value++) value]);
    expect(task.stats.resultsLost, 21);
    cameras.submit(grayFrame(31));
    await until(() => events.length == 10);
    expect(events.last, 31);
  });

  test('results that wait are those of their frames', () async {
    final tasks = [
      // Where the frame is in memory.
      camera.process(_bytes),
      // In a buffer that is used for every frame.
      camera.addProcessor(_Reuse.new),
    ];
    for (final task in tasks) {
      await first(task, 1);
      final events = <int>[];
      task.results.listen((bytes) => events.add(bytes.first));
      submitAll(task, [1, 2, 3, 4, 5]);
      await until(() => events.length == 5);
      expect(events, [1, 2, 3, 4, 5]);
    }
  });

  test('results that wait and cannot be sent', () async {
    final task = camera.process(_picky);
    await first(task, 7);
    final events = listenTo(task);
    submitAll(task, [1, 14, 13, 2]);
    await until(() => events.length == 4);
    expect(events, [1, isA<RemoteError>(), isA<FormatException>(), 2]);
  });

  test('results come before the end', () async {
    final task = camera.process(_first);
    await first(task, 1);
    final events = listenTo(task);
    submitAll(task, [1, 2, 3]);
    await task.cancel();
    expect(events, [1, 2, 3]);
  });

  test('nothing comes once it is off, also what has arrived', () async {
    final task = camera.process(_first);
    await first(task, 1);
    final events = listenTo(task);
    task.results.listen((value) => task.enabled = value < 2);
    submitAll(task, [1, 2, 3, 4]);
    await aWhile();
    expect(events, [1, 2]);
  });

  testWidgets('leaves no timer in a widget test', (tester) async {
    camera.process(_first);
    camera.dispose();
  });

  test('ends with the camera', () async {
    final port = ReceivePort();
    final log = <Object?>[];
    port.listen(log.add);
    final task = camera.addProcessor(_reporter(port.sendPort));
    await first(task, 7);
    camera.dispose();
    await task.done;
    await pumpEventQueue();
    expect(log, ['start', 'stop']);
    port.close();
  });

  test('stays when the camera closes and is another one', () async {
    final task = camera.process(_first);
    await first(task, 1);
    await camera.close();
    expect(cameras.running, isNull);
    await camera.configure(
      const ZxCameraConfig(selector: ZxCameraSelector.front),
    );
    await camera.open();
    expect(await first(task, 2), 2);
  });

  test('ends with the isolate of the app that went at once', () async {
    final port = ReceivePort();
    final messages = StreamIterator<Object?>(port);
    await Isolate.spawn(_runCameraAndGo, port.sendPort);
    expect(await messages.moveNext(), isTrue);
    expect(messages.current, 'start');
    expect(await messages.moveNext(), isTrue);
    expect(messages.current, 'stop');
    port.close();
  });

  test('ends with the isolate of the app', () async {
    final port = ReceivePort();
    final messages = StreamIterator<Object?>(port);
    final app = await Isolate.spawn(_runCamera, port.sendPort);
    expect(await messages.moveNext(), isTrue);
    expect(messages.current, 'start');
    app.kill(priority: Isolate.immediate);
    expect(await messages.moveNext(), isTrue);
    expect(messages.current, 'stop');
    port.close();
  });
}
