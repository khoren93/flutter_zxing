import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../core/core.dart';
import '../platform/camera_platform.dart';
import 'app_visibility.dart';
import 'camera_config.dart';
import 'camera_device.dart';
import 'camera_exception.dart';
import 'camera_permission.dart';
import 'camera_state.dart';
import 'camera_turns.dart';
import 'latest_call.dart';

enum _Wish { closed, open, paused }

/// Brings a camera of the platform to what the app asked for, as far as the
/// system allows.
///
/// The calls of the app and the events of the system only note what has
/// changed. [_settle] then takes one step after the other until there is
/// nothing left to do.
final class CameraRunner implements TurnTaker {
  /// Creates a runner of a closed camera.
  CameraRunner(this._config, this._createSession);

  final int Function() _createSession;

  final ValueNotifier<ZxCameraState> _state = ValueNotifier(
    const ZxCameraState(),
  );
  final ValueNotifier<CameraView?> _view = ValueNotifier(null);

  /// What the camera does.
  ValueListenable<ZxCameraState> get state => _state;

  /// What the preview shows: nothing is known while it is `null`, and there is
  /// no picture while it has no texture.
  ValueListenable<CameraView?> get view => _view;

  final CameraTurns _turns = CameraTurns.instance;
  final AppVisibility _visibility = AppVisibility.instance;
  CameraPlatform get _platform => CameraPlatform.instance;

  // What the app asked for.

  ZxCameraConfig _config;
  _Wish _wish = _Wish.closed;

  final _Setting<double> _zoom = _Setting(
    1,
    isSupported: (device) => device.minZoom < device.maxZoom,
    cut: (device, zoom) => zoom.clamp(device.minZoom, device.maxZoom),
    give: (camera, zoom) => camera.setZoom(zoom),
  );
  final _Setting<bool> _torch = _Setting(
    false,
    isSupported: (device) => device.hasTorch,
    cut: (device, on) => on && device.hasTorch,
    give: (camera, on) => camera.setTorch(on),
  );
  final _Setting<double> _exposureOffset = _Setting(
    0,
    isSupported: (device) =>
        device.minExposureOffset < device.maxExposureOffset,
    cut: (device, offset) =>
        offset.clamp(device.minExposureOffset, device.maxExposureOffset),
    give: (camera, offset) => camera.setExposureOffset(offset),
  );
  late final List<_Setting<Object>> _settings = [
    _zoom,
    _torch,
    _exposureOffset,
  ];

  /// What to focus on next, if the app asked for something: a point of the
  /// picture, or what the camera chooses; with `lock`, to hold it there.
  ({Offset? point, bool lock})? _focus;

  /// The point of the picture focus and exposure are locked on, while they
  /// are: given again to each run of the camera.
  Offset? _lock;

  // What there is.

  _Opened? _opened;

  /// The device whose settings these are.
  String? _device;

  /// The device that was opened last.
  ZxCameraDevice? _lastDevice;

  /// The device that was disconnected, while the camera waits for it.
  ZxCameraDevice? _gone;
  StreamSubscription<List<ZxCameraDevice>>? _deviceWatch;

  /// What the app asked for when the camera failed for the permission: the
  /// camera comes back to it when the user allows it meanwhile.
  _Wish? _wishBeforeDenial;
  ZxCameraException? _error;
  bool _hasPicture = false;

  bool _busy = false;
  Future<void> _idle = Future.value();

  /// Completes at the next change.
  Completer<void> _change = Completer();

  /// A question to the user that has no answer yet.
  static Future<ZxCameraPermission>? _question;

  /// The question whose answer matters to this camera, unless it was yes.
  Future<ZxCameraPermission>? _asked;

  /// Whether a task wants frames.
  bool _framesWanted = false;

  /// Tells the camera whether a task wants frames: it makes them only then.
  set framesWanted(bool wanted) {
    if (wanted != _framesWanted) {
      _framesWanted = wanted;
      if (_opened case final opened? when !opened.isFinished) {
        opened.giveFrames(wanted);
      }
    }
  }

