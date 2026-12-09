@TestOn('vm') // The messages have numbers of 64 bits.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/src/core/core.dart';
import 'package:zx_camera/src/platform/camera_platform.dart';
import 'package:zx_camera/src/platform/messages.g.dart';
import 'package:zx_camera/src/platform/pigeon_camera_platform.dart';
import 'package:zx_camera/zx_camera.dart';

final _device = DeviceMessage(
  id: 'back',
  name: 'Back',
  facing: FacingMessage.back,
  modes: [
    ModeMessage(width: 1920, height: 1080, minFrameRate: 15, maxFrameRate: 60),
  ],
  minZoom: 0.5,
  maxZoom: 10,
  lensZooms: [0.5, 1],
  hasTorch: true,
  canFocus: true,
  canLockFocus: true,
  minExposureOffset: -2,
  maxExposureOffset: 2,
);

const _knownDevice = ZxCameraDevice(
  id: 'back',
  name: 'Back',
  facing: ZxCameraFacing.back,
  modes: [
    ZxCameraMode(width: 1920, height: 1080, minFrameRate: 15, maxFrameRate: 60),
  ],
  minZoom: 0.5,
  maxZoom: 10,
  lensZooms: [0.5, 1],
  hasTorch: true,
  canFocus: true,
  canLockFocus: true,
  minExposureOffset: -2,
  maxExposureOffset: 2,
);

ViewMessage _view({int? texture}) => ViewMessage(
  width: 1920,
  height: 1080,
  rotation: 90,
  mirrored: true,
  texture: texture,
  textureRotation: 270,
  textureMirrored: true,
);

const _geometry = ZxFrameGeometry(
  width: 1920,
  height: 1080,
  rotation: 90,
  mirrored: true,
);

final class _Listener implements PlatformCameraListener {
  final List<Object?> events = [];

  @override
  void onError(ZxCameraException error) =>
      events.add((error.code, error.message));

  @override
  void onInterruption(ZxCameraInterruption? interruption) =>
      events.add(interruption);

  @override
  void onTorch(bool on) => events.add(on);

  @override
  void onView(CameraView view) => events.add(view);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const codec = ZxCameraHostApi.pigeonChannelCodec;
  const prefix = 'dev.flutter.pigeon.zx_camera';

  late List<List<Object?>> calls;
  final mocked = <String>{};

  /// The platform answers [call] with a reply of pigeon: a value, or an error.
  void on(String call, [List<Object?> reply = const [null]]) {
    mocked.add(call);
    messenger.setMockDecodedMessageHandler<Object?>(
      BasicMessageChannel('$prefix.ZxCameraHostApi.$call', codec),
      (arguments) async {
        calls.add([call, ...?(arguments as List<Object?>?)]);
        return reply;
      },
    );
  }

  /// The platform calls Dart.
  Future<void> tell(String call, List<Object?> arguments) =>
      messenger.handlePlatformMessage(
        '$prefix.ZxCameraFlutterApi.$call',
        codec.encodeMessage(arguments),
        (_) {},
      );

  late PigeonCameraPlatform platform;
  setUp(() {
    calls = [];
    platform = PigeonCameraPlatform();
    on('reset');
    on('open', [OpenedMessage(device: _device, view: _view(texture: 5))]);
  });
  tearDown(() {
    for (final call in mocked) {
      messenger.setMockDecodedMessageHandler<Object?>(
        BasicMessageChannel('$prefix.ZxCameraHostApi.$call', codec),
        null,
      );
    }
    mocked.clear();
    ZxCameraFlutterApi.setUp(null);
  });

  Matcher throwsCamera(ZxCameraErrorCode code, String? message) => throwsA(
    isA<ZxCameraException>()
        .having((error) => error.code, 'code', code)
        .having((error) => error.message, 'message', message),
  );

  test('devices', () async {
    on('devices', [
      [_device],
    ]);
    expect(await platform.devices(), [_knownDevice]);
  });

  test('changes of the devices', () async {
    on('watchDevices');
    final changes = <List<ZxCameraDevice>>[];
    final subscription = platform.deviceChanges.listen(changes.add);
    final second = platform.deviceChanges.listen((_) {});
    await pumpEventQueue();
    await tell('devicesChanged', [
      [_device],
    ]);
    await pumpEventQueue();
    expect(changes, [
      [_knownDevice],
    ]);
    await subscription.cancel();
    await second.cancel();
    await pumpEventQueue();
    expect(calls, [
      ['watchDevices', true],
      ['watchDevices', false],
    ]);
  });

