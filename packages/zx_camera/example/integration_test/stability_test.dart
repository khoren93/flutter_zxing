// How the camera holds out: memory over many openings, a long run with tasks
// that come and go, an app that leaves and comes back, a user who says no.
//
//   make stability DEVICE=<device>
//
// tool/stability.py runs it. A test asks the script, in a line that begins with
// ZXSTABILITY, to do to the device what a user would, or to measure the app
// from outside; ZXRESULT lines are what it found. Each test runs only with its
// define: CYCLES=100, SOAK=600 (seconds), LEAVES=10, PERMISSION=true,
// HIDDEN=150 (seconds), EXIT=true. RESOLUTION=640x480 sets the resolution of
// the long run.
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zx_camera/zx_camera.dart';
import 'package:zx_camera_example/native_brightness.dart';
import 'package:zx_camera_example/src/diagnostics.dart' show screen;
import 'package:zx_camera_example/src/system.dart';

const _cycles = int.fromEnvironment('CYCLES');
const _soak = int.fromEnvironment('SOAK');
const _leaves = int.fromEnvironment('LEAVES');
const _permission = bool.fromEnvironment('PERMISSION');
const _hidden = int.fromEnvironment('HIDDEN');
const _exit = bool.fromEnvironment('EXIT');

/// The resolution of the long run, as RESOLUTION=640x480: for a camera that
/// gives 30 frames a second only below Full HD.
const _resolution = String.fromEnvironment('RESOLUTION');

ZxCameraConfig _soakConfig() {
  if (_resolution.isEmpty) return const ZxCameraConfig();
  final [width, height] = _resolution.split('x').map(int.parse).toList();
  return ZxCameraConfig(resolution: ZxCameraResolution(width, height));
}

/// The most memory a test may add, in MB. A frame that is not given back at
/// every opening adds 3 MB each time; the memory of a debug build moves by
/// less than this on its own.
const _mostGrowth = 40.0;

int _width(ZxFrame frame) => frame.width;

Future<void> _wait(int milliseconds) =>
    Future.delayed(Duration(milliseconds: milliseconds));

/// Asks tool/stability.py for something.
void _ask(String what) => debugPrint('ZXSTABILITY $what');

void _tell(String what) => debugPrint('ZXRESULT $what');

Future<void> _until(bool Function() test, int seconds, String what) async {
  final watch = Stopwatch()..start();
  while (!test()) {
    if (watch.elapsed.inSeconds >= seconds) {
      fail('$what: not in $seconds s');
    }
    await _wait(50);
  }
}

/// The memory of the app in MB, after it has let go of what it does not need.
/// The script measures it from outside meanwhile.
Future<double> _memory(String label) async {
  await screen.invokeMethod<void>('trim').catchError((_) {});
  trimMemory();
  await _wait(1000);
  _ask('memory $label');
  await _wait(6000);
  return ProcessInfo.currentRss / (1024 * 1024);
}

