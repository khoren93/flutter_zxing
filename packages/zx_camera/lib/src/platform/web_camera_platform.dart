import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:web/web.dart' as web;

import '../camera/camera_config.dart';
import '../camera/camera_device.dart';
import '../camera/camera_exception.dart';
import '../camera/camera_permission.dart';
import '../camera/camera_state.dart';
import '../frames/frame_geometry.dart';
import '../web/core_web.dart';
import 'camera_platform.dart';

/// The platform of this build: the browser's cameras.
CameraPlatform? webCameraPlatform() => WebCameraPlatform();

/// The view type of the preview, whose parameter is the number of a camera.
const String previewViewType = 'zx-camera-preview';

/// The cameras of the browser, through getUserMedia.
final class WebCameraPlatform implements CameraPlatform {
  /// Creates the platform.
  WebCameraPlatform();

  static final Map<int, web.HTMLVideoElement> _videos = {};
  static bool _registered = false;
  int _lastCamera = 0;

  web.MediaDevices? get _media {
    final navigator = web.window.navigator;
    if (!web.window.isSecureContext || !navigator.has('mediaDevices')) {
      return null;
    }
    final media = navigator.mediaDevices;
    return media.has('getUserMedia') ? media : null;
  }

  web.EventListener? _onDeviceChange;

  late final StreamController<List<ZxCameraDevice>> _deviceChanges =
      StreamController.broadcast(
        onListen: () {
          final media = _media;
          if (media == null) {
            return;
          }
          final listener = _onDeviceChange = ((web.Event _) async {
            try {
              _deviceChanges.add(await devices());
            } on Object {
              // The list comes with the next change.
            }
          }).toJS;
          media.addEventListener('devicechange', listener);
        },
        onCancel: () {
          final listener = _onDeviceChange;
          _onDeviceChange = null;
          if (listener != null) {
            _media?.removeEventListener('devicechange', listener);
          }
        },
      );

  @override
  bool get isSupported => _media != null;

