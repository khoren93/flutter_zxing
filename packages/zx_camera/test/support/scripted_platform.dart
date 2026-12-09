import 'dart:async';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart' show pumpEventQueue;
import 'package:zx_camera/src/core/core.dart';
import 'package:zx_camera/src/platform/camera_platform.dart';
import 'package:zx_camera/zx_camera.dart';

const back = ZxCameraDevice(
  id: 'back',
  name: 'Back',
  facing: ZxCameraFacing.back,
  minZoom: 0.5,
  maxZoom: 10,
  hasTorch: true,
  canFocus: true,
  canLockFocus: true,
  minExposureOffset: -2,
  maxExposureOffset: 2,
);

const front = ZxCameraDevice(
  id: 'front',
  name: 'Front',
  facing: ZxCameraFacing.front,
);

/// Like [back], another one.
const tele = ZxCameraDevice(
  id: 'tele',
  name: 'Tele',
  facing: ZxCameraFacing.back,
  minZoom: 0.5,
  maxZoom: 10,
  hasTorch: true,
);

/// [back] in a mode in which it can do less.
const limited = ZxCameraDevice(
  id: 'back',
  name: 'Back',
  facing: ZxCameraFacing.back,
  maxZoom: 4,
);

const geometry = ZxFrameGeometry(width: 1920, height: 1080, rotation: 90);
const texture = PreviewTexture(7, rotation: 90);

const broken = ZxCameraException(ZxCameraErrorCode.failed, 'broken');

/// A platform that writes down what it is asked to do, does it when it is told
/// to, and insists on being asked the way `CameraPlatform` promises.
final class ScriptedPlatform implements CameraPlatform {
  final List<String> log = [];
  final Map<String, Completer<void>> _held = {};
  final Map<String, Object> _errors = {};
  final StreamController<List<ZxCameraDevice>> changes =
      StreamController.broadcast();

  final Map<ZxCameraSelector, ZxCameraDevice> devicesOf = {
    ZxCameraSelector.back: back,
    ZxCameraSelector.front: front,
    const ZxCameraSelector.device('tele'): tele,
  };

  /// Those that were opened and not closed.
  final List<ScriptedCamera> cameras = [];

  ScriptedCamera? running;

  @override
  bool stopsInBackground = true;

  @override
  bool isSupported = true;

  ZxCameraPermission permission = ZxCameraPermission.granted;
  ZxCameraPermission answer = ZxCameraPermission.granted;

  /// What it should not have been asked to do.
  final List<String> violations = [];

  void insist(bool condition, String otherwise) {
    if (!condition) {
      violations.add(otherwise);
    }
  }

  /// The calls since the last time.
  List<String> takeLog() {
    final calls = log.toList();
    log.clear();
    return calls;
  }

  /// Calls of this name wait until [release].
  void hold(String call) => _held[call] = Completer();

  Future<void> release(String call) async {
    _held.remove(call)!.complete();
    await pumpEventQueue();
  }

  void releaseAll() {
    for (final held in _held.values) {
      held.complete();
    }
    _held.clear();
  }

  /// What every call waits for.
  Future<void> Function()? delay;

  void forgetErrors() => _errors.clear();

  /// The next call of this name, or this one of the [log], fails.
  void failNext(String call, [Object error = broken]) => _errors[call] = error;

  Future<void> _do(String call, [Object? details]) async {
    final entry = details == null ? call : '$call $details';
    log.add(entry);
    await _held[call]?.future;
    await delay?.call();
    final error = _errors.remove(entry) ?? _errors.remove(call);
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<List<ZxCameraDevice>> devices() async => const [back, front];

  @override
  Stream<List<ZxCameraDevice>> get deviceChanges => changes.stream;

  @override
  Future<ZxCameraPermission> checkPermission() async {
    await _held['check']?.future;
    if (_errors.remove('check') case final error?) {
      throw error;
    }
    return permission;
  }

  @override
  Future<ZxCameraPermission> requestPermission() async {
    await _do('request');
    return permission = answer;
  }

  @override
  Future<void> openSettings() => _do('settings');

  @override
  Future<PlatformCamera> open(
    ZxCameraConfig config,
    int session,
    PlatformCameraListener listener,
  ) async {
    insist(running == null, 'open while a camera runs');
    final device = devicesOf[config.selector]!;
    final camera = ScriptedCamera(this, device, session, listener);
    opening = camera;
    await _do('open', device.id);
    cameras.add(camera);
    return camera;
  }

  /// The last one asked for.
  ScriptedCamera? opening;
}

final class ScriptedCamera implements PlatformCamera {
  ScriptedCamera(this._platform, this.device, this._session, this.listener);

  final ScriptedPlatform _platform;
  final int _session;
  final PlatformCameraListener listener;
  bool _closed = false;

  /// What it was told about frames, in order: not in the log, which is about
  /// what the camera does.
  final List<bool> frames = [];

  @override
  final ZxCameraDevice device;

  @override
  CameraView get view => const CameraView(geometry, texture);

  @override
  Future<void> start(CameraControls controls) async {
    _platform
      ..insist(!_closed, 'start of a closed camera')
      ..insist(_platform.running == null, 'start while a camera runs');
    _platform.running = this;
    try {
      await _platform._do('start', describe(controls));
    } on Object {
      _platform.running = null;
      rethrow;
    }
  }

  @override
  Future<void> stop() async {
    _platform.insist(_platform.running == this, 'stop of a camera that is off');
    await _platform._do('stop', device.id);
    _platform.running = null;
  }

  @override
  Future<void> close() async {
    _platform.insist(!_closed, 'close of a closed camera');
    _closed = true;
    _platform.cameras.remove(this);
    endSession(_session);
    try {
      await _platform._do('close', device.id);
    } finally {
      if (_platform.running == this) {
        _platform.running = null;
      }
    }
  }

  @override
  Future<void> setFrames(bool wanted) async {
    _platform.insist(!_closed, 'frames of a closed camera');
    frames.add(wanted);
  }

  @override
  Future<void> setZoom(double zoom) => _set('zoom', number(zoom));

  @override
  Future<void> setTorch(bool on) => _set('torch', on);

  @override
  Future<void> setExposureOffset(double offset) =>
      _set('exposure', number(offset));

  @override
  Future<void> focusAt(Offset point, {bool lock = false}) =>
      _set(lock ? 'lock' : 'focus', place(point));

  @override
  Future<void> resetFocus() => _set('resetFocus');

  Future<void> _set(String call, [Object? value]) {
    _platform.insist(
      _platform.running == this,
      'a control of a camera that is off',
    );
    return _platform._do(call, value);
  }
}

/// Controls other than those of a camera that was just opened.
String? describe(CameraControls controls) {
  final focus = controls.focus;
  final changed = [
    if (controls.zoom != 1) 'zoom ${number(controls.zoom)}',
    if (controls.torch) 'torch',
    if (controls.exposureOffset != 0)
      'exposure ${number(controls.exposureOffset)}',
    if (focus != null)
      '${controls.lockFocus ? 'lock' : 'focus'} ${place(focus)}',
  ];
  return changed.isEmpty ? null : changed.join(', ');
}

/// The same text on the VM and on the web.
String number(double value) =>
    value == value.truncate() ? '${value.truncate()}' : '$value';

String place(Offset point) => '${number(point.dx)}, ${number(point.dy)}';