  /// See `ZxCamera.config`.
  ZxCameraConfig get config => _config;

  /// See `ZxCamera.open`.
  Future<void> open() {
    _stopWaitingForPermission();
    _visibility
      ..removeListener(_changed)
      ..addListener(_changed);
    _error = null;
    _wish = _Wish.open;
    // A camera that waits for its device lets the others run meanwhile.
    if (_gone == null) {
      _turns.ask(this);
    }
    return _settled();
  }

  /// See `ZxCamera.configure`.
  Future<void> configure(ZxCameraConfig config) {
    if (config != _config) {
      // Another device is asked for: if it is unplugged while it opens, the
      // camera does not wait for the one it had.
      if (config.selector != _config.selector) {
        _lastDevice = null;
      }
      _config = config;
      _focus = null;
      _lock = null;
      for (final setting in _settings) {
        setting.isOfConfig = false;
      }
      // Another device may be asked for.
      if (_gone != null) {
        _stopWaiting();
        if (_wish == _Wish.open) {
          _turns.ask(this);
        }
      }
    }
    return _settled();
  }

  /// See `ZxCamera.pause`.
  Future<void> pause() {
    if (_wish == _Wish.open) {
      _wish = _Wish.paused;
      _turns.leave(this);
    }
    return _settled();
  }

  /// See `ZxCamera.resume`.
  Future<void> resume() => _wish == _Wish.paused ? open() : _settled();

  /// See `ZxCamera.close`.
  Future<void> close() {
    _stopWaitingForPermission();
    _error = null;
    _end();
    return _settled();
  }

  /// Comes back to [wish] when the app is in front of the user again, if the
  /// user allowed the camera meanwhile, as in the settings.
  void _waitForPermission(_Wish wish) {
    _wishBeforeDenial = wish;
    _visibility
      ..removeListener(_lookAtPermission)
      ..addListener(_lookAtPermission);
  }

  void _stopWaitingForPermission() {
    _wishBeforeDenial = null;
    _visibility.removeListener(_lookAtPermission);
  }

  Future<void> _lookAtPermission() async {
    final wish = _wishBeforeDenial;
    if (wish == null || !_visibility.isInFront) {
      return;
    }
    final ZxCameraPermission permission;
    try {
      permission = await _platform.checkPermission();
    } on Object {
      return;
    }
    // The app may have asked for something else meanwhile.
    if (_wishBeforeDenial != wish || permission != ZxCameraPermission.granted) {
      return;
    }
    _stopWaitingForPermission();
    _visibility
      ..removeListener(_changed)
      ..addListener(_changed);
    _error = null;
    _wish = wish;
    if (wish == _Wish.open && _gone == null) {
      _turns.ask(this);
    }
    _changed();
  }

  void _end() {
    _wish = _Wish.closed;
    _opened?.isFinished = true;
    _visibility.removeListener(_changed);
    _turns.leave(this);
    _asked = null;
    _device = null;
    _lastDevice = null;
    _stopWaiting();
    _focus = null;
    _lock = null;
    for (final setting in _settings) {
      setting.reset();
    }
  }

  /// The device of the camera was disconnected: the camera is closed, and
  /// opened again when the device is back.
  void _waitFor(ZxCameraDevice device) {
    _gone = device;
    _opened?.isFinished = true;
    _turns.leave(this);
    _deviceWatch ??= _platform.deviceChanges.listen(_onDevices);
    _changed();
  }

  void _onDevices(List<ZxCameraDevice> devices) {
    final gone = _gone;
    if (gone == null) {
      return;
    }
    // A camera chosen by where it looks takes such a one: the same camera on
    // another port has another identifier.
    final byFacing = _config.selector.id == null;
    if (devices.any(
      (device) =>
          device.id == gone.id || byFacing && device.facing == gone.facing,
    )) {
      _stopWaiting();
      if (_wish == _Wish.open) {
        _turns.ask(this);
      }
      _changed();
    }
  }