  // A phone's browser stops the camera of a page in the background anyway.
  @override
  bool get stopsInBackground => switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => true,
    _ => false,
  };

  @override
  Future<List<ZxCameraDevice>> devices() async {
    final media = _media;
    if (media == null) {
      return const [];
    }
    final List<web.MediaDeviceInfo> all;
    try {
      all = (await media.enumerateDevices().toDart).toDart;
    } on Object {
      return const [];
    }
    return List.unmodifiable([
      for (final (index, info) in all.indexed)
        // Without the permission some browsers list a camera without an
        // identifier, which cannot be chosen: it is chosen by where it looks.
        if (info.kind == 'videoinput') _listed(info, index),
    ]);
  }

  @override
  Stream<List<ZxCameraDevice>> get deviceChanges => _deviceChanges.stream;

  @override
  Future<ZxCameraPermission> checkPermission() async {
    if (_media == null) {
      throw _unsupported;
    }
    return switch (await _permissionState()) {
      'granted' => ZxCameraPermission.granted,
      'denied' => ZxCameraPermission.blocked,
      // Firefox and Safari let a page use the camera it was given once
      // without saying so.
      _ when _grantedInPage => ZxCameraPermission.granted,
      _ => ZxCameraPermission.denied,
    };
  }

  /// Whether the page got a camera, and has not been refused one since.
  bool _grantedInPage = false;

  /// The state the browser tells, or `null` if it does not: Safari tells
  /// only once the page has asked.
  Future<String?> _permissionState() async {
    final navigator = web.window.navigator;
    if (!navigator.has('permissions')) {
      return null;
    }
    try {
      final status = await navigator.permissions
          .query({'name': 'camera'}.jsify()! as JSObject)
          .toDart;
      return status.state;
    } on Object {
      return null;
    }
  }

  @override
  Future<ZxCameraPermission> requestPermission() async {
    final media = _media;
    if (media == null) {
      throw _unsupported;
    }
    try {
      final stream = await media
          .getUserMedia(web.MediaStreamConstraints(video: true.toJS))
          .toDart;
      for (final track in stream.getTracks().toDart) {
        track.stop();
      }
      _grantedInPage = true;
      return ZxCameraPermission.granted;
    } on Object catch (error) {
      if (_errorName(error) != 'NotAllowedError') {
        // No camera, or one in use: the permission is not the problem, the
        // camera tells what is when it opens.
        return ZxCameraPermission.granted;
      }
      _grantedInPage = false;
      // A prompt that was closed may be shown again.
      return await _permissionState() == 'prompt'
          ? ZxCameraPermission.denied
          : ZxCameraPermission.blocked;
    }
  }

  // The settings of a site are the browser's own: no page opens them.
  @override
  Future<void> openSettings() async => throw const ZxCameraException(
    ZxCameraErrorCode.unsupported,
    'A page cannot open the settings of the browser.',
  );

  @override
  Future<PlatformCamera> open(
    ZxCameraConfig config,
    int session,
    PlatformCameraListener listener,
  ) async {
    final media = _media;
    if (media == null) {
      throw _unsupported;
    }
    final supported = media.getSupportedConstraints();
    final id = config.selector.id;
    final video = <String, Object?>{
      if (id != null)
        'deviceId': {'exact': id}
      else if (config.selector.facing case final facing?)
        if (facing != ZxCameraFacing.external)
          'facingMode': facing == ZxCameraFacing.back ? 'environment' : 'user',
      'width': {'ideal': config.resolution.width},
      'height': {'ideal': config.resolution.height},
      'frameRate': {'min': config.frameRate.min, 'ideal': config.frameRate.max},
      // Chrome tells the zoom of a camera only to a page that asks for it.
      if (supported.has('zoom')) 'zoom': true,
    };
    web.MediaStream stream;
    try {
      stream = await media
          .getUserMedia(web.MediaStreamConstraints(video: video.jsify()!))
          .toDart;
    } on Object catch (error) {
      // A camera that cannot do the frame rate asked for still opens; a
      // device that is not there fails again without the rate.
      if (_errorName(error) != 'OverconstrainedError') {
        throw _refused(error);
      }
      video.remove('frameRate');
      try {
        stream = await media
            .getUserMedia(web.MediaStreamConstraints(video: video.jsify()!))
            .toDart;
      } on Object catch (error) {
        throw _refused(error);
      }
    }
    _grantedInPage = true;
    final track = stream.getVideoTracks().toDart.firstOrNull;
    if (track == null) {
      throw const ZxCameraException(ZxCameraErrorCode.notFound);
    }
    // Off until it starts: the browser keeps the device.
    track.enabled = false;
    final camera = ++_lastCamera;
    _register();
    final element = web.document.createElement('video') as web.HTMLVideoElement
      ..autoplay = true
      ..muted = true
      ..playsInline = true;
    element.style
      ..width = '100%'
      ..height = '100%'
      // The preview lays the element out in the shape of the picture.
      ..objectFit = 'fill'
      ..pointerEvents = 'none';
    _videos[camera] = element;
    final device = _opened(track, config);
    return _WebCamera(
      this,
      camera,
      webSession(session),
      stream,
      track,
      element,
      device,
      listener,
      mirrored: switch (config.mirror) {
        ZxMirror.always => true,
        ZxMirror.never => false,
        ZxMirror.front => device.facing == ZxCameraFacing.front,
      },
    );
  }

  /// The exception for an error of getUserMedia, which forgets the grant of a
  /// camera that was refused.
  ZxCameraException _refused(Object error) {
    final exception = _exception(error);
    if (exception.code == ZxCameraErrorCode.permissionDenied) {
      _grantedInPage = false;
    }
    return exception;
  }

  static void _register() {
    if (_registered) {
      return;
    }
    _registered = true;
    ui_web.platformViewRegistry.registerViewFactory(
      previewViewType,
      (int _, {Object? params}) =>
          _videos[params] ?? web.document.createElement('div'),
    );
  }

  /// A device as the browser lists it, with what it tells of it before it is
  /// opened: Chrome tells its capabilities.
  static ZxCameraDevice _listed(web.MediaDeviceInfo info, int index) {
    JSObject? capabilities;
    if (info.has('getCapabilities')) {
      try {
        capabilities = info.callMethod<JSObject?>('getCapabilities'.toJS);
      } on Object {
        // Told once it is opened.
      }
    }
    return _device(
      id: info.deviceId,
      label: info.label,
      index: index,
      capabilities: capabilities,
    );
  }

  /// The device of an opened track, with the limits of its mode.
  static ZxCameraDevice _opened(
    web.MediaStreamTrack track,
    ZxCameraConfig config,
  ) {
    final settings = track.getSettings();
    final capabilities = _capabilities(track);
    final facing = settings.has('facingMode') ? settings.facingMode : '';
    return _device(
      id: settings.has('deviceId') ? settings.deviceId : '',
      label: track.label,
      index: 0,
      capabilities: capabilities,
      facing: facing,
      mode: (
        _number(settings, 'width')?.toInt() ?? config.resolution.width,
        _number(settings, 'height')?.toInt() ?? config.resolution.height,
        _number(settings, 'frameRate') ?? config.frameRate.max,
      ),
    );
  }

  static ZxCameraDevice _device({
    required String id,
    required String label,
    required int index,
    JSObject? capabilities,
    String facing = '',
    (int, int, double)? mode,
  }) {
    final (width, height, rate) = switch (mode) {
      final mode? => mode,
      null => (
        _range(capabilities, 'width')?.$2.toInt() ?? 0,
        _range(capabilities, 'height')?.$2.toInt() ?? 0,
        _range(capabilities, 'frameRate')?.$2 ?? 0.0,
      ),
    };
    if (facing.isEmpty) {
      facing = _strings(capabilities, 'facingMode').firstOrNull ?? '';
    }
    final zoom = _range(capabilities, 'zoom');
    final exposure = _range(capabilities, 'exposureCompensation');
    final focusModes = _strings(capabilities, 'focusMode');
    final torch = capabilities?.getProperty('torch'.toJS);
    // A single shot of focus holds it: the lock adds exposure where it can.
    final canFocus =
        focusModes.contains('single-shot') &&
        web.window.navigator.mediaDevices.getSupportedConstraints().has(
          'pointsOfInterest',
        );
    return ZxCameraDevice(
      id: id,
      name: label.isEmpty ? 'Camera ${index + 1}' : label,
      facing: switch (facing) {
        'environment' => ZxCameraFacing.back,
        'user' => ZxCameraFacing.front,
        _ => _facingOfLabel(label),
      },
      modes: [
        if (width > 0 && height > 0)
          ZxCameraMode(
            width: width,
            height: height,
            minFrameRate: _range(capabilities, 'frameRate')?.$1 ?? 0,
            maxFrameRate: rate,
          ),
      ],
      minZoom: zoom?.$1 ?? 1,
      maxZoom: zoom?.$2 ?? 1,
      hasTorch:
          torch != null &&
          (!torch.isA<JSBoolean>() || (torch as JSBoolean).toDart),
      canFocus: canFocus,
      canLockFocus: canFocus,
      minExposureOffset: exposure?.$1 ?? 0,
      maxExposureOffset: exposure?.$2 ?? 0,
    );
  }

  /// Browsers that do not tell where a camera looks name it by that.
  static ZxCameraFacing _facingOfLabel(String label) {
    final name = label.toLowerCase();
    if (name.contains('back') ||
        name.contains('rear') ||
        name.contains('environment')) {
      return ZxCameraFacing.back;
    }
    if (name.contains('front') ||
        name.contains('user') ||
        name.contains('facetime')) {
      return ZxCameraFacing.front;
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => ZxCameraFacing.back,
      _ => ZxCameraFacing.external,
    };
  }
}

