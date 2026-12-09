// The camera of the device it runs on: it has one, and the permission.
//
//   flutter test integration_test/camera_test.dart -d <device>
//
// --dart-define=CYCLES=100 opens and closes it that often, EXTERNAL=true also
// opens external cameras, such as an iPhone near a Mac.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zx_camera/zx_camera.dart';
import 'package:zx_camera_example/native_brightness.dart';

const _cycles = int.fromEnvironment('CYCLES', defaultValue: 5);

const _external = bool.fromEnvironment('EXTERNAL');

/// What a processor saw of a frame.
typedef _Seen = ({
  ZxFrameGeometry geometry,
  ZxPixelFormat format,
  ZxColorMatrix matrix,
  bool fullRange,
  Duration time,
  Duration age,
  int sequence,
});

_Seen _look(ZxFrame frame) => (
  geometry: frame.geometry,
  format: frame.format,
  matrix: frame.colorMatrix,
  fullRange: frame.fullRange,
  time: frame.time,
  age: ZxCamera.now - frame.time,
  sequence: frame.sequence,
);

/// Holds a buffer of the camera for a while.
int _hold(ZxFrame frame) {
  sleep(const Duration(milliseconds: 500));
  return frame.sequence;
}

Future<void> _wait(int milliseconds) =>
    Future.delayed(Duration(milliseconds: milliseconds));

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final open = <ZxCamera>[];
  ZxCamera create([ZxCameraConfig config = const ZxCameraConfig()]) {
    final camera = ZxCamera(config);
    open.add(camera);
    return camera;
  }

  tearDown(() async {
    for (final camera in open) {
      await camera.close();
      camera.dispose();
    }
    open.clear();
  });

  void live(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(name, (tester) => tester.runAsync(() => body(tester)));

  live('devices', (_) async {
    final devices = await ZxCamera.devices();
    expect(devices, isNotEmpty);
    for (final device in devices) {
      debugPrint(
        'device ${device.id} "${device.name}" ${device.facing.name} zoom '
        '${device.minZoom}-${device.maxZoom} lenses ${device.lensZooms} torch '
        '${device.hasTorch} focus ${device.canFocus} exposure '
        '${device.minExposureOffset}-${device.maxExposureOffset}',
      );
      debugPrint('  ${device.modes.join('\n  ')}');
      expect(device.modes, isNotEmpty);
      expect(device.minZoom, lessThanOrEqualTo(1));
      expect(device.maxZoom, greaterThanOrEqualTo(1));
      expect(device.lensZooms, contains(1));
    }
    expect(await ZxCamera.devices(), devices);
  });

  for (final resolution in const [
    ZxCameraResolution.vga,
    ZxCameraResolution.hd,
    ZxCameraResolution.fullHd,
    ZxCameraResolution.uhd,
  ]) {
    live('frames, asked for $resolution', (_) async {
      final camera = create(ZxCameraConfig(resolution: resolution));
      final seen = <_Seen>[];
      camera.process(_look).results.listen(seen.add);
      await camera.open();
      expect(camera.value.status, ZxCameraStatus.running);
      await _wait(3000);
      final ages = [for (final s in seen) s.age.inMicroseconds]..sort();
      debugPrint(
        '$resolution: ${seen.length} frames, ${camera.stats.frameRate} fps, '
        'lost ${camera.stats.lost}, age p50 ${ages[ages.length ~/ 2]} us, '
        '${seen.last.geometry} ${seen.last.format.name} '
        '${seen.last.matrix.name} full ${seen.last.fullRange}',
      );
      expect(seen.length, greaterThan(20));
      expect(seen.last.geometry, camera.value.geometry);
      expect(ages.first, greaterThanOrEqualTo(0));
      expect(ages[ages.length ~/ 2], lessThan(300000));
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i].time, greaterThan(seen[i - 1].time));
        expect(seen[i].sequence, greaterThan(seen[i - 1].sequence));
      }
    });
  }

  // A camera with an upright sensor, as the front camera of an iPhone 17,
  // gives the size asked for turned; one asked for upright is the same.
  for (final selector in const [
    ZxCameraSelector.back,
    ZxCameraSelector.front,
  ]) {
    live('the size asked for, ${selector.facing!.name}', (_) async {
      for (final resolution in const [
        ZxCameraResolution.hd,
        ZxCameraResolution.fullHd,
        ZxCameraResolution(1080, 1920),
      ]) {
        final camera = create(
          ZxCameraConfig(selector: selector, resolution: resolution),
        );
        await camera.open();
        final geometry = camera.value.geometry!;
        debugPrint(
          '${selector.facing!.name}, asked ${resolution.width}x'
          '${resolution.height}: $geometry',
        );
        expect(
          {geometry.width, geometry.height},
          {resolution.width, resolution.height},
        );
        await camera.close();
      }
    });
  }

  live('native code, an isolate and images at once', (_) async {
    final camera = create();
    final native = <double>[];
    final images = <ZxImage>[];
    var isolate = 0;
    addNativeBrightness(camera).results.listen(native.add);
    camera.process(_look).results.listen((_) => isolate++);
    final subscription = camera
        .images(width: 64, upright: true, maxRate: 10)
        .listen(images.add);
    await camera.open();
    await _wait(3000);
    await subscription.cancel();
    debugPrint(
      'native ${native.length}, isolate $isolate, images ${images.length}, '
      'brightness ${native.last}, lost ${camera.stats.lost}',
    );
    expect(native.length, greaterThan(20));
    expect(isolate, greaterThan(20));
    expect(images.length, inInclusiveRange(5, 40));
    expect(images.last.geometry.rotation, 0);
    expect(native.last, inInclusiveRange(0, 1));
  });

  live('slow processors do not stop the camera', (_) async {
    final camera = create();
    var results = 0;
    for (var i = 0; i < 12; i++) {
      camera.process(_hold).results.listen((_) => results++);
    }
    await camera.open();
    await _wait(4000);
    debugPrint(
      'slow: ${camera.stats.frameRate} fps, held ${camera.stats.held}, lost '
      '${camera.stats.lost}, results $results',
    );
    expect(camera.stats.frameRate, greaterThan(10));
    expect(results, greaterThan(12));
  });

  live('pause and resume', (_) async {
    final camera = create();
    addNativeBrightness(camera);
    await camera.open();
    await _wait(500);
    await camera.pause();
    expect(camera.value.status, ZxCameraStatus.paused);
    final delivered = camera.stats.delivered;
    await _wait(500);
    expect(camera.stats.delivered, delivered);
    await camera.resume();
    expect(camera.value.status, ZxCameraStatus.running);
    await _wait(500);
    expect(camera.stats.delivered, greaterThan(delivered));
  });

  live('frames only for tasks, and soon for a new one', (_) async {
    final camera = create();
    await camera.open();
    await _wait(1000);
    expect(camera.stats.delivered, 0);
    for (var i = 0; i < 3; i++) {
      final watch = Stopwatch()..start();
      final task = addNativeBrightness(camera);
      await task.results.first;
      final first = watch.elapsedMilliseconds;
      await task.cancel();
      await _wait(500);
      final delivered = camera.stats.delivered;
      await _wait(1000);
      debugPrint(
        'first frame for a task after $first ms, then '
        '${camera.stats.delivered - delivered} frames without one',
      );
      expect(first, lessThan(1000));
      expect(camera.stats.delivered, delivered);
    }
    expect(camera.value.status, ZxCameraStatus.running);
  });

  live('a second camera takes over, and gives back', (_) async {
    final first = create();
    final second = create();
    await first.open();
    await second.open();
    expect(second.value.status, ZxCameraStatus.running);
    expect(first.value.interruption, ZxCameraInterruption.otherCamera);
    await second.close();
    await _wait(3000);
    expect(first.value.status, ZxCameraStatus.running);
  });

  live('every device and mirror', (_) async {
    for (final device in await ZxCamera.devices()) {
      if (device.facing == ZxCameraFacing.external && !_external) {
        continue;
      }
      final camera = create(
        ZxCameraConfig(
          selector: ZxCameraSelector.device(device.id),
          mirror: ZxMirror.always,
        ),
      );
      try {
        await camera.open();
        await _wait(500);
        debugPrint('${device.name}: ${camera.value.geometry}');
        expect(camera.value.device?.id, device.id);
        expect(camera.value.geometry!.mirrored, true);
      } finally {
        await camera.close();
      }
    }
  });

  live('an unknown device', (_) async {
    final camera = create(
      const ZxCameraConfig(selector: ZxCameraSelector.device('none')),
    );
    await expectLater(
      camera.open(),
      throwsA(
        isA<ZxCameraException>().having(
          (e) => e.code,
          'code',
          ZxCameraErrorCode.notFound,
        ),
      ),
    );
  });

  live('controls', (_) async {
    final camera = create();
    await camera.open();
    final device = camera.value.device!;
    if (device.minZoom < device.maxZoom) {
      await camera.setZoom(device.maxZoom);
      await camera.setZoom(device.minZoom);
      await camera.setZoom(1);
    }
    if (device.canFocus) {
      await camera.focusAt(const Offset(0.3, 0.3));
      await camera.resetFocus();
    }
    if (device.canLockFocus) {
      await camera.focusAt(const Offset(0.3, 0.3), lock: true);
      expect(camera.value.focusLocked, isTrue);
      await camera.resetFocus();
      expect(camera.value.focusLocked, isFalse);
    }
    if (device.minExposureOffset < device.maxExposureOffset) {
      await camera.setExposureOffset(device.maxExposureOffset);
      await camera.setExposureOffset(0);
    }
    if (device.hasTorch) {
      await camera.setTorch(true);
      await _wait(1500);
      expect(camera.value.torch, true);
      await camera.setTorch(false);
      await _wait(1500);
      expect(camera.value.torch, false);
    }
    expect(camera.value.status, ZxCameraStatus.running);
  });

  // With the camera close to a surface, 20-30 cm: the torch lights it up. The
  // camera's own exposure takes back most of that; a locked one does not.
  live('a lock holds exposure', (_) async {
    final camera = create();
    await camera.open();
    final device = camera.value.device!;
    if (!device.canLockFocus || !device.hasTorch) {
      markTestSkipped('${device.name} cannot lock focus or has no torch');
      return;
    }
    final values = <double>[];
    final task = addNativeBrightness(camera);
    final listening = task.results.listen(values.add);
    Future<double> settled() async {
      await _wait(2500);
      values.clear();
      await _wait(1000);
      return values.reduce((a, b) => a + b) / values.length;
    }

    Future<double> torchGain() async {
      final dark = await settled();
      await camera.setTorch(true);
      final lit = await settled();
      await camera.setTorch(false);
      debugPrint('brightness $dark, with the torch $lit');
      return lit - dark;
    }

    final free = await torchGain();
    await camera.focusAt(const Offset(0.5, 0.5), lock: true);
    final locked = await torchGain();
    // Given again when the camera goes on.
    await camera.pause();
    await camera.resume();
    expect(camera.value.focusLocked, isTrue);
    final resumed = await torchGain();
    await camera.resetFocus();
    final reset = await torchGain();
    await listening.cancel();
    await task.cancel();
    debugPrint(
      'torch gain: free $free, locked $locked, after a pause $resumed, '
      'after reset $reset',
    );
    // Brightness from 0 to 1.
    expect(locked, greaterThan(free + 0.1));
    expect(resumed, greaterThan(free + 0.1));
    expect(reset, lessThan(locked - 0.1));
  });

  testWidgets('the preview', (tester) async {
    final camera = create();
    await tester.pumpWidget(MaterialApp(home: ZxCameraPreview(camera)));
    await tester.runAsync(camera.open);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(Texture), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  live('opens and closes $_cycles times', (_) async {
    final camera = create();
    for (var i = 0; i < _cycles; i++) {
      final watch = Stopwatch()..start();
      await camera.open();
      expect(camera.value.status, ZxCameraStatus.running);
      final opened = watch.elapsedMilliseconds;
      await camera.close();
      if (i < 5 || i == _cycles - 1) {
        debugPrint('cycle $i: open $opened ms, all ${watch.elapsed}');
      }
    }
  });
}