Matcher _throwsCamera(ZxCameraErrorCode code) => throwsA(
  isA<ZxCameraException>().having((error) => error.code, 'code', code),
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Not on a Mac, which has no such call.
  setUpAll(() => screen.invokeMethod<void>('keepOn', true).catchError((_) {}));

  void live(String name, bool run, Future<void> Function() body) => testWidgets(
    name,
    skip: !run,
    timeout: Timeout.none,
    (tester) => tester.runAsync(body),
  );

  live('memory stays over $_cycles openings', _cycles > 0, () async {
    // A camera with all there is, from nothing to nothing.
    Future<int> cycle(int number) async {
      final watch = Stopwatch()..start();
      final camera = ZxCamera();
      try {
        final first = addNativeBrightness(camera).results.first;
        final all = number % 10 == 0;
        final isolate = all ? camera.process(_width).results.first : null;
        final image = all ? camera.images(width: 64).first : null;
        await camera.open();
        const patience = Duration(seconds: 10);
        await first.timeout(patience);
        await isolate?.timeout(patience);
        await image?.timeout(patience);
      } finally {
        await camera.close();
        camera.dispose();
      }
      return watch.elapsedMilliseconds;
    }

    // Memory after every hundred: what the first ones add is what a camera
    // needs once, what the later ones add is lost.
    const warm = 10;
    const block = 100;
    final times = <int>[];
    for (var i = 0; i < warm; i++) {
      await cycle(i);
    }
    final memory = [await _memory('cycles-0')];
    for (var done = 1; done <= _cycles; done++) {
      times.add(await cycle(warm + done - 1));
      if (done % block == 0 || done == _cycles) {
        memory.add(await _memory('cycles-$done'));
      }
    }
    times.sort();
    _tell(
      'cycles $_cycles: memory '
      '${memory.map((value) => value.toStringAsFixed(1)).join(' -> ')} MB, '
      'a cycle ${times[times.length ~/ 2]} ms (${times.first}-${times.last})',
    );
    expect(memory.last - memory.first, lessThan(_mostGrowth));
  });

  live('runs $_soak s while tasks come and go', _soak > 0, () async {
    final camera = ZxCamera(_soakConfig());
    addTearDown(camera.dispose);
    var results = 0;
    addNativeBrightness(camera).results.listen((_) => results++);
    await camera.open();
    ZxFrameTask<int>? isolate;
    StreamSubscription<ZxImage>? images;
    final watch = Stopwatch()..start();
    // Of the last second, every 10 s: measuring the memory from outside may
    // hold the app for a while, which a count of frames would take for a gap.
    var rates = <double>[];
    double? early;
    var memory = 0.0;
    for (var second = 10; second <= _soak; second += 10) {
      await _wait(second * 1000 - watch.elapsedMilliseconds);
      rates.add(camera.stats.frameRate);
      // A task comes or goes: the camera turns its frames on and off around
      // the native one that is always there.
      switch ((second ~/ 10) % 4) {
        case 0:
          isolate = camera.process(_width)..results.listen((_) {});
        case 1:
          images = camera.images(width: 320).listen((_) {});
        case 2:
          await isolate?.cancel();
        case 3:
          await images?.cancel();
      }
      if (second % 60 == 0 || second == _soak) {
        final stats = camera.stats;
        rates.sort();
        final rate = rates[rates.length ~/ 2];
        memory = await _memory('soak-$second');
        early ??= memory;
        _tell(
          'soak $second s: ${rate.toStringAsFixed(1)} frames/s (least '
          '${rates.first.toStringAsFixed(1)}), lost ${stats.lost} of '
          '${stats.delivered}, results $results, memory '
          '${memory.toStringAsFixed(1)} MB',
        );
        expect(camera.value.status, ZxCameraStatus.running);
        expect(rate, greaterThan(27));
        expect(stats.lost, lessThan(stats.delivered ~/ 100 + 1));
        rates = [];
      }
    }
    await images?.cancel();
    await camera.close();
    expect(memory - early!, lessThan(_mostGrowth));
  });

  live('leaves and comes back $_leaves times', _leaves > 0, () async {
    final camera = ZxCamera();
    addTearDown(camera.dispose);
    addNativeBrightness(camera);
    await camera.open();
    for (var i = 0; i < _leaves; i++) {
      // The home screen, or the camera of the system, which takes ours.
      final where = i.isEven ? 'home' : 'camera';
      final seen = <ZxCameraInterruption>{};
      void look() {
        if (camera.value.interruption case final interruption?) {
          seen.add(interruption);
        }
      }

      camera.addListener(look);
      final watch = Stopwatch()..start();
      _ask('leave $where');
      await _until(() => seen.isNotEmpty, 30, 'interrupted, $where');
      await _until(() => camera.value.isRunning, 60, 'running again, $where');
      camera.removeListener(look);
      final delivered = camera.stats.delivered;
      await _until(
        () => camera.stats.delivered >= delivered + 15,
        10,
        'frames again, $where',
      );
      _tell(
        'leave $where: ${seen.map((i) => i.name).join(', ')}, back with '
        'frames after ${watch.elapsedMilliseconds} ms',
      );
      await _wait(1000);
    }
  });

  live(
    'the user says no twice, then yes in the settings',
    _permission,
    () async {
      final camera = ZxCamera();
      addTearDown(camera.dispose);
      expect(await ZxCamera.checkPermission(), ZxCameraPermission.denied);

      // The question is closed without an answer, which is not a no: the system
      // asks again, as often as it is closed.
      _ask('answer dismiss');
      expect(await ZxCamera.requestPermission(), ZxCameraPermission.denied);

      // The first no: the system would ask again.
      _ask('answer deny');
      await expectLater(
        camera.open(),
        _throwsCamera(ZxCameraErrorCode.permissionDenied),
      );
      expect(camera.value.status, ZxCameraStatus.failed);
      expect(await ZxCamera.checkPermission(), ZxCameraPermission.denied);

      // The second: it does not ask any more.
      _ask('answer deny');
      expect(await ZxCamera.requestPermission(), ZxCameraPermission.blocked);
      final watch = Stopwatch()..start();
      await expectLater(
        camera.open(),
        _throwsCamera(ZxCameraErrorCode.permissionDenied),
      );
      _tell(
        'permission: blocked, open fails in ${watch.elapsedMilliseconds} ms',
      );

      // Yes, in the settings.
      _ask('settings');
      await ZxCamera.openSettings();
      var allowed = false;
      await _until(
        () {
          unawaited(
            ZxCamera.checkPermission().then(
              (permission) =>
                  allowed = permission == ZxCameraPermission.granted,
            ),
          );
          return allowed;
        },
        60,
        'allowed in the settings',
      );
      final first = addNativeBrightness(camera).results.first;
      await camera.open();
      expect(
        camera.value.status,
        anyOf(ZxCameraStatus.running, ZxCameraStatus.interrupted),
      );
      await _until(() => camera.value.isRunning, 30, 'running after yes');
      await first.timeout(const Duration(seconds: 10));
      _tell('permission: allowed in the settings, camera runs');
    },
  );

  live('keeps its frames for $_hidden s while hidden', _hidden > 0, () async {
    final camera = ZxCamera();
    addTearDown(camera.dispose);
    addNativeBrightness(camera);
    await camera.open();
    await _wait(5000);
    // A computer does not stop the camera of an app that nobody sees, but a Mac
    // slows such an app down after most of a minute.
    await screen.invokeMethod<void>('hide');
    addTearDown(() => screen.invokeMethod<void>('show'));
    final rates = <double>[];
    final watch = Stopwatch()..start();
    for (var second = 10; second <= _hidden; second += 10) {
      await _wait(second * 1000 - watch.elapsedMilliseconds);
      rates.add(camera.stats.frameRate);
    }
    _tell(
      'hidden $_hidden s: frames/s '
      '${rates.map((rate) => rate.toStringAsFixed(1)).join(' ')}',
    );
    expect(camera.value.status, ZxCameraStatus.running);
    final late = rates.sublist(rates.length ~/ 2)..sort();
    expect(late[late.length ~/ 2], greaterThan(27));
  });

  // The last one: the app is gone after it, and the script looks whether
  // anything of the camera crashed it on its way out.
  testWidgets(
    'leaves nothing behind that crashes when the app exits',
    skip: !_exit,
    timeout: Timeout.none,
    (tester) async {
      final camera = ZxCamera();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ZxCameraPreview(camera),
        ),
      );
      await tester.runAsync(() async {
        await camera.open();
        // The camera draws on the texture of the preview by now.
        await _wait(3000);
        _ask('exit');
        await _wait(1000);
        await SystemNavigator.pop();
        await _wait(60000);
      });
    },
  );
}
