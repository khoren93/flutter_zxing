// Apps, users and systems that do anything at any time: what the camera does in
// the end follows from what was asked for last.
@TestOn('vm') // Browsers take their time between two events.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/src/platform/camera_platform.dart';
import 'package:zx_camera/zx_camera.dart';

import 'support/scripted_platform.dart';

const _configs = [
  ZxCameraConfig(),
  ZxCameraConfig(preview: false),
  ZxCameraConfig(selector: ZxCameraSelector.front),
];

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  for (var seed = 0; seed < 200; seed++) {
    test('random calls and events, $seed', () async {
      final random = Random(seed);
      final platform = ScriptedPlatform();
      CameraPlatform.replacement = platform;
      platform
        ..delay = (() async {
          for (var turns = random.nextInt(4); turns > 0; turns--) {
            await Future<void>.delayed(Duration.zero);
          }
        })
        ..permission = random.nextBool()
            ? ZxCameraPermission.granted
            : ZxCameraPermission.denied;
      final cameras = [for (var i = 0; i < 3; i++) ZxCamera()];
      // Those that are to run, the last one first.
      final asked = <ZxCamera>[];
      final paused = <ZxCamera>{};
      final errors = <Object>[];

      void call(Future<void> Function() function) {
        unawaited(
          function().then((_) {}, onError: (Object error) => errors.add(error)),
        );
      }

      void forget(ZxCamera camera) {
        asked.remove(camera);
        paused.remove(camera);
      }

      // Cameras that fail were not asked to; and an error may come late.
      for (final camera in cameras) {
        camera.addListener(() {
          if (camera.value.status == ZxCameraStatus.failed) {
            forget(camera);
          }
        });
      }

      for (var step = 0; step < 60; step++) {
        final camera = cameras[random.nextInt(cameras.length)];
        final event = platform.running ?? platform.opening;
        switch (random.nextInt(16)) {
          case 0 || 1 || 2:
            forget(camera);
            asked.insert(0, camera);
            call(camera.open);
          case 3:
            forget(camera);
            call(camera.close);
          case 4:
            if (asked.remove(camera)) {
              paused.add(camera);
            }
            call(camera.pause);
          case 5:
            if (paused.remove(camera)) {
              asked.insert(0, camera);
            }
            call(camera.resume);
          case 6 || 7:
            final config = _configs[random.nextInt(_configs.length)];
            call(() => camera.configure(config));
          case 8:
            binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
          case 9:
            binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          case 10:
            call(() => camera.setZoom(1 + random.nextDouble()));
          case 11:
            call(() => camera.setTorch(random.nextBool()));
          case 12:
            call(() => camera.focusAt(const Offset(0.5, 0.5)));
          case 13:
            event?.listener.onInterruption(
              random.nextBool() ? ZxCameraInterruption.inUse : null,
            );
          case 14 when random.nextInt(4) == 0:
            event?.listener.onError(broken);
          case 15 when random.nextInt(4) == 0:
            platform.failNext(['open', 'start', 'zoom'][random.nextInt(3)]);
        }
        if (random.nextBool()) {
          await pumpEventQueue(times: random.nextInt(6));
        }
      }

      platform.forgetErrors();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpEventQueue(times: 200);
      platform.running?.listener.onInterruption(null);
      await pumpEventQueue(times: 200);

      for (final camera in cameras) {
        final value = camera.value;
        final reason = '$seed: ${platform.log}';
        if (asked.isNotEmpty && asked.first == camera) {
          expect(value.status, ZxCameraStatus.running, reason: reason);
          expect(platform.running!.device, value.device, reason: reason);
        } else if (asked.contains(camera)) {
          expect(
            value.interruption,
            ZxCameraInterruption.otherCamera,
            reason: reason,
          );
        } else if (paused.contains(camera)) {
          expect(value.status, ZxCameraStatus.paused, reason: reason);
        } else {
          expect(
            value.status,
            isIn([ZxCameraStatus.closed, ZxCameraStatus.failed]),
            reason: reason,
          );
        }
      }
      if (asked.isEmpty) {
        expect(platform.running, isNull);
      }
      // Those of the platform are those of the cameras that show one.
      expect(
        platform.cameras.map((camera) => camera.device),
        unorderedEquals([for (final camera in cameras) ?camera.value.device]),
        reason: '$seed: ${platform.log}',
      );
      expect(errors, everyElement(isA<ZxCameraException>()));

      for (final camera in cameras) {
        camera.dispose();
      }
      await pumpEventQueue(times: 200);
      expect(platform.violations, isEmpty);
      expect(platform.cameras, isEmpty);
      expect(platform.running, isNull);
      CameraPlatform.replacement = null;
    });
  }
}