  void _stopWaiting() {
    _gone = null;
    _deviceWatch?.cancel().ignore();
    _deviceWatch = null;
  }

  // Controls.

  /// See `ZxCamera.setZoom`.
  Future<void> setZoom(double zoom) => _set(_zoom, _finite(zoom, 'zoom'));

  /// See `ZxCamera.setTorch`.
  Future<void> setTorch(bool on) => _set(_torch, on);

  /// See `ZxCamera.setExposureOffset`.
  Future<void> setExposureOffset(double offset) =>
      _set(_exposureOffset, _finite(offset, 'offset'));

  /// See `ZxCamera.focusAt`.
  Future<void> focusAt(Offset point, {bool lock = false}) {
    _finite(point.dx + point.dy, 'point');
    return _focusOn(
      Offset(point.dx.clamp(0, 1), point.dy.clamp(0, 1)),
      lock: lock,
    );
  }

  /// See `ZxCamera.resetFocus`.
  Future<void> resetFocus() => _focusOn(null, lock: false);

  static double _finite(double value, String name) => value.isFinite
      ? value
      : throw ArgumentError.value(value, name, 'not finite');

  /// The device, if it is known. Throws if there is none, or if it cannot.
  ZxCameraDevice? _deviceThat(bool Function(ZxCameraDevice device) can) {
    if (_wish == _Wish.closed) {
      throw ZxCameraException(
        ZxCameraErrorCode.notOpen,
        _error == null ? null : 'It has failed: $_error',
      );
    }
    final device = _current?.camera.device;
    if (device != null && !can(device)) {
      throw const ZxCameraException(
        ZxCameraErrorCode.unsupported,
        'The device cannot do this.',
      );
    }
    return device;
  }

  Future<void> _set<T extends Object>(_Setting<T> setting, T value) async {
    final device = _deviceThat(setting.isSupported);
    setting
      ..value = device == null ? value : setting.cut(device, value)
      ..isOfConfig = true;
    _publish();
    await _give(setting);
  }

  Future<void> _focusOn(Offset? point, {required bool lock}) async {
    _deviceThat((device) => lock ? device.canLockFocus : device.canFocus);
    _focus = (point: point, lock: lock);
    if (_lock != (lock ? point : null)) {
      _lock = lock ? point : null;
      _publish();
    }
    await _giveFocus();
  }

  /// Gives [setting] to the camera if it runs: it gets all of them when it
  /// starts.
  Future<void> _give(_Setting<Object> setting) async {
    final run = _run;
    await run?.opened.make(setting, () async {
      final value = setting.value;
      if (_run != run || run.given[setting] == value) {
        return;
      }
      try {
        await setting.giveTo(run.opened.camera, value);
      } on Object {
        if (_run != run) {
          return;
        }
        if (setting.value == value) {
          setting.value = run.given[setting] ?? setting.initial;
          _publish();
        }
        rethrow;
      }
      run.given[setting] = value;
    });
  }