/// An opened camera of the browser.
final class _WebCamera implements PlatformCamera {
  _WebCamera(
    this._platform,
    this._id,
    this._session,
    this._stream,
    this._track,
    this._video,
    this.device,
    this._listener, {
    required bool mirrored,
  }) : _mirrored = mirrored {
    _video.style.transform = mirrored ? 'scaleX(-1)' : '';
    _onResize = ((web.Event _) => _resized()).toJS;
    _onEnded = ((web.Event _) => _ended()).toJS;
    _onMute = ((web.Event _) => _muted(true)).toJS;
    _onUnmute = ((web.Event _) => _muted(false)).toJS;
    _video.addEventListener('resize', _onResize);
    _track
      ..addEventListener('ended', _onEnded)
      ..addEventListener('mute', _onMute)
      ..addEventListener('unmute', _onUnmute);
    final settings = _track.getSettings();
    _view = _viewOf(
      _number(settings, 'width')?.toInt() ?? 0,
      _number(settings, 'height')?.toInt() ?? 0,
    );
  }

  final WebCameraPlatform _platform;
  final int _id;

  /// Where the frames go; none for a camera opened without the core.
  final WebSession? _session;
  final web.MediaStream _stream;
  final web.MediaStreamTrack _track;
  final web.HTMLVideoElement _video;
  final PlatformCameraListener _listener;
  final bool _mirrored;
  late final web.EventListener _onResize;
  late final web.EventListener _onEnded;
  late final web.EventListener _onMute;
  late final web.EventListener _onUnmute;
  late CameraView _view;
  bool _isOn = false;

