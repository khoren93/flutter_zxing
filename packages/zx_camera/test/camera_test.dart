import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/src/camera/app_visibility.dart';
import 'package:zx_camera/src/camera/camera.dart';
import 'package:zx_camera/src/platform/camera_platform.dart';
import 'package:zx_camera/zx_camera.dart';

import 'support/scripted_platform.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late ScriptedPlatform platform;
  late ZxCamera camera;

  /// The statuses of [camera], each time it changes.
  late List<ZxCameraStatus> statuses;

  setUp(() {
    CameraPlatform.replacement = platform = ScriptedPlatform();
    camera = ZxCamera();
    statuses = [];
    camera.addListener(() {
      if (statuses.isEmpty || statuses.last != camera.value.status) {
        statuses.add(camera.value.status);
      }
    });
  });

  tearDown(() async {
    platform.releaseAll();
    camera.dispose();
    await pumpEventQueue();
    expect(platform.violations, isEmpty);
    expect(AppVisibility.instance.hasListeners, isFalse);
    expect(platform.cameras, isEmpty, reason: 'a camera was left open');
    expect(platform.running, isNull, reason: 'a camera was left on');
    CameraPlatform.replacement = null;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  Future<void> goTo(AppLifecycleState state) async {
    binding.handleAppLifecycleStateChanged(state);
    await pumpEventQueue();
  }

  Future<void> leaveApp() => goTo(AppLifecycleState.paused);
  Future<void> returnToApp() => goTo(AppLifecycleState.resumed);

  /// Waits for nothing, as a tap on a button does.
  Future<void> tap(Future<void> Function() call) async {
    unawaited(call());
    await pumpEventQueue();
  }

  Matcher throwsCamera(ZxCameraErrorCode code) => throwsA(
    isA<ZxCameraException>().having((error) => error.code, 'code', code),
  );

  group('open and close', () {
    test('opens and runs', () async {
      expect(camera.value, const ZxCameraState());
      await camera.open();
      expect(platform.log, ['open back', 'start']);
      expect(statuses, [ZxCameraStatus.opening, ZxCameraStatus.running]);
      expect(
        camera.value,
        const ZxCameraState(
          status: ZxCameraStatus.running,
          device: back,
          geometry: geometry,
        ),
      );
      expect(camera.value.isRunning, isTrue);
      expect(cameraView(camera).value, const CameraView(geometry, texture));
    });

    test('is opening right after the call', () async {
      final opened = camera.open();
      expect(camera.value.status, ZxCameraStatus.opening);
      expect(cameraView(camera).value, isNull);
      await opened;
    });

    test('knows the device and the geometry before it runs', () async {
      platform.hold('start');
      await tap(camera.open);
      expect(camera.value.status, ZxCameraStatus.opening);
      expect(camera.value.device, back);
      expect(camera.value.geometry, geometry);
      expect(cameraView(camera).value, const CameraView(geometry));
      await platform.release('start');
      expect(cameraView(camera).value, const CameraView(geometry, texture));
    });

    test('opens once', () async {
      await Future.wait([camera.open(), camera.open()]);
      await camera.open();
      expect(platform.log, ['open back', 'start']);
    });

    test('closes', () async {
      await camera.open();
      await camera.close();
      expect(platform.log, ['open back', 'start', 'close back']);
      expect(camera.value, const ZxCameraState());
      expect(cameraView(camera).value, isNull);
      await camera.close();
      expect(platform.log, hasLength(3));
    });

    test('is closed right after the call', () async {
      await camera.open();
      final closed = camera.close();
      expect(camera.value, const ZxCameraState());
      expect(cameraView(camera).value, isNull);
      await closed;
    });

    test('closed at once, it is never opened', () async {
      final opened = camera.open();
      await camera.close();
      await opened;
      expect(platform.log, isEmpty);
      expect(camera.value.status, ZxCameraStatus.closed);
    });

    test('is closed while it is being opened', () async {
      platform.hold('open');
      final opened = camera.open();
      await pumpEventQueue();
      final closed = camera.close();
      await platform.release('open');
      await Future.wait([opened, closed]);
      expect(platform.log, ['open back', 'close back']);
    });

    test('is closed while it is being started', () async {
      platform.hold('start');
      final opened = camera.open();
      await pumpEventQueue();
      final closed = camera.close();
      await platform.release('start');
      await Future.wait([opened, closed]);
      expect(platform.log, ['open back', 'start', 'close back']);
      expect(statuses, [ZxCameraStatus.opening, ZxCameraStatus.closed]);
    });

    test('is opened again while it is being closed', () async {
      await camera.open();
      platform
        ..takeLog()
        ..hold('close');
      final closed = camera.close();
      await pumpEventQueue();
      final opened = camera.open();
      expect(camera.value.status, ZxCameraStatus.opening);
      expect(camera.value.device, isNull);
      await platform.release('close');
      await Future.wait([closed, opened]);
      expect(platform.log, ['close back', 'open back', 'start']);
      expect(camera.value.isRunning, isTrue);
    });

    test('a call from a listener is heard', () async {
      camera.addListener(() {
        if (camera.value.isRunning && camera.value.zoom == 1) {
          unawaited(camera.setZoom(3));
        } else if (camera.value.isRunning) {
          unawaited(camera.pause());
        } else if (camera.value.status == ZxCameraStatus.paused) {
          unawaited(camera.close());
        }
      });
      await camera.open();
      await pumpEventQueue();
      expect(camera.value.status, ZxCameraStatus.closed);
      expect(platform.cameras, isEmpty);
    });

    test('opened by a listener when it has just closed', () async {
      await camera.open();
      var again = true;
      camera.addListener(() {
        if (camera.value.status == ZxCameraStatus.closed && again) {
          again = false;
          unawaited(camera.open());
        }
      });
      await camera.close();
      await pumpEventQueue();
      expect(camera.value.isRunning, isTrue);
    });

    test('closed and opened at once, it starts anew', () async {
      await camera.open();
      await camera.setZoom(3);
      await camera.setTorch(true);
      platform.takeLog();
      unawaited(camera.close());
      await camera.open();
      expect(platform.log, ['close back', 'open back', 'start']);
      expect(camera.value.zoom, 1);
      expect(camera.value.torch, isFalse);
    });

    test('closed and opened while it is being opened, it is opened', () async {
      platform.hold('open');
      final opened = camera.open();
      await pumpEventQueue();
      await Future.wait([
        ...[camera.close(), camera.open(), opened],
        platform.release('open'),
      ]);
      expect(platform.log, ['open back', 'start']);
      expect(camera.value.isRunning, isTrue);
    });

    test('an error of a later call is not one of close', () async {
      await camera.open();
      platform
        ..hold('close')
        ..failNext('open');
      final closed = camera.close();
      await pumpEventQueue();
      final opened = camera.open();
      unawaited(expectLater(opened, throwsA(broken)));
      await platform.release('close');
      await closed;
    });

    test('an error of closing is not one', () async {
      await camera.open();
      platform.failNext('close');
      await camera.close();
      expect(camera.value.status, ZxCameraStatus.closed);
      await camera.open();
      expect(camera.value.isRunning, isTrue);
      platform.failNext('close');
      await camera.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.front),
      );
      expect(camera.value.isRunning, isTrue);
    });
  });

  group('pause and resume', () {
    test('stops and starts', () async {
      await camera.open();
      await camera.pause();
      expect(camera.value.status, ZxCameraStatus.paused);
      expect(camera.value.device, back);
      await camera.resume();
      expect(camera.value.isRunning, isTrue);
      expect(platform.log, ['open back', 'start', 'stop back', 'start']);
      await camera.resume();
      expect(platform.log, hasLength(4));
    });

    test('keeps the picture until the app goes to the background', () async {
      await camera.open();
      await camera.pause();
      expect(cameraView(camera).value!.texture, texture);
      await leaveApp();
      expect(cameraView(camera).value, const CameraView(geometry));
      await returnToApp();
      expect(cameraView(camera).value, const CameraView(geometry));
      expect(camera.value.status, ZxCameraStatus.paused);
      await camera.resume();
      expect(cameraView(camera).value!.texture, texture);
    });

    test('open resumes', () async {
      await camera.open();
      await camera.pause();
      await camera.open();
      expect(camera.value.isRunning, isTrue);
      expect(platform.log, ['open back', 'start', 'stop back', 'start']);
    });

    test('does nothing if it is not open', () async {
      await camera.pause();
      await camera.resume();
      expect(platform.log, isEmpty);
      expect(camera.value, const ZxCameraState());
    });

    test('paused while it is being opened, it does not start', () async {
      platform.hold('open');
      final opened = camera.open();
      await pumpEventQueue();
      final paused = camera.pause();
      await platform.release('open');
      await Future.wait([opened, paused]);
      expect(platform.log, ['open back']);
      expect(camera.value.status, ZxCameraStatus.paused);
      expect(cameraView(camera).value, const CameraView(geometry));
      await camera.resume();
      expect(platform.log, ['open back', 'start']);
    });

    test('the last call counts', () async {
      await camera.open();
      platform.takeLog();
      final calls = [camera.pause(), camera.resume(), camera.pause()];
      await Future.wait(calls);
      expect(platform.takeLog(), ['stop back']);
      await Future.wait([camera.resume(), camera.pause(), camera.resume()]);
      expect(platform.log, ['start']);
      expect(camera.value.isRunning, isTrue);
    });

    test('a second call waits like the first', () async {
      await camera.open();
      platform.hold('stop');
      unawaited(camera.pause());
      var isPaused = false;
      unawaited(camera.pause().then((_) => isPaused = true));
      await pumpEventQueue();
      expect(isPaused, isFalse);
      await platform.release('stop');
      expect(isPaused, isTrue);
    });

    test('closes when it is paused', () async {
      await camera.open();
      await camera.pause();
      await camera.close();
      expect(platform.log, ['open back', 'start', 'stop back', 'close back']);
    });
  });

  group('configure', () {
    const other = ZxCameraConfig(selector: ZxCameraSelector.front);

    test('opens another camera', () async {
      await camera.open();
      platform.takeLog();
      final configured = camera.configure(other);
      expect(camera.config, other);
      expect(camera.value.status, ZxCameraStatus.opening);
      await configured;
      expect(platform.log, ['close back', 'open front', 'start']);
      expect(camera.value.device, front);
      expect(camera.value.isRunning, isTrue);
    });

    test('only notes it while closed', () async {
      await camera.configure(other);
      expect(platform.log, isEmpty);
      expect(camera.config, other);
      await camera.open();
      expect(camera.value.device, front);
    });

    test('does nothing if it is the same', () async {
      await camera.open();
      await camera.configure(const ZxCameraConfig());
      expect(platform.log, ['open back', 'start']);
    });

    test('a paused camera stays paused', () async {
      await camera.open();
      await camera.pause();
      platform.takeLog();
      await camera.configure(other);
      expect(platform.log, ['close back', 'open front']);
      expect(camera.value.status, ZxCameraStatus.paused);
      expect(camera.value.device, front);
      expect(cameraView(camera).value, const CameraView(geometry));
    });

    test('the last one counts', () async {
      await camera.open();
      platform.takeLog();
      await Future.wait([
        camera.configure(other),
        camera.configure(const ZxCameraConfig()),
      ]);
      expect(platform.takeLog(), isEmpty);

      platform.hold('open');
      final first = camera.configure(other);
      await pumpEventQueue();
      final second = camera.configure(const ZxCameraConfig());
      await platform.release('open');
      await Future.wait([first, second]);
      expect(platform.log, [
        ...['close back', 'open front'],
        ...['close front', 'open back', 'start'],
      ]);
    });

    test('an error of the one before does not count', () async {
      await camera.open();
      platform
        ..hold('open')
        ..failNext('open');
      final first = camera.configure(other);
      await pumpEventQueue();
      final second = camera.configure(const ZxCameraConfig());
      await platform.release('open');
      await Future.wait([first, second]);
      expect(camera.value.isRunning, isTrue);
      expect(camera.value.device, back);
    });

    for (final call in ['open', 'start']) {
      test('an error of the one before, in $call, does not count', () async {
        platform.hold(call);
        final opened = camera.open();
        await pumpEventQueue();
        final configured = camera.configure(
          const ZxCameraConfig(preview: false),
        );
        platform.opening!.listener.onError(broken);
        await platform.release(call);
        await Future.wait([opened, configured]);
        expect(camera.value.isRunning, isTrue);
        expect(platform.log.last, 'start');
      });
    }

    for (final call in ['start', 'stop']) {
      test('a $call of the one before that fails does not count', () async {
        if (call == 'stop') {
          await camera.open();
        }
        platform
          ..hold(call)
          ..failNext(call);
        final first = call == 'stop' ? camera.pause() : camera.open();
        await pumpEventQueue();
        final configured = camera.configure(other);
        await platform.release(call);
        await Future.wait([first, configured]);
        expect(camera.value.error, isNull);
        expect(camera.value.device, front);
      });
    }

    test('back to the one before, when that has failed', () async {
      await camera.open();
      platform.takeLog();
      unawaited(camera.configure(other));
      platform.running!.listener.onError(broken);
      await camera.configure(const ZxCameraConfig());
      expect(platform.log, ['close back', 'open back', 'start']);
    });

    test('a second call waits like the first', () async {
      await camera.open();
      platform
        ..hold('open')
        ..failNext('open');
      unawaited(expectLater(camera.configure(other), throwsA(broken)));
      unawaited(expectLater(camera.configure(other), throwsA(broken)));
      await pumpEventQueue();
      expect(camera.value.status, ZxCameraStatus.opening);
      await platform.release('open');
    });

    test('fails, and keeps the new config', () async {
      await camera.open();
      platform.failNext('open');
      await expectLater(
        camera.configure(other),
        throwsCamera(ZxCameraErrorCode.failed),
      );
      expect(camera.config, other);
      expect(camera.value.status, ZxCameraStatus.failed);
      await camera.open();
      expect(camera.value.device, front);
    });
  });

  group('permission', () {
    test('is not asked for if it is there', () async {
      await camera.open();
      expect(platform.log, isNot(contains('request')));
    });

    test('is asked for', () async {
      platform.permission = ZxCameraPermission.denied;
      await camera.open();
      expect(platform.log, ['request', 'open back', 'start']);
    });

    test('is refused', () async {
      platform
        ..permission = ZxCameraPermission.denied
        ..answer = ZxCameraPermission.blocked;
      await expectLater(
        camera.open(),
        throwsCamera(ZxCameraErrorCode.permissionDenied),
      );
      expect(platform.log, ['request']);
      expect(camera.value.status, ZxCameraStatus.failed);
      expect(camera.value.error!.code, ZxCameraErrorCode.permissionDenied);
      platform.permission = ZxCameraPermission.granted;
      await camera.open();
      expect(camera.value.isRunning, isTrue);
      expect(camera.value.error, isNull);
    });

    test('allowed in the settings, the camera opens by itself', () async {
      platform
        ..permission = ZxCameraPermission.denied
        ..answer = ZxCameraPermission.blocked;
      await expectLater(
        camera.open(),
        throwsCamera(ZxCameraErrorCode.permissionDenied),
      );
      // The settings, in front of the app.
      await goTo(AppLifecycleState.inactive);
      platform.permission = ZxCameraPermission.granted;
      expect(platform.log, ['request']);
      await returnToApp();
      expect(platform.log, ['request', 'open back', 'start']);
      expect(camera.value.isRunning, isTrue);
      expect(camera.value.error, isNull);
    });

    test('not allowed in the settings, it stays failed', () async {
      platform
        ..permission = ZxCameraPermission.denied
        ..answer = ZxCameraPermission.blocked;
      await expectLater(
        camera.open(),
        throwsCamera(ZxCameraErrorCode.permissionDenied),
      );
      await goTo(AppLifecycleState.inactive);
      await returnToApp();
      expect(platform.log, ['request']);
      expect(camera.value.status, ZxCameraStatus.failed);
      // And it is not asked again later, when allowed after a close.
      await camera.close();
      platform.permission = ZxCameraPermission.granted;
      await goTo(AppLifecycleState.inactive);
      await returnToApp();
      expect(platform.log, ['request']);
      expect(camera.value.status, ZxCameraStatus.closed);
    });

    test('allowed in the settings after another failure, no matter', () async {
      platform.failNext('open');
      await expectLater(camera.open(), throwsA(broken));
      await goTo(AppLifecycleState.inactive);
      await returnToApp();
      expect(platform.log, ['open back']);
      expect(camera.value.status, ZxCameraStatus.failed);
    });

    test('closed while the user is asked', () async {
      platform
        ..permission = ZxCameraPermission.denied
        ..hold('request');
      final opened = camera.open();
      await pumpEventQueue();
      await camera.close();
      await opened;
      expect(camera.value.status, ZxCameraStatus.closed);

      // The question is still there: there is no second one.
      final again = camera.open();
      await pumpEventQueue();
      expect(platform.log, ['request']);
      await platform.release('request');
      await again;
      expect(platform.log, ['request', 'open back', 'start']);
    });

    test('in the background while the user is asked', () async {
      platform
        ..permission = ZxCameraPermission.denied
        ..hold('request');
      await tap(camera.open);
      await leaveApp();
      expect(camera.value.interruption, ZxCameraInterruption.background);
      await platform.release('request');
      await returnToApp();
      expect(camera.value.isRunning, isTrue);
      expect(platform.log, ['request', 'open back', 'start']);
    });

    test('refused in the background, it is not asked for again', () async {
      platform
        ..permission = ZxCameraPermission.denied
        ..answer = ZxCameraPermission.denied
        ..hold('request');
      await tap(camera.open);
      await leaveApp();
      await platform.release('request');
      await returnToApp();
      expect(platform.log, ['request']);
      expect(camera.value.status, ZxCameraStatus.failed);
      // The app asks again.
      platform.answer = ZxCameraPermission.granted;
      await camera.open();
      expect(platform.log, ['request', 'request', 'open back', 'start']);
    });

    test('closed before the user is asked', () async {
      platform
        ..permission = ZxCameraPermission.denied
        ..hold('check');
      final opened = camera.open();
      await pumpEventQueue();
      await Future.wait([camera.close(), platform.release('check')]);
      await opened;
      expect(platform.log, isEmpty);
    });

    test('closed while it is looked up', () async {
      platform.hold('check');
      final opened = camera.open();
      await pumpEventQueue();
      await Future.wait([camera.close(), platform.release('check')]);
      await opened;
      expect(platform.log, isEmpty);
    });

    test(
      'that cannot be looked up, is no matter for a closed camera',
      () async {
        platform
          ..hold('check')
          ..failNext('check');
        final opened = camera.open();
        await pumpEventQueue();
        final closed = camera.close();
        await platform.release('check');
        await Future.wait([opened, closed]);
        expect(camera.value, const ZxCameraState());
      },
    );

    test('is asked for again when it was taken away', () async {
      platform.permission = ZxCameraPermission.denied;
      await camera.open();
      await leaveApp();
      platform.permission = ZxCameraPermission.denied;
      await camera.configure(const ZxCameraConfig(preview: false));
      platform.takeLog();
      await returnToApp();
      expect(platform.log, ['request', 'open back', 'start']);
    });

    test('cannot be asked for', () async {
      platform
        ..permission = ZxCameraPermission.denied
        ..failNext('request');
      await expectLater(camera.open(), throwsCamera(ZxCameraErrorCode.failed));
    });

    test('cannot be asked for when nobody waits any more', () async {
      platform
        ..permission = ZxCameraPermission.denied
        ..hold('request')
        ..failNext('request');
      final opened = camera.open();
      await pumpEventQueue();
      await camera.close();
      await opened;
      await platform.release('request');
      expect(camera.value.status, ZxCameraStatus.closed);
    });

    test('calls of the class', () async {
      platform
        ..permission = ZxCameraPermission.denied
        ..answer = ZxCameraPermission.blocked;
      expect(await ZxCamera.checkPermission(), ZxCameraPermission.denied);
      expect(await ZxCamera.requestPermission(), ZxCameraPermission.blocked);
      await ZxCamera.openSettings();
      expect(platform.log, ['request', 'settings']);
    });
  });

  group('failure', () {
    test('of opening', () async {
      platform.failNext('open');
      await expectLater(camera.open(), throwsA(broken));
      expect(
        camera.value,
        const ZxCameraState(status: ZxCameraStatus.failed, error: broken),
      );
      expect(platform.cameras, isEmpty);
      await camera.open();
      expect(camera.value.isRunning, isTrue);
    });

    test('of starting', () async {
      platform.failNext('start');
      await expectLater(camera.open(), throwsA(broken));
      expect(platform.log, ['open back', 'start', 'close back']);
      expect(camera.value.status, ZxCameraStatus.failed);
    });

    test('of stopping', () async {
      await camera.open();
      platform.failNext('stop');
      await expectLater(camera.pause(), throwsA(broken));
      expect(camera.value.status, ZxCameraStatus.failed);
      expect(platform.cameras, isEmpty);
    });

    test('while it runs', () async {
      await camera.open();
      platform.running!.listener.onError(broken);
      expect(camera.value.status, ZxCameraStatus.failed);
      expect(camera.value.error, broken);
      expect(camera.value.device, isNull);
      expect(cameraView(camera).value, isNull);
      await pumpEventQueue();
      expect(platform.takeLog().last, 'close back');
      expect(() => camera.setZoom(2), throwsCamera(ZxCameraErrorCode.notOpen));
      // Nothing more comes of it, also when the app returns.
      await leaveApp();
      await returnToApp();
      expect(platform.log, isEmpty);
    });

    test('opened again by a listener', () async {
      await camera.open();
      platform.takeLog();
      camera.addListener(() {
        if (camera.value.status == ZxCameraStatus.failed) {
          unawaited(camera.open());
        }
      });
      platform.running!.listener.onError(broken);
      await pumpEventQueue();
      expect(platform.log, ['close back', 'open back', 'start']);
      expect(camera.value.isRunning, isTrue);
    });

    test('opened again at once', () async {
      await camera.open();
      platform.takeLog();
      platform.running!.listener.onError(broken);
      await camera.open();
      expect(platform.log, ['close back', 'open back', 'start']);
      expect(camera.value.isRunning, isTrue);
    });

    test('right after it was opened', () async {
      platform.hold('open');
      final opened = camera.open();
      unawaited(expectLater(opened, throwsA(broken)));
      await pumpEventQueue();
      platform.opening!.listener.onError(broken);
      await platform.release('open');
      expect(platform.log, ['open back', 'close back']);
    });

    test('of a camera that is not used any more', () async {
      await camera.open();
      final old = platform.running!;
      await camera.configure(const ZxCameraConfig(preview: false));
      old.listener
        ..onError(broken)
        ..onInterruption(ZxCameraInterruption.inUse)
        ..onTorch(true)
        ..onView(const CameraView(ZxFrameGeometry(width: 2, height: 2)));
      await pumpEventQueue();
      expect(camera.value.isRunning, isTrue);
      expect(camera.value.torch, isFalse);
      expect(camera.value.geometry, geometry);
    });

    test('close clears it', () async {
      platform.failNext('open');
      await expectLater(camera.open(), throwsA(broken));
      await camera.close();
      expect(camera.value, const ZxCameraState());
    });

    test('that is none of ours', () async {
      platform.failNext('open', StateError('oops'));
      await expectLater(
        camera.open(),
        throwsA(
          isA<ZxCameraException>()
              .having((e) => e.code, 'code', ZxCameraErrorCode.failed)
              .having((e) => e.message, 'message', contains('oops')),
        ),
      );
    });
  });

  group('disconnected', () {
    const unplugged = ZxCameraException(
      ZxCameraErrorCode.disconnected,
      'Back was disconnected.',
    );

    /// The device of the running camera is unplugged.
    Future<void> unplug() async {
      platform.running!.listener.onError(unplugged);
      await pumpEventQueue();
    }

    Future<void> connect(List<ZxCameraDevice> devices) async {
      platform.changes.add(devices);
      await pumpEventQueue();
    }

    test('waits for its device, and goes on with it', () async {
      await camera.open();
      platform.takeLog();
      await unplug();
      expect(camera.value.status, ZxCameraStatus.interrupted);
      expect(camera.value.interruption, ZxCameraInterruption.disconnected);
      expect(camera.value.error, isNull);
      expect(camera.value.device, isNull);
      expect(cameraView(camera).value, isNull);
      expect(platform.takeLog(), ['close back']);
      // Other cameras come and go meanwhile.
      await connect(const [front]);
      expect(platform.log, isEmpty);
      await connect(const [front, back]);
      expect(platform.takeLog(), ['open back', 'start']);
      expect(camera.value.isRunning, isTrue);
      // It still has what it had.
      await camera.setZoom(2);
      await unplug();
      await connect(const [back]);
      expect(camera.value.zoom, 2);
    });

    test('chosen by where it looks, takes another such camera', () async {
      await camera.open();
      await unplug();
      platform.takeLog();
      await connect(const [tele]);
      expect(platform.takeLog(), ['open back', 'start']);
    });

    test('chosen by its identifier, waits for that one', () async {
      await camera.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.device('tele')),
      );
      await camera.open();
      platform.running!.listener.onError(unplugged);
      await pumpEventQueue();
      platform.takeLog();
      await connect(const [back]);
      expect(platform.log, isEmpty);
      expect(camera.value.interruption, ZxCameraInterruption.disconnected);
      await connect(const [back, tele]);
      expect(platform.takeLog(), ['open tele', 'start']);
    });

    test('opened again meanwhile, still waits', () async {
      await camera.open();
      await unplug();
      platform.takeLog();
      await camera.open();
      expect(platform.log, isEmpty);
      expect(camera.value.interruption, ZxCameraInterruption.disconnected);
    });

    test('paused meanwhile, stays paused when it is back', () async {
      await camera.open();
      await unplug();
      await camera.pause();
      expect(camera.value.status, ZxCameraStatus.paused);
      platform.takeLog();
      // Open for its preview, as a paused camera is.
      await connect(const [back]);
      expect(platform.takeLog(), ['open back']);
      expect(camera.value.status, ZxCameraStatus.paused);
      await camera.resume();
      expect(platform.takeLog(), ['start']);
    });

    test('closed meanwhile, stays closed', () async {
      await camera.open();
      await unplug();
      await camera.close();
      expect(camera.value, const ZxCameraState());
      platform.takeLog();
      await connect(const [back]);
      expect(platform.log, isEmpty);
    });

    test('configured meanwhile, opens what is asked for', () async {
      await camera.open();
      await unplug();
      platform.takeLog();
      await camera.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.front),
      );
      expect(platform.takeLog(), ['open front', 'start']);
      expect(camera.value.isRunning, isTrue);
    });

    test('lets another camera run meanwhile', () async {
      await camera.open();
      final second = ZxCamera();
      addTearDown(second.dispose);
      await second.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.front),
      );
      await second.open();
      await second.close();
      await pumpEventQueue();
      expect(camera.value.isRunning, isTrue);
      await unplug();
      platform.takeLog();
      await second.open();
      expect(second.value.isRunning, isTrue);
      expect(platform.takeLog(), ['open front', 'start']);
      await second.close();
    });

    test('another device unplugged while it opens fails, not waits for the '
        'one before', () async {
      await camera.open();
      platform.failNext('open', unplugged);
      await expectLater(
        camera.configure(
          const ZxCameraConfig(selector: ZxCameraSelector.front),
        ),
        throwsA(unplugged),
      );
      expect(camera.value.status, ZxCameraStatus.failed);
      platform.takeLog();
      // The device before coming and going changes nothing.
      await connect(const [back]);
      expect(platform.log, isEmpty);
    });

    test('when opening, fails', () async {
      platform.failNext('open', unplugged);
      await expectLater(camera.open(), throwsA(unplugged));
      expect(camera.value.status, ZxCameraStatus.failed);
    });

    test('when it comes back, it may still not be there', () async {
      await camera.open();
      await unplug();
      platform.takeLog();
      platform.failNext('open', unplugged);
      await connect(const [back]);
      expect(platform.takeLog(), ['open back']);
      expect(camera.value.interruption, ZxCameraInterruption.disconnected);
      await connect(const [back]);
      expect(platform.takeLog(), ['open back', 'start']);
    });
  });

  group('background', () {
    test('stops and goes on', () async {
      await camera.open();
      platform.takeLog();
      await leaveApp();
      expect(camera.value.status, ZxCameraStatus.interrupted);
      expect(camera.value.interruption, ZxCameraInterruption.background);
      expect(cameraView(camera).value, const CameraView(geometry));
      expect(platform.takeLog(), ['stop back']);
      await returnToApp();
      expect(camera.value.isRunning, isTrue);
      expect(platform.log, ['start']);
      expect(cameraView(camera).value!.texture, texture);
    });

    test('not when the app only loses the focus', () async {
      await camera.open();
      platform.takeLog();
      await goTo(AppLifecycleState.inactive);
      expect(camera.value.isRunning, isTrue);
      expect(platform.log, isEmpty);
    });

    test('a short visit changes nothing', () async {
      await camera.open();
      platform.takeLog();
      binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(platform.log, isEmpty);
      expect(camera.value.isRunning, isTrue);
    });

    test('returns while it is being stopped', () async {
      await camera.open();
      platform
        ..takeLog()
        ..hold('stop');
      await leaveApp();
      await returnToApp();
      expect(camera.value.interruption, isNull);
      await platform.release('stop');
      expect(platform.log, ['stop back', 'start']);
      expect(camera.value.isRunning, isTrue);
    });

    test('closed while it is being stopped, which fails', () async {
      await camera.open();
      platform
        ..hold('stop')
        ..failNext('stop');
      await leaveApp();
      final closed = camera.close();
      await platform.release('stop');
      await closed;
      expect(camera.value, const ZxCameraState());
    });

    test(
      'paused and configured there, it opens when the app is back',
      () async {
        await camera.open();
        await camera.pause();
        await leaveApp();
        platform.takeLog();
        await camera.configure(
          const ZxCameraConfig(selector: ZxCameraSelector.front),
        );
        expect(platform.takeLog(), ['close back']);
        await returnToApp();
        expect(platform.log, ['open front']);
        expect(camera.value.status, ZxCameraStatus.paused);
      },
    );

    test('opened there, it waits', () async {
      await leaveApp();
      await camera.open();
      expect(camera.value.interruption, ZxCameraInterruption.background);
      expect(platform.log, isEmpty);
      await returnToApp();
      expect(camera.value.isRunning, isTrue);
    });

    test('an error there does not count', () async {
      platform
        ..hold('start')
        ..failNext('start');
      final opened = camera.open();
      await pumpEventQueue();
      await leaveApp();
      await platform.release('start');
      await opened;
      expect(camera.value.interruption, ZxCameraInterruption.background);
      await returnToApp();
      expect(camera.value.isRunning, isTrue);
      expect(platform.log, ['open back', 'start', 'start']);
    });

    test('an error of opening there does not count', () async {
      platform
        ..hold('open')
        ..failNext('open');
      await tap(camera.open);
      await leaveApp();
      await platform.release('open');
      await returnToApp();
      expect(camera.value.isRunning, isTrue);
      expect(platform.log, ['open back', 'open back', 'start']);
    });

    test('configured there, it opens when the app is back', () async {
      await camera.open();
      await leaveApp();
      platform.takeLog();
      await camera.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.front),
      );
      expect(platform.takeLog(), ['close back']);
      await returnToApp();
      expect(platform.log, ['open front', 'start']);
    });

    test('a computer has none', () async {
      platform.stopsInBackground = false;
      await camera.open();
      await leaveApp();
      expect(camera.value.isRunning, isTrue);
    });

    test('a closed camera does not listen', () async {
      await camera.open();
      await camera.close();
      platform.takeLog();
      await leaveApp();
      await returnToApp();
      expect(platform.log, isEmpty);
    });
  });

  group('interruption', () {
    test('is told, and over', () async {
      await camera.open();
      platform.takeLog();
      platform.running!.listener.onInterruption(ZxCameraInterruption.inUse);
      expect(camera.value.status, ZxCameraStatus.interrupted);
      expect(camera.value.interruption, ZxCameraInterruption.inUse);
      expect(cameraView(camera).value, const CameraView(geometry));
      platform.running!.listener.onInterruption(null);
      expect(camera.value.isRunning, isTrue);
      await pumpEventQueue();
      expect(platform.log, ['zoom 1', 'torch false', 'exposure 0']);
    });

    test('the camera gets its controls when it is over', () async {
      await camera.open();
      platform.takeLog();
      final listener = platform.running!.listener
        ..onInterruption(ZxCameraInterruption.inUse);
      await camera.setTorch(true);
      await camera.focusAt(const Offset(0.25, 0.5));
      expect(camera.value.torch, isTrue);
      expect(platform.log, isEmpty);
      listener.onInterruption(null);
      await pumpEventQueue();
      expect(platform.takeLog(), [
        ...['zoom 1', 'torch true', 'exposure 0', 'focus 0.5, 0.75'],
      ]);
      // Those that the device has.
      await camera.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.front),
      );
      platform.takeLog();
      platform.running!.listener
        ..onInterruption(ZxCameraInterruption.inUse)
        ..onInterruption(null);
      await pumpEventQueue();
      expect(platform.log, isEmpty);
    });

    test('of a start that failed in the background is over', () async {
      platform
        ..hold('start')
        ..failNext('start');
      final opened = camera.open();
      await pumpEventQueue();
      platform.running!.listener.onInterruption(ZxCameraInterruption.inUse);
      await leaveApp();
      await platform.release('start');
      await opened;
      await returnToApp();
      expect(camera.value.isRunning, isTrue);
    });

    test('from the start on', () async {
      platform.hold('start');
      final opened = camera.open();
      await pumpEventQueue();
      platform.running!.listener.onInterruption(ZxCameraInterruption.inUse);
      await platform.release('start');
      await opened;
      expect(camera.value.interruption, ZxCameraInterruption.inUse);
      platform.takeLog();
      await camera.setZoom(2);
      expect(platform.log, isEmpty);
      platform.running!.listener.onInterruption(null);
      await pumpEventQueue();
      expect(platform.log, contains('zoom 2'));
    });

    test('a paused camera has none, and does not remember it', () async {
      await camera.open();
      platform.running!.listener.onInterruption(ZxCameraInterruption.inUse);
      await camera.pause();
      expect(camera.value.status, ZxCameraStatus.paused);
      expect(camera.value.interruption, isNull);
      platform.hold('start');
      final resumed = camera.resume();
      await pumpEventQueue();
      expect(camera.value.status, ZxCameraStatus.opening);
      await platform.release('start');
      await resumed;
      expect(camera.value.isRunning, isTrue);
    });
  });

  group('two cameras', () {
    late ZxCamera second;
    setUp(() {
      second = ZxCamera(const ZxCameraConfig(selector: ZxCameraSelector.front));
    });
    tearDown(() => second.dispose());

    test('the second takes over, the first comes back', () async {
      await camera.open();
      await second.open();
      expect(platform.takeLog(), [
        ...['open back', 'start', 'stop back', 'open front', 'start'],
      ]);
      expect(camera.value.status, ZxCameraStatus.interrupted);
      expect(camera.value.interruption, ZxCameraInterruption.otherCamera);
      expect(second.value.isRunning, isTrue);
      await second.close();
      await pumpEventQueue();
      expect(platform.log, ['close front', 'start']);
      expect(camera.value.isRunning, isTrue);
    });

    test('a paused one lets the other run', () async {
      await camera.open();
      await second.open();
      await second.pause();
      await pumpEventQueue();
      expect(camera.value.isRunning, isTrue);
      await second.resume();
      expect(second.value.isRunning, isTrue);
      expect(camera.value.interruption, ZxCameraInterruption.otherCamera);
    });

    test('a failed one lets the other run', () async {
      await camera.open();
      await second.open();
      platform.running!.listener.onError(broken);
      await pumpEventQueue();
      expect(second.value.status, ZxCameraStatus.failed);
      expect(camera.value.isRunning, isTrue);
    });

    test('one that cannot be opened lets the other run', () async {
      await camera.open();
      platform.failNext('open');
      await expectLater(second.open(), throwsA(broken));
      await pumpEventQueue();
      expect(camera.value.isRunning, isTrue);
    });

    test('a disposed one lets the other run', () async {
      await camera.open();
      await second.open();
      second.dispose();
      await pumpEventQueue();
      expect(camera.value.isRunning, isTrue);
    });

    test('the first takes it back', () async {
      await camera.open();
      await second.open();
      await camera.open();
      expect(camera.value.isRunning, isTrue);
      expect(second.value.interruption, ZxCameraInterruption.otherCamera);
      await camera.close();
      await pumpEventQueue();
      expect(second.value.isRunning, isTrue);
    });

    test('the second waits until the first has stopped', () async {
      await camera.open();
      platform
        ..takeLog()
        ..hold('stop');
      await tap(second.open);
      expect(platform.takeLog(), ['stop back']);
      expect(second.value.status, ZxCameraStatus.opening);
      await platform.release('stop');
      expect(platform.log, ['open front', 'start']);
      expect(second.value.isRunning, isTrue);
    });

    test('the second waits until the first has been opened', () async {
      platform.hold('open');
      await tap(camera.open);
      await tap(second.open);
      expect(platform.log, ['open back']);
      await platform.release('open');
      expect(platform.log, ['open back', 'open front', 'start']);
      expect(camera.value.interruption, ZxCameraInterruption.otherCamera);
      expect(second.value.isRunning, isTrue);
      await second.close();
      await pumpEventQueue();
      expect(camera.value.isRunning, isTrue);
    });

    test('the second gives up before its turn', () async {
      await camera.open();
      platform
        ..takeLog()
        ..hold('stop');
      final opened = second.open();
      await pumpEventQueue();
      expect(camera.value.status, ZxCameraStatus.interrupted);
      await second.close();
      expect(camera.value.status, ZxCameraStatus.opening);
      await opened;
      await platform.release('stop');
      expect(platform.log, ['stop back', 'start']);
      expect(camera.value.isRunning, isTrue);
    });

    test('the first is paused, configured and closed meanwhile', () async {
      await camera.open();
      await second.open();
      platform.takeLog();
      await camera.pause();
      expect(camera.value.status, ZxCameraStatus.paused);
      await camera.configure(const ZxCameraConfig(preview: false));
      expect(platform.takeLog(), ['close back']);
      await camera.close();
      await second.close();
      await pumpEventQueue();
      expect(platform.log, ['close front']);
    });

    test('the first is paused and configured meanwhile', () async {
      await camera.open();
      await second.open();
      await camera.pause();
      await camera.configure(const ZxCameraConfig(preview: false));
      platform.takeLog();
      await second.close();
      await pumpEventQueue();
      expect(platform.log, ['close front', 'open back']);
      expect(camera.value.status, ZxCameraStatus.paused);
      expect(camera.value.device, back);
    });

    test('tell nothing of each other before the next microtask', () async {
      await camera.open();
      await second.open();
      var changes = 0;
      camera.addListener(() => changes++);
      second.dispose();
      expect(changes, 0);
      await pumpEventQueue();
      expect(camera.value.isRunning, isTrue);
    });

    test('both go to the background and come back', () async {
      await camera.open();
      await second.open();
      platform.takeLog();
      await leaveApp();
      expect(camera.value.interruption, ZxCameraInterruption.background);
      expect(second.value.interruption, ZxCameraInterruption.background);
      await returnToApp();
      expect(camera.value.interruption, ZxCameraInterruption.otherCamera);
      expect(second.value.isRunning, isTrue);
      expect(platform.log, ['stop front', 'start']);
    });

    test('the user is asked once', () async {
      platform
        ..permission = ZxCameraPermission.denied
        ..hold('request');
      await tap(camera.open);
      await tap(second.open);
      await platform.release('request');
      expect(platform.log, ['request', 'open front', 'start']);
      expect(second.value.isRunning, isTrue);
      expect(camera.value.interruption, ZxCameraInterruption.otherCamera);
    });

    test('any number, in any order', () async {
      final cameras = [for (var i = 0; i < 5; i++) ZxCamera()];
      for (final each in cameras) {
        unawaited(each.open());
      }
      await pumpEventQueue();
      for (final each in cameras.reversed) {
        expect(each.value.isRunning, isTrue);
        expect(cameras.where((other) => other.value.isRunning), hasLength(1));
        each.dispose();
        await pumpEventQueue();
      }
    });
  });

  group('controls', () {
    test('of a running camera', () async {
      await camera.open();
      platform.takeLog();
      await camera.setZoom(2);
      await camera.setTorch(true);
      await camera.setExposureOffset(-1);
      await camera.resetFocus();
      expect(platform.log, [
        ...['zoom 2', 'torch true', 'exposure -1', 'resetFocus'],
      ]);
      expect(camera.value.zoom, 2);
      expect(camera.value.torch, isTrue);
      expect(camera.value.exposureOffset, -1);
    });

    test('are cut to the limits', () async {
      await camera.open();
      await camera.setZoom(100);
      expect(camera.value.zoom, 10);
      await camera.setZoom(0);
      expect(camera.value.zoom, 0.5);
      await camera.setExposureOffset(-9);
      expect(camera.value.exposureOffset, -2);
      await camera.focusAt(const Offset(2, -2));
      expect(platform.log.last, 'focus 0, 0');
      expect(() => camera.setZoom(double.nan), throwsArgumentError);
      expect(
        () => camera.setExposureOffset(double.infinity),
        throwsArgumentError,
      );
      expect(() => camera.focusAt(Offset.infinite), throwsArgumentError);
    });

    test('need an open camera', () async {
      final notOpen = throwsCamera(ZxCameraErrorCode.notOpen);
      expect(() => camera.setZoom(2), notOpen);
      expect(() => camera.setTorch(true), notOpen);
      expect(() => camera.setExposureOffset(1), notOpen);
      expect(() => camera.focusAt(Offset.zero), notOpen);
      expect(() => camera.resetFocus(), notOpen);
    });

    test('the device has', () async {
      await camera.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.front),
      );
      await camera.open();
      final unsupported = throwsCamera(ZxCameraErrorCode.unsupported);
      await expectLater(camera.setZoom(2), unsupported);
      await expectLater(camera.setTorch(true), unsupported);
      await expectLater(camera.setExposureOffset(1), unsupported);
      await expectLater(camera.focusAt(Offset.zero), unsupported);
      await expectLater(camera.resetFocus(), unsupported);
      expect(camera.value.zoom, 1);
      expect(camera.value.torch, isFalse);
    });

    test('set while it opens, start with it', () async {
      platform.hold('open');
      final calls = [
        camera.open(),
        camera.setZoom(3),
        camera.setTorch(true),
        camera.setExposureOffset(1),
        camera.focusAt(const Offset(0.25, 0.5)),
      ];
      await pumpEventQueue();
      await platform.release('open');
      await Future.wait(calls);
      expect(platform.log, [
        'open back',
        'start zoom 3, torch, exposure 1, focus 0.5, 0.75',
      ]);
    });

    test('set while it starts, follow', () async {
      platform.hold('start');
      final opened = camera.open();
      await pumpEventQueue();
      await camera.setZoom(3);
      await camera.setTorch(true);
      await camera.setExposureOffset(1);
      await camera.focusAt(const Offset(0.25, 0.5));
      expect(camera.value.zoom, 3);
      await platform.release('start');
      await opened;
      expect(platform.log, [
        ...['open back', 'start', 'zoom 3', 'torch true', 'exposure 1'],
        'focus 0.5, 0.75',
      ]);
      // Once.
      await camera.pause();
      platform.takeLog();
      await camera.resume();
      expect(platform.log, ['start zoom 3, torch, exposure 1']);
    });

    test('set while it starts, and refused', () async {
      platform.hold('start');
      final opened = camera.open();
      await pumpEventQueue();
      await camera.setZoom(3);
      platform.failNext('zoom');
      await platform.release('start');
      await opened;
      expect(camera.value.isRunning, isTrue);
      expect(camera.value.zoom, 1);
    });

    test('set while it starts, one is refused, the others follow', () async {
      platform
        ..hold('start')
        ..failNext('zoom');
      final opened = camera.open();
      await pumpEventQueue();
      await camera.setZoom(3);
      await camera.setTorch(true);
      await camera.focusAt(const Offset(0.25, 0.5));
      await platform.release('start');
      await opened;
      expect(platform.log.sublist(2), [
        ...['zoom 3', 'torch true', 'focus 0.5, 0.75'],
      ]);
    });

    test('set while it is paused, start with it', () async {
      await camera.open();
      await camera.pause();
      await camera.setZoom(3);
      await camera.focusAt(const Offset(0.25, 0.5));
      expect(camera.value.zoom, 3);
      platform.takeLog();
      await camera.resume();
      await camera.pause();
      await camera.resume();
      expect(platform.log, [
        ...['start zoom 3, focus 0.5, 0.75', 'stop back', 'start zoom 3'],
      ]);
    });

    test('a point of the picture before is forgotten', () async {
      await camera.open();
      await camera.pause();
      await camera.focusAt(const Offset(0.25, 0.5));
      await camera.configure(const ZxCameraConfig(preview: false));
      await camera.resume();
      expect(platform.log.last, 'start');
      await camera.pause();
      await camera.focusAt(const Offset(0.25, 0.5));
      await camera.close();
      await camera.open();
      expect(platform.log.last, 'start');
    });

    test('resetFocus forgets the point', () async {
      await camera.open();
      await camera.pause();
      await camera.focusAt(const Offset(0.25, 0.5));
      await camera.resetFocus();
      platform.takeLog();
      await camera.resume();
      expect(platform.log, ['start']);
    });

    group('a lock of focus', () {
      test('is held, told, and given to each start', () async {
        await camera.open();
        platform.takeLog();
        await camera.focusAt(const Offset(0.25, 0.5), lock: true);
        expect(platform.takeLog(), ['lock 0.5, 0.75']);
        expect(camera.value.focusLocked, isTrue);
        await camera.pause();
        await camera.resume();
        expect(platform.takeLog(), ['stop back', 'start lock 0.5, 0.75']);
        await leaveApp();
        await returnToApp();
        expect(platform.log.last, 'start lock 0.5, 0.75');
        expect(camera.value.focusLocked, isTrue);
      });

      test('is given again after an interruption', () async {
        await camera.open();
        await camera.focusAt(const Offset(0.25, 0.5), lock: true);
        platform.takeLog();
        platform.running!.listener
          ..onInterruption(ZxCameraInterruption.inUse)
          ..onInterruption(null);
        await pumpEventQueue();
        expect(platform.takeLog(), contains('lock 0.5, 0.75'));
        // A point to focus on once is not.
        await camera.focusAt(const Offset(0.25, 0.5));
        platform.takeLog();
        platform.running!.listener
          ..onInterruption(ZxCameraInterruption.inUse)
          ..onInterruption(null);
        await pumpEventQueue();
        expect(platform.log.where((call) => call.startsWith('focus')), isEmpty);
      });

      test('set while it opens, starts with it', () async {
        platform.hold('open');
        final calls = [
          camera.open(),
          camera.focusAt(const Offset(0.25, 0.5), lock: true),
        ];
        await pumpEventQueue();
        expect(camera.value.focusLocked, isTrue);
        await platform.release('open');
        await Future.wait(calls);
        expect(platform.log, ['open back', 'start lock 0.5, 0.75']);
      });

      test('ends with focusAt without it, and with resetFocus', () async {
        await camera.open();
        await camera.focusAt(const Offset(0.25, 0.5), lock: true);
        await camera.focusAt(const Offset(0.25, 0.5));
        expect(camera.value.focusLocked, isFalse);
        await camera.pause();
        platform.takeLog();
        await camera.resume();
        expect(platform.takeLog(), ['start']);
        await camera.focusAt(const Offset(0.25, 0.5), lock: true);
        await camera.resetFocus();
        expect(camera.value.focusLocked, isFalse);
        expect(platform.takeLog(), ['lock 0.5, 0.75', 'resetFocus']);
      });

      test('ends with the device, and when it is closed', () async {
        await camera.open();
        await camera.focusAt(const Offset(0.25, 0.5), lock: true);
        await camera.configure(
          const ZxCameraConfig(selector: ZxCameraSelector.front),
        );
        expect(camera.value.focusLocked, isFalse);
        expect(platform.log.last, 'start');
        await camera.configure(const ZxCameraConfig());
        await camera.focusAt(const Offset(0.25, 0.5), lock: true);
        await camera.close();
        expect(camera.value.focusLocked, isFalse);
        await camera.open();
        expect(platform.log.last, 'start');
      });

      test('needs a device that can', () async {
        await camera.configure(
          const ZxCameraConfig(selector: ZxCameraSelector.front),
        );
        platform.hold('open');
        final opened = camera.open();
        await pumpEventQueue();
        // Before the device is known, what it cannot do is left out.
        await camera.focusAt(const Offset(0.25, 0.5), lock: true);
        await platform.release('open');
        await opened;
        expect(camera.value.focusLocked, isFalse);
        expect(platform.log.last, 'start');
        await expectLater(
          camera.focusAt(Offset.zero, lock: true),
          throwsCamera(ZxCameraErrorCode.unsupported),
        );
      });

      test('that the camera refuses is none', () async {
        await camera.open();
        platform.failNext('lock');
        await expectLater(
          camera.focusAt(const Offset(0.25, 0.5), lock: true),
          throwsA(broken),
        );
        expect(camera.value.focusLocked, isFalse);
      });
    });

    test('last over the background', () async {
      await camera.open();
      await camera.setTorch(true);
      await leaveApp();
      platform.takeLog();
      await returnToApp();
      expect(platform.log, ['start torch']);
    });

    test('last until it is closed', () async {
      await camera.open();
      await camera.setZoom(3);
      await camera.close();
      expect(camera.value.zoom, 1);
      platform.takeLog();
      await camera.open();
      expect(platform.log, ['open back', 'start']);
    });

    test('last until it is another device', () async {
      await camera.open();
      await camera.setZoom(3);
      platform.takeLog();
      await camera.configure(const ZxCameraConfig(preview: false));
      expect(platform.takeLog(), ['close back', 'open back', 'start zoom 3']);
      await camera.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.front),
      );
      expect(platform.takeLog(), ['close back', 'open front', 'start']);
      expect(camera.value.zoom, 1);
      await camera.configure(const ZxCameraConfig());
      expect(platform.log.last, 'start');
    });

    test('do not go over to a device like it', () async {
      await camera.open();
      await camera.setZoom(3);
      await camera.setTorch(true);
      await camera.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.device('tele')),
      );
      expect(platform.log.last, 'start');
      expect(camera.value.zoom, 1);
      expect(camera.value.torch, isFalse);
    });

    test('are cut to what another mode can do', () async {
      await camera.open();
      await camera.setZoom(8);
      await camera.setTorch(true);
      await camera.setExposureOffset(1);
      await camera.pause();
      await camera.focusAt(Offset.zero);
      platform.devicesOf[ZxCameraSelector.back] = limited;
      await camera.configure(const ZxCameraConfig(preview: false));
      await camera.resume();
      expect(platform.log.last, 'start zoom 4');
      expect(camera.value.zoom, 4);
    });

    test('closed with it, are forgotten', () async {
      await camera.open();
      platform.takeLog();
      final calls = [camera.setZoom(3), camera.setTorch(true), camera.close()];
      await Future.wait(calls);
      await pumpEventQueue();
      expect(platform.log, ['close back']);
      expect(camera.value, const ZxCameraState());
    });

    test('wait for the new device', () async {
      await camera.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.front),
      );
      await camera.open();
      platform.hold('open');
      final configured = camera.configure(const ZxCameraConfig());
      final zoomed = camera.setZoom(2);
      await pumpEventQueue();
      await platform.release('open');
      await Future.wait([configured, zoomed]);
      expect(platform.log.last, 'start zoom 2');
    });

    test('of a camera that fails are forgotten', () async {
      platform
        ..hold('open')
        ..failNext('open');
      unawaited(expectLater(camera.open(), throwsA(broken)));
      await camera.setZoom(2);
      expect(camera.value.zoom, 2);
      await pumpEventQueue();
      await platform.release('open');
      expect(camera.value.status, ZxCameraStatus.failed);
      expect(camera.value.zoom, 1);
    });

    test('before the device is known, are cut to what it can do', () async {
      await camera.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.front),
      );
      platform.hold('open');
      final opened = camera.open();
      await pumpEventQueue();
      await camera.setZoom(100);
      await camera.setTorch(true);
      await camera.focusAt(Offset.zero);
      await platform.release('open');
      await opened;
      expect(platform.log, ['open front', 'start']);
      expect(camera.value.zoom, 1);
      expect(camera.value.torch, isFalse);
    });

    test('before the device is known, last when it is another one', () async {
      await camera.open();
      await camera.close();
      platform.hold('open');
      final opened = camera.open();
      await pumpEventQueue();
      await camera.setZoom(3);
      final configured = camera.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.device('tele')),
      );
      await platform.release('open');
      await Future.wait([opened, configured]);
      expect(platform.log.last, 'start zoom 3');
    });

    test('in a listener, do not wait for the camera', () async {
      camera.addListener(() {
        if (camera.value.status == ZxCameraStatus.opening) {
          unawaited(camera.setZoom(2));
        }
      });
      await camera.open();
      expect(platform.log, ['open back', 'start zoom 2']);
    });

    test('only the last of many', () async {
      await camera.open();
      await pumpEventQueue();
      platform
        ..takeLog()
        ..hold('zoom');
      final calls = [
        for (var zoom = 2.0; zoom <= 5; zoom++) camera.setZoom(zoom),
      ];
      await pumpEventQueue();
      await platform.release('zoom');
      await Future.wait(calls);
      expect(platform.log, ['zoom 5']);
      platform
        ..takeLog()
        ..hold('zoom');
      final first = camera.setZoom(6);
      await pumpEventQueue();
      final others = [camera.setZoom(7), camera.setZoom(8)];
      await pumpEventQueue();
      await platform.release('zoom');
      await Future.wait([first, ...others]);
      expect(platform.log, ['zoom 6', 'zoom 8']);
      expect(camera.value.zoom, 8);
    });

    test('refused, when there is a newer one', () async {
      await camera.open();
      platform
        ..hold('zoom')
        ..failNext('zoom');
      final first = camera.setZoom(2);
      await pumpEventQueue();
      final second = camera.setZoom(3);
      await platform.release('zoom');
      await Future.wait([first, second]);
      expect(platform.log.last, 'zoom 3');
      expect(camera.value.zoom, 3);
    });

    test('refused, with all that came meanwhile', () async {
      await camera.open();
      platform
        ..hold('zoom')
        ..failNext('zoom 4');
      final first = camera.setZoom(2);
      await pumpEventQueue();
      for (final zoom in [3.0, 4.0]) {
        unawaited(expectLater(camera.setZoom(zoom), throwsA(broken)));
      }
      await platform.release('zoom');
      await first;
      expect(camera.value.zoom, 2);

      platform
        ..hold('zoom')
        ..failNext('zoom 5')
        ..failNext('zoom 6');
      unawaited(expectLater(camera.setZoom(5), throwsA(broken)));
      await pumpEventQueue();
      unawaited(expectLater(camera.setZoom(6), throwsA(broken)));
      await platform.release('zoom');
      expect(platform.log.last, 'zoom 6');
      expect(camera.value.zoom, 2);
    });

    test('refused, stay as they were', () async {
      await camera.open();
      await camera.setZoom(2);
      platform.failNext('zoom');
      await expectLater(camera.setZoom(3), throwsA(broken));
      expect(camera.value.zoom, 2);
      platform.failNext('torch');
      await expectLater(camera.setTorch(true), throwsA(broken));
      expect(camera.value.torch, isFalse);
      platform.failNext('exposure');
      await expectLater(camera.setExposureOffset(1), throwsA(broken));
      expect(camera.value.exposureOffset, 0);
      platform.failNext('focus');
      await expectLater(camera.focusAt(Offset.zero), throwsA(broken));
      expect(camera.value.isRunning, isTrue);
    });

    test('a point refused because the camera went off is no error', () async {
      await camera.open();
      platform
        ..hold('focus')
        ..failNext('focus');
      final set = camera.focusAt(const Offset(0.25, 0.5));
      await pumpEventQueue();
      await camera.pause();
      await platform.release('focus');
      await set;
    });

    test('refused because the camera went off, are kept', () async {
      await camera.open();
      platform
        ..hold('torch')
        ..failNext('torch');
      final set = camera.setTorch(true);
      await pumpEventQueue();
      await camera.pause();
      await platform.release('torch');
      await set;
      expect(camera.value.torch, isTrue);
      platform.takeLog();
      await camera.resume();
      expect(platform.log, ['start torch']);
    });

    test('of one camera do not reach the next one', () async {
      await camera.open();
      platform.hold('zoom');
      final first = camera.setZoom(2);
      await pumpEventQueue();
      final second = camera.setZoom(8);
      await camera.configure(
        const ZxCameraConfig(selector: ZxCameraSelector.front),
      );
      platform.takeLog();
      await platform.release('zoom');
      await Future.wait([first, second]);
      expect(platform.log, isEmpty);
    });

    test('that wait do not reach a camera that is off', () async {
      await camera.open();
      platform
        ..hold('focus')
        ..failNext('focus 0.5, 0.75');
      final first = camera.focusAt(const Offset(0.25, 0.5));
      await pumpEventQueue();
      final second = camera.focusAt(const Offset(0.75, 0.5));
      await camera.pause();
      platform.takeLog();
      await platform.release('focus');
      // Refused because it went off.
      await Future.wait([first, second]);
      expect(platform.log, isEmpty);
      await camera.resume();
      expect(platform.log, ['start focus 0.5, 0.25']);
    });

    test('accepted before an interruption, are given after it', () async {
      await camera.open();
      platform.hold('zoom');
      final zoomed = camera.setZoom(2);
      await pumpEventQueue();
      platform.running!.listener
        ..onInterruption(ZxCameraInterruption.inUse)
        ..onInterruption(null);
      platform.takeLog();
      await platform.release('zoom');
      await zoomed;
      expect(platform.log, contains('zoom 2'));
    });

    test('that are never answered do not block the next camera', () async {
      await camera.open();
      platform.hold('zoom');
      camera.setZoom(2).ignore();
      await pumpEventQueue();
      await camera.close();
      await camera.open();
      platform.takeLog();
      camera.setZoom(3).ignore();
      await pumpEventQueue();
      expect(platform.log, ['zoom 3']);
    });

    test('a point given right before a pause is not lost', () async {
      await camera.open();
      platform
        ..takeLog()
        ..hold('focus');
      unawaited(camera.focusAt(const Offset(0.25, 0.5)));
      await camera.pause();
      platform.releaseAll();
      await camera.resume();
      expect(platform.log.join(), contains('focus 0.5, 0.75'));
    });

    test('the system turns the torch off', () async {
      await camera.open();
      await camera.setTorch(true);
      platform.running!.listener.onTorch(false);
      expect(camera.value.torch, isFalse);
      platform.takeLog();
      await camera.setTorch(true);
      expect(platform.log, ['torch true']);
      platform.running!.listener.onTorch(false);
      await camera.pause();
      platform.takeLog();
      await camera.resume();
      expect(platform.log, ['start']);
    });

    test('a point of the picture is one of the frame', () async {
      await camera.open();
      platform.takeLog();
      await camera.focusAt(const Offset(0.25, 0.125));
      await camera.pause();
      await camera.resume();
      platform.running!.listener.onView(
        const CameraView(
          ZxFrameGeometry(
            width: 1920,
            height: 1080,
            rotation: 180,
            mirrored: true,
          ),
        ),
      );
      await camera.focusAt(const Offset(0.25, 0.125));
      expect(platform.log, [
        ...['focus 0.125, 0.75', 'stop back', 'start', 'focus 0.25, 0.875'],
      ]);
    });
  });

  test('the view changes when the screen turns', () async {
    await camera.open();
    const turned = CameraView(
      ZxFrameGeometry(width: 1920, height: 1080),
      PreviewTexture(7),
    );
    platform.running!.listener.onView(turned);
    expect(camera.value.geometry, turned.geometry);
    expect(cameraView(camera).value, turned);
    // It is still turned when it goes on.
    await camera.pause();
    await camera.resume();
    expect(cameraView(camera).value, turned);
  });

  test('a control does not change the view', () async {
    await camera.open();
    var changes = 0;
    cameraView(camera).addListener(() => changes++);
    await camera.setZoom(2);
    await camera.setTorch(true);
    expect(changes, 0);
  });

  test('the cameras of the device', () async {
    expect(ZxCamera.isSupported, isTrue);
    expect(await ZxCamera.devices(), [back, front]);
    final change = ZxCamera.deviceChanges.first;
    platform.changes.add([back]);
    expect(await change, [back]);
  });

  test('disposed of, it is closed for good', () async {
    await camera.open();
    camera
      ..dispose()
      ..dispose();
    expect(camera.value, const ZxCameraState());
    await camera.close();
    expect(platform.log, ['open back', 'start', 'close back']);
    await expectLater(camera.open(), throwsStateError);
    await expectLater(camera.pause(), throwsStateError);
    await expectLater(camera.resume(), throwsStateError);
    await expectLater(camera.setZoom(1), throwsStateError);
    await expectLater(
      camera.configure(const ZxCameraConfig()),
      throwsStateError,
    );
    expect(camera.images, throwsStateError);
    expect(() => camera.process((_) => 1), throwsStateError);
  });

  // There are no tasks on the web.
  test('the camera is told whether frames are wanted', testOn: 'vm', () async {
    final early = camera.process((frame) => frame.width);
    await camera.open();
    final first = platform.cameras.single;
    expect(first.frames, [true]);
    await early.cancel();
    expect(first.frames, [true, false]);
    final later = camera.process((frame) => frame.width);
    expect(first.frames, [true, false, true]);
    // Another camera is told at once.
    await camera.configure(
      const ZxCameraConfig(resolution: ZxCameraResolution.hd),
    );
    final second = platform.cameras.single;
    expect(second, isNot(first));
    expect(second.frames, [true]);
    await later.cancel();
    expect(second.frames, [true, false]);
    // Also while it is paused.
    await camera.pause();
    final images = camera.images().listen((_) {});
    expect(second.frames, [true, false, true]);
    await images.cancel();
    expect(second.frames, [true, false, true, false]);
  });

  test('where there is no implementation', () async {
    CameraPlatform.replacement = const _Nowhere();
    final unsupported = throwsCamera(ZxCameraErrorCode.unsupported);
    await expectLater(camera.open(), unsupported);
    expect(camera.value.error!.code, ZxCameraErrorCode.unsupported);
  });
}

final class _Nowhere implements CameraPlatform {
  const _Nowhere();

  static Never get _unsupported =>
      throw const ZxCameraException(ZxCameraErrorCode.unsupported);

  @override
  bool get isSupported => false;

  @override
  bool get stopsInBackground => false;

  @override
  Future<List<ZxCameraDevice>> devices() async => const [];

  @override
  Stream<List<ZxCameraDevice>> get deviceChanges => const Stream.empty();

  @override
  Future<ZxCameraPermission> checkPermission() async => _unsupported;

  @override
  Future<ZxCameraPermission> requestPermission() async => _unsupported;

  @override
  Future<void> openSettings() async => _unsupported;

  @override
  Future<PlatformCamera> open(
    ZxCameraConfig config,
    int session,
    PlatformCameraListener listener,
  ) async => _unsupported;
}