  test('permissions', () async {
    on('checkPermission', [PermissionMessage.denied]);
    on('requestPermission', [PermissionMessage.blocked]);
    on('openSettings');
    expect(await platform.checkPermission(), ZxCameraPermission.denied);
    expect(await platform.requestPermission(), ZxCameraPermission.blocked);
    await platform.openSettings();
    on('checkPermission', [PermissionMessage.granted]);
    expect(await platform.checkPermission(), ZxCameraPermission.granted);
  });

  test('opens', () async {
    final camera = await platform.open(
      const ZxCameraConfig(
        resolution: ZxCameraResolution.hd,
        frameRate: ZxFrameRate.range(15, 30),
        mirror: ZxMirror.always,
        preview: false,
        matchPreviewColors: false,
      ),
      1234567890123,
      _Listener(),
    );
    expect(camera.device, _knownDevice);
    expect(
      camera.view,
      const CameraView(
        _geometry,
        PreviewTexture(5, rotation: 270, mirrored: true),
      ),
    );
    expect(calls, [
      ['reset'],
      [
        'open',
        1,
        OpenMessage(
          session: 1234567890123,
          functions: platformFunctions(),
          facing: FacingMessage.back,
          width: 1280,
          height: 720,
          minFrameRate: 15,
          maxFrameRate: 30,
          mirror: MirrorMessage.always,
          preview: false,
          matchPreviewColors: false,
        ),
      ],
    ]);
  });

  test('opens a device, and another one', () async {
    await platform.open(
      const ZxCameraConfig(
        selector: ZxCameraSelector.device('usb'),
        mirror: ZxMirror.never,
      ),
      1,
      _Listener(),
    );
    await platform.open(
      const ZxCameraConfig(selector: ZxCameraSelector.front),
      2,
      _Listener(),
    );
    expect(calls.map((call) => call.first), ['reset', 'open', 'open']);
    final [first, second] = [
      for (final call in calls.skip(1)) call[2]! as OpenMessage,
    ];
    expect([calls[1][1], calls[2][1]], [1, 2]);
    expect((first.facing, first.device), (null, 'usb'));
    expect(first.mirror, MirrorMessage.never);
    expect((second.facing, second.device), (FacingMessage.front, null));
    expect(second.mirror, MirrorMessage.front);
    // The default.
    expect(second.matchPreviewColors, isTrue);
  });

  test('controls', () async {
    for (final call in [
      ...['start', 'stop', 'close', 'setZoom', 'setTorch'],
      ...['setExposureOffset', 'focusAt', 'resetFocus'],
    ]) {
      on(call);
    }
    final camera = await platform.open(const ZxCameraConfig(), 1, _Listener());
    calls.clear();
    await camera.start(
      const CameraControls(
        zoom: 2,
        torch: true,
        exposureOffset: -1,
        focus: Offset(0.25, 0.75),
        lockFocus: true,
      ),
    );
    await camera.start(
      const CameraControls(zoom: 1, torch: false, exposureOffset: 0),
    );
    await camera.setZoom(3);
    await camera.setTorch(true);
    await camera.setExposureOffset(0.5);
    await camera.focusAt(const Offset(0.5, 1));
    await camera.focusAt(const Offset(0.5, 0.5), lock: true);
    await camera.resetFocus();
    await camera.stop();
    await camera.close();
    expect(calls, [
      [
        'start',
        1,
        ControlsMessage(
          zoom: 2,
          torch: true,
          exposureOffset: -1,
          focus: PointMessage(x: 0.25, y: 0.75),
          lockFocus: true,
        ),
      ],
      [
        'start',
        1,
        ControlsMessage(
          zoom: 1,
          torch: false,
          exposureOffset: 0,
          lockFocus: false,
        ),
      ],
      ['setZoom', 1, 3.0],
      ['setTorch', 1, true],
      ['setExposureOffset', 1, 0.5],
      ['focusAt', 1, PointMessage(x: 0.5, y: 1), false],
      ['focusAt', 1, PointMessage(x: 0.5, y: 0.5), true],
      ['resetFocus', 1],
      ['stop', 1],
      ['close', 1],
    ]);
  });