  /// How long [start] waits for the first frame, as the other platforms do.
  static const _patience = Duration(seconds: 15);
  bool _isClosed = false;

  @override
  final ZxCameraDevice device;

  @override
  CameraView get view => _view;

  /// The browser turns the picture with the device: frames are upright.
  CameraView _viewOf(int width, int height) => CameraView(
    ZxFrameGeometry(
      width: width,
      height: height,
      rotation: 0,
      mirrored: _mirrored,
    ),
    // Mirrored by the element itself: a platform view is not turned.
    PreviewTexture(_id),
  );

  void _resized() {
    final width = _video.videoWidth;
    final height = _video.videoHeight;
    if (_isClosed || width == 0 || height == 0) {
      return;
    }
    final view = _viewOf(width, height);
    if (view != _view) {
      _view = view;
      _listener.onView(view);
    }
  }

  @override
  Future<void> start(CameraControls controls) async {
    _check();
    _track.enabled = true;
    _isOn = true;
    _video.srcObject = _stream;
    final waited = Stopwatch()..start();
    try {
      await _video.play().toDart.timeout(_patience);
      while (_video.videoWidth == 0 && _isOn && !_isClosed) {
        if (waited.elapsed >= _patience) {
          throw TimeoutException(null);
        }
        await Future<void>.delayed(const Duration(milliseconds: 16));
      }
    } on Object catch (error) {
      // Stopped meanwhile: play() gives up.
      if (!_isOn) {
        return;
      }
      await stop();
      // As the other platforms do: the camera is closed, and opened again,
      // only once this has completed.
      throw error is TimeoutException
          ? const ZxCameraException(
              ZxCameraErrorCode.failed,
              'The camera delivers no frames.',
            )
          : _exception(error);
    }
    if (!_isOn) {
      return;
    }
    _resized();
    _session?.attach(
      _track,
      _video,
      mirrored: _mirrored,
      front: device.facing == ZxCameraFacing.front,
    );
    await _apply({
      if (device.maxZoom > device.minZoom) 'zoom': controls.zoom,
      if (device.hasTorch) 'torch': controls.torch,
      if (device.maxExposureOffset > device.minExposureOffset) ...{
        'exposureMode': 'continuous',
        'exposureCompensation': controls.exposureOffset,
      },
    });
    if (controls.focus case final point?) {
      await focusAt(point, lock: controls.lockFocus);
    }
  }

  @override
  Future<void> stop() async {
    _isOn = false;
    _session?.detach();
    _track.enabled = false;
    _video
      ..pause()
      ..srcObject = null;
  }

  @override
  Future<void> close() async {
    if (_isClosed) {
      return;
    }
    _isClosed = true;
    _isOn = false;
    _session?.end();
    _video.removeEventListener('resize', _onResize);
    _track
      ..removeEventListener('ended', _onEnded)
      ..removeEventListener('mute', _onMute)
      ..removeEventListener('unmute', _onUnmute);
    for (final track in _stream.getTracks().toDart) {
      track.stop();
    }
    _video
      ..pause()
      ..srcObject = null
      ..remove();
    WebCameraPlatform._videos.remove(_id);
  }

  @override
  Future<void> setFrames(bool wanted) async => _session?.wanted = wanted;

  @override
  Future<void> setZoom(double zoom) => _apply({'zoom': zoom});

  @override
  Future<void> setTorch(bool on) => _apply({'torch': on});

  @override
  Future<void> setExposureOffset(double offset) => _apply({
    if (!_locked) 'exposureMode': 'continuous',
    'exposureCompensation': offset,
  });

  @override
  Future<void> focusAt(Offset point, {bool lock = false}) => _apply({
    'pointsOfInterest': [
      {'x': point.dx, 'y': point.dy},
    ],
    'focusMode': 'single-shot',
    ..._lockExposure(lock),
  });