  Future<void> _giveFocus() async {
    final run = _run;
    await run?.opened.make(#focus, () async {
      final focus = _focus;
      if (_run != run || focus == null) {
        return;
      }
      _focus = null;
      final opened = run.opened;
      try {
        await switch (focus.point) {
          null => opened.camera.resetFocus(),
          final point => opened.camera.focusAt(
            opened.toFrame(point),
            lock: focus.lock,
          ),
        };
        run.lock = focus.lock ? focus.point : null;
      } on Object {
        if (_run != run) {
          return;
        }
        // A lock that did not take is no lock.
        if (focus.lock && _lock == focus.point && _focus == null) {
          _lock = null;
          _publish();
        }
        rethrow;
      }
    });
  }

  /// Gives the camera what it does not have. It runs without what it refuses.
  void _giveAll() {
    final device = _current?.camera.device;
    for (final setting in _settings) {
      if (device != null && setting.isSupported(device)) {
        _give(setting).ignore();
      }
    }
    // A run that came after an interruption has lost the lock.
    if (_lock case final lock?
        when _focus == null && _run != null && _run!.lock != lock) {
      _focus = (point: lock, lock: true);
    }
    _giveFocus().ignore();
  }

  // Changes.

  /// The camera that was opened as the app asked for.
  _Opened? get _current {
    final opened = _opened;
    return opened == null || opened.isFinished || opened.config != _config
        ? null
        : opened;
  }

  /// That of the current camera.
  _Run? get _run => _current?.run;

  bool get _isInBackground =>
      _platform.stopsInBackground && _visibility.isHidden;

  bool get _mayRun =>
      _wish == _Wish.open &&
      _gone == null &&
      !_isInBackground &&
      _turns.isNext(this);

  /// Also a paused camera is opened again when its config has changed.
  bool get _mayOpen =>
      _mayRun || _wish == _Wish.paused && _gone == null && !_isInBackground;

  @override
  void onTurn() => _changed();

  void _changed() {
    _publish();
    unawaited(_settle());
  }

  /// Completes when the camera does what the app asked for, or cannot.
  Future<void> _settled() async {
    final isClosed = _wish == _Wish.closed;
    _publish();
    await _settle();
    if (_error case final error? when !isClosed) {
      throw error;
    }
  }

  void _fail(Object error) {
    if (_wish == _Wish.closed) {
      return;
    }
    final exception = switch (error) {
      final ZxCameraException exception => exception,
      _ => ZxCameraException(ZxCameraErrorCode.failed, '$error'),
    };
    // Unplugged after it was open: it comes back with its device.
    if (exception.code == ZxCameraErrorCode.disconnected &&
        _lastDevice != null) {
      _waitFor(_lastDevice!);
      return;
    }
    final wish = _wish;
    _error = exception;
    _end();
    if (exception.code == ZxCameraErrorCode.permissionDenied) {
      _waitForPermission(wish);
    }
    _changed();
  }

  void _publish() {
    final current = _current;
    final (status, interruption) = _status();
    _hasPicture = switch (status) {
      ZxCameraStatus.running => true,
      ZxCameraStatus.opening => _hasPicture && current != null,
      ZxCameraStatus.paused =>
        _hasPicture && current != null && !_isInBackground,
      _ => false,
    };
    _view.value = current == null
        ? null
        : CameraView(
            current.view.geometry,
            _hasPicture ? current.view.texture : null,
          );
    // Last: the app may call the camera from here.
    _state.value = ZxCameraState(
      status: status,
      device: current?.camera.device,
      geometry: current?.view.geometry,
      zoom: _zoom.value,
      torch: _torch.value,
      exposureOffset: _exposureOffset.value,
      focusLocked: _lock != null,
      interruption: interruption,
      error: _error,
    );
    _change.complete();
    _change = Completer();
  }

  (ZxCameraStatus, ZxCameraInterruption?) _status() {
    if (_error != null) {
      return (ZxCameraStatus.failed, null);
    }
    switch (_wish) {
      case _Wish.closed:
        return (ZxCameraStatus.closed, null);
      case _Wish.paused:
        return (ZxCameraStatus.paused, null);
      case _Wish.open:
        final interruption = _gone != null
            ? ZxCameraInterruption.disconnected
            : _isInBackground
            ? ZxCameraInterruption.background
            : !_turns.isNext(this)
            ? ZxCameraInterruption.otherCamera
            : _current?.interruption;
        return (
          interruption != null
              ? ZxCameraStatus.interrupted
              : _run != null
              ? ZxCameraStatus.running
              : ZxCameraStatus.opening,
          interruption,
        );
    }
  }

  // Steps.

  Future<void> _settle() {
    if (!_busy) {
      _busy = true;
      _idle = _takeSteps();
    }
    return _idle;
  }

  Future<void> _takeSteps() async {
    // Not before `_idle` is set.
    await null;
    for (var step = _nextStep(); step != null; step = _nextStep()) {
      try {
        await step();
      } on Object catch (error) {
        _fail(error);
      }
      _publish();
    }
    _busy = false;
  }

  Future<void> Function()? _nextStep() {
    final opened = _opened;
    if (opened == null) {
      if (_mayOpen) {
        return _inTurn(_open);
      }
    } else if (_current == null) {
      return _close;
    } else if (opened.isOn && !_mayRun) {
      return _stop;
    } else if (!opened.isOn && _mayRun) {
      return _inTurn(_start);
    }
    return _turns.isHeldBy(this) && !(opened?.isOn ?? false)
        ? () async => _turns.release(this)
        : null;
  }

  /// A step that needs the camera of the platform.
  Future<void> Function()? _inTurn(Future<void> Function() step) {
    if (_turns.take(this)) {
      return step;
    }
    // Another camera is about to stop, unless this one is paused.
    return _mayRun ? () => _change.future : null;
  }

  Future<void> _open() async {
    final config = _config;
    final permission = await _askPermission();
    if (permission == null) {
      return;
    }
    if (permission != ZxCameraPermission.granted) {
      throw const ZxCameraException(ZxCameraErrorCode.permissionDenied);
    }
    if (!_mayOpen || _config != config) {
      return;
    }
    final opened = _Opened(this, config);
    final session = _createSession();
    try {
      opened.camera = await _platform.open(config, session, opened);
    } on Object {
      endSession(session);
      if (!_mayOpen || _config != config) {
        return;
      }
      rethrow;
    }
    opened.giveFrames(_framesWanted);
    _opened = opened;
    if (_wish == _Wish.closed || _config != config) {
      opened.isFinished = true;
      return;
    }
    if (opened.error case final error?) {
      throw error;
    }
    final device = opened.camera.device;
    for (final setting in _settings) {
      if (_device != null && _device != device.id && !setting.isOfConfig) {
        setting.reset();
      }
      setting.value = setting.cut(device, setting.value);
    }
    // A lock ends with the device, as the controls do.
    if (_device != null && _device != device.id || !device.canLockFocus) {
      _lock = null;
    }
    _device = device.id;
    _lastDevice = device;
    _focus = device.canFocus ? _focus : null;
    if (_focus?.lock == true && _lock == null) {
      _focus = null;
    }
  }

  /// Whether the camera may be used; `null` if something else is asked for
  /// before the user has answered.
  Future<ZxCameraPermission?> _askPermission() async {
    final config = _config;
    final permission = await _platform.checkPermission();
    if (permission == ZxCameraPermission.granted) {
      return permission;
    }
    if (!_mayOpen || _config != config) {
      return null;
    }
    final question = _asked ??= _question ??= _platform
        .requestPermission()
        .whenComplete(() => _question = null);
    ZxCameraPermission? answer;
    final answering = question.then((value) {
      answer = value;
      if (value == ZxCameraPermission.granted && _asked == question) {
        _asked = null;
      }
    });
    while (answer == null && _mayOpen && _config == config) {
      await Future.any([answering, _change.future]);
    }
    return answer;
  }

  Future<void> _start() async {
    final opened = _opened!..interruption = null;
    final focus = _focus;
    // The lock is given again to each run.
    final (point, lock) = switch ((focus, _lock)) {
      ((:final point, :final lock)?, _) => (point, lock),
      (null, final lock?) => (lock, true),
      _ => (null, false),
    };
    final controls = CameraControls(
      zoom: _zoom.value,
      torch: _torch.value,
      exposureOffset: _exposureOffset.value,
      focus: point == null ? null : opened.toFrame(point),
      lockFocus: point != null && lock,
    );
    final run = _Run(opened, {
      for (final setting in _settings) setting: setting.value,
    })..lock = lock ? point : null;
    try {
      await opened.camera.start(controls);
    } on Object {
      if (!_mayRun || _current != opened) {
        return;
      }
      rethrow;
    }
    opened
      ..isOn = true
      ..run = opened.interruption == null ? run : null;
    if (_focus == focus) {
      _focus = null;
    }
    // What was set meanwhile.
    _giveAll();
  }

  Future<void> _stop() async {
    final opened = _opened!
      ..isOn = false
      ..run = null;
    try {
      await opened.camera.stop();
    } on Object {
      if (_current == opened) {
        rethrow;
      }
    }
    opened.interruption = null;
  }

  Future<void> _close() async {
    final opened = _opened!;
    _opened = null;
    _publish();
    try {
      await opened.camera.close();
    } on ZxCameraException {
      // There is nothing to be done about it.
    }
  }
}