  test('events go to their camera, until it is closed', () async {
    on('close');
    final listener = _Listener();
    final other = _Listener();
    final camera = await platform.open(const ZxCameraConfig(), 1, listener);
    await platform.open(const ZxCameraConfig(), 2, other);
    await tell('viewChanged', [1, _view()]);
    for (final interruption in [...InterruptionMessage.values, null]) {
      await tell('interrupted', [1, interruption]);
    }
    await tell('torchChanged', [1, true]);
    for (final error in ErrorMessage.values) {
      await tell('failed', [1, error, 'why']);
    }
    await tell('failed', [1, ErrorMessage.failed, null]);
    expect(listener.events, [
      const CameraView(_geometry),
      ZxCameraInterruption.background,
      ZxCameraInterruption.inUse,
      ZxCameraInterruption.multitasking,
      ZxCameraInterruption.systemPressure,
      null,
      true,
      (ZxCameraErrorCode.permissionDenied, 'why'),
      (ZxCameraErrorCode.notFound, 'why'),
      (ZxCameraErrorCode.disconnected, 'why'),
      (ZxCameraErrorCode.unsupported, 'why'),
      (ZxCameraErrorCode.failed, 'why'),
      (ZxCameraErrorCode.failed, null),
    ]);
    expect(other.events, isEmpty);

    listener.events.clear();
    await camera.close();
    await tell('torchChanged', [1, false]);
    expect(listener.events, isEmpty);
  });

  test('events of before a hot restart go to nobody', () async {
    final reset = Completer<void>();
    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel('$prefix.ZxCameraHostApi.reset', codec),
      (_) async {
        await reset.future;
        return const [null];
      },
    );
    final listener = _Listener();
    final opened = platform.open(const ZxCameraConfig(), 1, listener);
    await pumpEventQueue();
    await tell('failed', [1, ErrorMessage.disconnected, null]);
    reset.complete();
    await opened;
    expect(listener.events, isEmpty);
    await tell('torchChanged', [1, true]);
    expect(listener.events, [true]);
  });

  test('events come while the camera is being opened', () async {
    final listener = _Listener();
    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel('$prefix.ZxCameraHostApi.open', codec),
      (_) async {
        await tell('failed', [1, ErrorMessage.disconnected, null]);
        return [OpenedMessage(device: _device, view: _view())];
      },
    );
    await platform.open(const ZxCameraConfig(), 1, listener);
    expect(listener.events, [(ZxCameraErrorCode.disconnected, null)]);
  });

  test('errors', () async {
    for (final code in ErrorMessage.values) {
      on('open', [code.name, 'why', null]);
      await expectLater(
        platform.open(const ZxCameraConfig(), 1, _Listener()),
        throwsCamera(ZxCameraErrorCode.values.byName(code.name), 'why'),
      );
    }
    on('open', ['java.lang.IllegalStateException', 'why', null]);
    final listener = _Listener();
    await expectLater(
      platform.open(const ZxCameraConfig(), 1, listener),
      throwsCamera(ZxCameraErrorCode.failed, 'why'),
    );
    await tell('torchChanged', [calls.last[1], true]);
    expect(listener.events, isEmpty);
  });

  test('nobody answers', () async {
    await expectLater(
      platform.devices(),
      throwsA(
        isA<ZxCameraException>().having(
          (error) => error.code,
          'code',
          ZxCameraErrorCode.unsupported,
        ),
      ),
    );
  });

  test('only computers run cameras in the background', () {
    expect(platform.isSupported, isTrue);
    final stops = {
      for (final target in TargetPlatform.values)
        target: () {
          debugDefaultTargetPlatformOverride = target;
          try {
            return platform.stopsInBackground;
          } finally {
            debugDefaultTargetPlatformOverride = null;
          }
        }(),
    };
    expect(stops[TargetPlatform.android], isTrue);
    expect(stops[TargetPlatform.iOS], isTrue);
    expect(stops[TargetPlatform.macOS], isFalse);
    expect(stops[TargetPlatform.windows], isFalse);
    expect(stops[TargetPlatform.linux], isFalse);
  });
}