  @override
  Future<void> resetFocus() =>
      _apply({'focusMode': 'continuous', ..._lockExposure(false)});

  /// Whether focus and exposure are held, as far as the camera can.
  bool _locked = false;

  /// Exposure is held by a single shot of it, where the camera has one.
  late final bool _canHoldExposure = _strings(
    _capabilities(_track),
    'exposureMode',
  ).contains('single-shot');

  Map<String, Object?> _lockExposure(bool lock) {
    final was = _locked;
    _locked = lock;
    return {
      if (_canHoldExposure && lock) 'exposureMode': 'single-shot',
      if (_canHoldExposure && was && !lock) 'exposureMode': 'continuous',
    };
  }

  Future<void> _apply(Map<String, Object?> constraints) async {
    _check();
    if (constraints.isEmpty) {
      return;
    }
    try {
      await _track
          .applyConstraints(
            {
                  'advanced': [constraints],
                }.jsify()!
                as web.MediaTrackConstraints,
          )
          .toDart;
    } on Object catch (error) {
      throw ZxCameraException(ZxCameraErrorCode.unsupported, '$error');
    }
  }

  void _check() {
    if (_isClosed) {
      throw const ZxCameraException(ZxCameraErrorCode.notOpen);
    }
  }

  /// Another app took the camera, or the system did, until it unmutes.
  void _muted(bool muted) {
    if (_isOn && !_isClosed) {
      _listener.onInterruption(muted ? ZxCameraInterruption.inUse : null);
    }
  }

  /// Unplugged, or the permission was taken back.
  Future<void> _ended() async {
    if (_isClosed) {
      return;
    }
    final ZxCameraErrorCode code;
    if (await _platform._permissionState() == 'denied') {
      code = ZxCameraErrorCode.permissionDenied;
    } else {
      final ids = (await _platform.devices()).map((device) => device.id);
      code = ids.contains(device.id)
          ? ZxCameraErrorCode.failed
          : ZxCameraErrorCode.disconnected;
    }
    if (!_isClosed) {
      _listener.onError(ZxCameraException(code, 'The camera stopped.'));
    }
  }
}

const _unsupported = ZxCameraException(
  ZxCameraErrorCode.unsupported,
  'This browser offers no camera, or the page is not secure: serve it over '
  'https or from localhost.',
);

double? _number(JSObject? object, String name) {
  final value = object?.getProperty(name.toJS);
  return value != null && value.isA<JSNumber>()
      ? (value as JSNumber).toDartDouble
      : null;
}

/// The DOMException name of an error: what both dart2js and dart2wasm print
/// as "name: message".
String _errorName(Object error) =>
    RegExp(r'([A-Za-z]+Error)').firstMatch('$error')?.group(1) ?? '$error';

ZxCameraException _exception(Object error) => ZxCameraException(
  switch (_errorName(error)) {
    'NotAllowedError' || 'SecurityError' => ZxCameraErrorCode.permissionDenied,
    'NotFoundError' || 'OverconstrainedError' => ZxCameraErrorCode.notFound,
    'NotReadableError' || 'AbortError' => ZxCameraErrorCode.failed,
    _ => ZxCameraErrorCode.failed,
  },
  '$error',
);

(double, double)? _range(JSObject? capabilities, String name) {
  final value = capabilities?.getProperty(name.toJS);
  if (value == null || !value.isA<JSObject>()) {
    return null;
  }
  final range = value as JSObject;
  final min = _number(range, 'min');
  final max = _number(range, 'max');
  return min == null || max == null || max < min ? null : (min, max);
}

/// What a track can do; `null` where the browser does not tell.
JSObject? _capabilities(web.MediaStreamTrack track) {
  if (track.has('getCapabilities')) {
    try {
      return track.getCapabilities();
    } on Object {
      // Firefox tells nothing.
    }
  }
  return null;
}

List<String> _strings(JSObject? capabilities, String name) {
  final value = capabilities?.getProperty(name.toJS);
  if (value == null || !value.isA<JSArray>()) {
    return const [];
  }
  return [
    for (final item in (value as JSArray<JSAny?>).toDart)
      if (item != null && item.isA<JSString>()) (item as JSString).toDart,
  ];
}