/// A control that keeps its value.
final class _Setting<T extends Object> {
  _Setting(
    this.initial, {
    required this.isSupported,
    required T Function(ZxCameraDevice device, T value) cut,
    required Future<void> Function(PlatformCamera camera, T value) give,
  }) : value = initial,
       _cut = cut,
       _give = give;

  /// Its value when a camera has just been opened.
  final T initial;

  /// Whether a device has the control.
  final bool Function(ZxCameraDevice device) isSupported;

  final T Function(ZxCameraDevice device, T value) _cut;
  final Future<void> Function(PlatformCamera camera, T value) _give;

  /// What the app asked for.
  T value;

  /// Whether the app asked for it since it changed the config.
  bool isOfConfig = false;

  /// The closest value [device] can have.
  T cut(ZxCameraDevice device, T value) => _cut(device, value);

  Future<void> giveTo(PlatformCamera camera, T value) => _give(camera, value);

  void reset() => value = initial;
}

/// A time in which frames come.
final class _Run {
  _Run(this.opened, this.given);

  /// The camera.
  final _Opened opened;

  /// What it has of the settings, as far as that is known.
  final Map<_Setting<Object>, Object> given;

  /// The point it holds focus and exposure on.
  Offset? lock;
}

/// A camera of the platform, and what it told.
final class _Opened implements PlatformCameraListener {
  _Opened(this._runner, this.config);

  final CameraRunner _runner;
  final ZxCameraConfig config;
  final Map<Object, LatestCall> _calls = {};

  late final PlatformCamera camera;

  /// Whether it is to be closed, whatever the app asks for.
  bool isFinished = false;

  /// Whether it was started, and not stopped.
  bool isOn = false;
  ZxCameraInterruption? interruption;

  /// While it is on and not interrupted.
  _Run? run;

  CameraView get view => _view ?? camera.view;
  CameraView? _view;

  /// One that came before the runner knew the camera.
  ZxCameraException? error;

  /// A point of the picture in the frame, in fractions.
  Offset toFrame(Offset point) {
    final geometry = view.geometry;
    final pixel = geometry.fromPicture(point);
    return Offset(pixel.dx / geometry.width, pixel.dy / geometry.height);
  }

  /// Makes [call] the next one of those about [control].
  Future<void> make(Object control, Future<void> Function() call) =>
      (_calls[control] ??= LatestCall()).make(call);

  /// Tells the camera whether frames are wanted. A camera that is closing
  /// does not care.
  void giveFrames(bool wanted) => camera.setFrames(wanted).ignore();

  @override
  void onView(CameraView view) {
    _view = view;
    _runner._changed();
  }

  @override
  void onInterruption(ZxCameraInterruption? interruption) {
    this.interruption = interruption;
    run = isOn && interruption == null ? _Run(this, {}) : null;
    _runner
      .._changed()
      .._giveAll();
  }

  @override
  void onTorch(bool on) {
    if (_runner._current == this) {
      run?.given[_runner._torch] = on;
      _runner
        .._torch.value = on
        .._changed();
    }
  }

  @override
  void onError(ZxCameraException error) {
    this.error = error;
    final isCurrent = _runner._current == this;
    isFinished = true;
    if (isCurrent) {
      _runner._fail(error);
    }
  }
}
