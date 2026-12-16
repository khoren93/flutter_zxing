// ScannerController and its parts: the widgets that show it
// (barcode_scanner.dart), its state (scanner_state.dart), what it reports
// (barcode_capture.dart) and its debug hooks (scanner_debug.dart). They are
// parts of this library so that they can reach the controller's internals.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart'
    show ValueListenable, compute, listEquals, setEquals;
import 'package:flutter/gestures.dart'
    show LongPressDownDetails, kLongPressTimeout;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/widgets.dart';

import '../barcode/barcode.dart';
import '../barcode/barcode_format.dart';
import '../content/barcode_content.dart';
import '../engine/engine.dart';
import '../engine/engine_protocol.dart';
import '../errors.dart';
import '../reading/pixel_buffer.dart';
import '../reading/reader_options.dart';
import 'camera/camera_source.dart';
import 'camera/camera_source_zx.dart';
import 'camera/frame_colors.dart';
import 'frame_geometry.dart';
import 'l10n/scanner_localizations.dart';
import 'scan_window.dart';
import 'snapshot.dart';
import 'ui/scan_verdict.dart';
import 'ui/scanner_icons.dart';
import 'ui/scanner_template.dart';
import 'ui/scanner_theme.dart';
import 'ui/states.dart';
import 'ui/template_overlay.dart';
import 'ui/window_overlay.dart';

part 'barcode_capture.dart';
part 'barcode_scanner.dart';
part 'scanner_debug.dart';
part 'scanner_state.dart';

/// Which camera the scanner opens: zx_camera, or the camera plugin, which
/// stays beside it until the two are compared. Internal, for the example's
/// diagnostics; see [ScannerControllerDebug.cameraPlugin].
enum ScannerCameraPlugin {
  /// zx_camera: the engine reads the frames in native code (WebAssembly on
  /// the web), only what it finds comes to Dart.
  zxCamera,

  /// The camera plugin (getUserMedia on the web): the frames are read in
  /// Dart's engine isolate.
  camera,
}

ScannerCameraPlugin _cameraPlugin = ScannerCameraPlugin.zxCamera;

CameraSource _platformCamera() => switch (_cameraPlugin) {
  ScannerCameraPlugin.zxCamera => ZxCameraSource(),
  ScannerCameraPlugin.camera => CameraSource.create(),
};

/// Creates the camera of a controller; replaced in tests.
CameraSource Function() _cameraFactory = _platformCamera;

/// Reads the images of [ScannerController.readImage]; replaced in tests.
BarcodeEngine Function() _photoEngine = _sharedEngine;

BarcodeEngine _sharedEngine() => BarcodeEngine.shared;

/// The clock of [DetectionMode.distinct] and of the outlines; replaced in
/// tests.
DateTime Function() _now = DateTime.now;

/// How long an outline stays after its barcode was last seen, so that the
/// frames that miss the code do not make it flicker: with many codes in
/// view the engine misses one now and then for a few frames.
const Duration _outlineHold = Duration(milliseconds: 500);

/// Engine failures in a row after which the scanner gives up.
const int _maxEngineFailures = 3;

/// A camera that sends no frame for this long has stalled (an interruption,
/// the system under pressure): it is opened again.
const Duration _cameraStall = Duration(seconds: 3);

/// An engine that has not decoded a frame in this long is stuck: it is
/// replaced by a new one.
const Duration _decodeStall = Duration(seconds: 5);

/// Drives the camera of a `BarcodeScanner` and decodes its frames.
///
/// Frames are decoded as fast as the camera delivers them, one at a time,
/// in the background; there is no fixed delay and no frame queue.
///
/// ```dart
/// final controller = ScannerController(formats: {BarcodeFormat.qrCode});
///
/// BarcodeScanner(controller: controller);
/// controller.barcodes.listen((capture) => print(capture.barcode.text));
/// await controller.toggleTorch();
///
/// controller.dispose(); // releases the camera
/// ```
///
/// The current camera state is the [value] ([ScannerState]); listen to the
/// controller (or use `ValueListenableBuilder`) to rebuild on changes.
class ScannerController extends ValueNotifier<ScannerState> {
  /// Creates a controller. The camera opens when the first `BarcodeScanner`
  /// using it is shown (if [autoStart]) or when [start] is called.
  ScannerController({
    Set<BarcodeFormat>? formats,
    ReaderOptions options = const ReaderOptions.camera(),
    DetectionMode detection = DetectionMode.distinct,
    ScanWindow scanWindow = const ScanWindow.centered(),
    int? maxBarcodes = 1,
    Duration repeatAfter = const Duration(seconds: 1),
    CameraFacing facing = CameraFacing.back,
    String? camera,
    PreviewMirror mirror = PreviewMirror.auto,
    this.resolution = CameraResolution.hd,
    this.autoStart = true,
    this.stopInBackground = true,
    double? initialZoom,
    bool torch = false,
  }) : _formats = _checkFormats(formats),
       _initialZoom = initialZoom,
       _torch = torch,
       _options = options,
       _detection = detection,
       _scanWindow = scanWindow,
       _maxBarcodes = _checkMax(maxBarcodes),
       _repeatAfter = _checkRepeat(repeatAfter),
       _facing = facing,
       _cameraId = camera,
       _mirror = mirror,
       super(ScannerState(facing: facing)) {
    _readOptions = _engineOptions();
  }

  /// Creates a controller with the camera settings of [template]: its
  /// scan window, formats, detection, maxBarcodes, repeatAfter, facing,
  /// mirror and initialZoom,
  /// the settings `BarcodeScanner` gives the controller it creates for a
  /// template. For a controller of your own that the template's screen
  /// uses:
  ///
  /// ```dart
  /// late final controller = ScannerController.fromTemplate(template);
  ///
  /// BarcodeScanner(controller: controller, template: template);
  /// ```
  ///
  /// The other settings are those of the default constructor.
  factory ScannerController.fromTemplate(
    ScannerTemplate template, {
    ReaderOptions options = const ReaderOptions.camera(),
    CameraResolution resolution = CameraResolution.hd,
    bool autoStart = true,
    bool stopInBackground = true,
    bool torch = false,
  }) => ScannerController(
    formats: template.formats,
    options: options,
    detection: template.detection,
    scanWindow: template.scanWindow,
    maxBarcodes: template.maxBarcodes,
    repeatAfter: template.repeatAfter,
    facing: template.facing ?? CameraFacing.back,
    mirror: template.mirror,
    resolution: resolution,
    autoStart: autoStart,
    stopInBackground: stopInBackground,
    initialZoom: template.initialZoom,
    torch: torch,
  );

  /// [formats] after the check `BarcodeReader` makes: [ArgumentError] for
  /// an empty set and for a format that cannot be read.
  static Set<BarcodeFormat>? _checkFormats(Set<BarcodeFormat>? formats) {
    EngineReadOptions.formatsToEngine(formats);
    return formats;
  }

  static Duration _checkRepeat(Duration value) {
    if (value.isNegative) {
      throw ArgumentError.value(value, 'repeatAfter', 'must not be negative');
    }
    return value;
  }

  static int? _checkMax(int? value) {
    if (value != null && value < 1) {
      throw RangeError.range(value, 1, null, 'maxBarcodes');
    }
    return value;
  }

  /// Formats to look for; `null` means all. Fewer formats decode faster.
  /// Can be changed while scanning.
  ///
  /// Throws [ArgumentError] for an empty set and for a format that cannot
  /// be read ([BarcodeFormat.canRead]: the EAN add-ons, `isbn`, `unknown`).
  Set<BarcodeFormat>? get formats => _formats;
  set formats(Set<BarcodeFormat>? value) {
    if (setEquals(_checkFormats(value), _formats)) {
      return;
    }
    _formats = value;
    _onConfigChanged();
  }

  Set<BarcodeFormat>? _formats;

  /// Search strategies per frame. Can be changed while scanning.
  ReaderOptions get options => _options;
  set options(ReaderOptions value) {
    if (value == _options) {
      return;
    }
    _options = value;
    _onConfigChanged();
  }

  ReaderOptions _options;

  /// When a barcode is reported. Can be changed while scanning.
  DetectionMode get detection => _detection;
  set detection(DetectionMode value) {
    if (value == _detection) {
      return;
    }
    _detection = value;
    _onConfigChanged();
  }

  DetectionMode _detection;

  /// The part of the preview that is decoded. Can be changed while scanning.
  ScanWindow get scanWindow => _scanWindow;
  set scanWindow(ScanWindow value) {
    if (value == _scanWindow) {
      return;
    }
    _scanWindow = value;
    _onConfigChanged();
  }

  ScanWindow _scanWindow;

  /// How many barcodes to look for in each frame; `null` for all of them.
  /// Can be changed while scanning.
  ///
  /// The default, 1, stops at the first barcode: a frame with a barcode is
  /// decoded several times faster than when looking for all of them, so it
  /// is reported sooner. Raise it to scan several codes at once (shelves,
  /// inventory). Throws [RangeError] below 1.
  int? get maxBarcodes => _maxBarcodes;
  set maxBarcodes(int? value) {
    if (_checkMax(value) == _maxBarcodes) {
      return;
    }
    _maxBarcodes = value;
    _onConfigChanged();
  }

  int? _maxBarcodes;

  /// With [DetectionMode.distinct]: how long a barcode must be out of view
  /// before it is reported again. Default 1 second, which keeps frames
  /// that miss a code for a moment from reporting it twice; longer keeps a
  /// code that comes back soon from counting again, such as 10 seconds
  /// while scanning boxes one after another. Can be changed while
  /// scanning. Throws [ArgumentError] for a negative duration.
  Duration get repeatAfter => _repeatAfter;
  set repeatAfter(Duration value) => _repeatAfter = _checkRepeat(value);

  Duration _repeatAfter;

  /// The camera in use, or the one [start] opens: the `facing` given to the
  /// constructor until [switchCamera] changes it.
  CameraFacing get facing => _facing;

  /// The cameras of the device to choose from with [selectCamera]: on
  /// phones the main camera of each side (their other lenses are reached by
  /// zooming), on computers and on the web every camera. Empty where there
  /// are none.
  ///
  /// On the web, browsers list their cameras with names and ids only once
  /// the user has allowed the camera: after a scanner has opened one.
  ///
  /// ```dart
  /// final cameras = await ScannerController.availableCameras();
  /// await controller.selectCamera(cameras.last);
  /// ```
  static Future<List<ScannerCamera>> availableCameras() async {
    final CameraSource source;
    try {
      source = _cameraFactory();
    } on Object {
      return const <ScannerCamera>[];
    }
    try {
      return await source.cameras();
    } finally {
      source.dispose();
    }
  }

  /// The id of the camera chosen with `camera:` or [selectCamera]; `null`
  /// opens the main camera of [facing].
  String? get cameraId => _cameraId;
  String? _cameraId;

  /// Opens [camera], one of [availableCameras], instead of the one open:
  /// the scanner goes on with it, and a paused scanner stays paused. While
  /// the camera is closed, only the camera [start] opens changes. If the
  /// camera is not there any more when it opens (unplugged), the main
  /// camera of its side opens instead. [switchCamera] goes back to choosing
  /// by side.
  ///
  /// Save `camera.id` to open the same camera next time with
  /// `ScannerController(camera:)`.
  Future<void> selectCamera(ScannerCamera camera) async {
    if (camera.id == _cameraId && camera.id == value.camera?.id) {
      return;
    }
    _cameraId = camera.id;
    _facing = camera.facing ?? _facing;
    final ScannerStatus status = value.status;
    if (status.hasCamera || status == ScannerStatus.starting) {
      await _restart(_pausedNow);
    } else {
      _set(value.copyWith(facing: _facing));
    }
  }

  /// Whether the preview shows a mirror image of the scene; see
  /// [PreviewMirror]. Only the picture on screen changes, with the
  /// outlines of the codes on it: the codes are read the same way. Can be
  /// changed while scanning; [ScannerState.mirrored] says what the preview
  /// shows.
  PreviewMirror get mirror => _mirror;
  set mirror(PreviewMirror value) {
    if (value == _mirror) {
      return;
    }
    _mirror = value;
    if (this.value.status.hasCamera) {
      // The outlines in view were placed on the picture before.
      _tracks.clear();
      _visible.value = null;
      _set(this.value.copyWith(mirrored: _mirrored));
      _pushSettings();
    }
  }

  PreviewMirror _mirror;

  /// Whether the preview is a mirror image, as [mirror] asks for.
  bool get _mirrored => switch (_mirror) {
    PreviewMirror.auto => _capabilities.previewMirrored,
    PreviewMirror.on => true,
    PreviewMirror.off => false,
  };

  /// Whether the preview is flipped here, over what the camera shows.
  bool get _flipped => _mirrored != _capabilities.previewMirrored;

  /// How [frame] is shown on screen: flipped left to right, if the preview
  /// is ([_flipped]).
  FrameTransform _shown(FrameTransform frame) => _flipped
      ? FrameTransform(
          frame.frameSize,
          rotation: frame.rotation,
          mirrored: !frame.mirrored,
        )
      : frame;

  /// The camera resolution requested by [start].
  final CameraResolution resolution;

  /// Whether a `BarcodeScanner` starts the camera when it is shown.
  final bool autoStart;

  /// The zoom every [start] sets, such as 2 for small codes; `null` starts
  /// at 1×. Set again after the app returns from the background and after
  /// [switchCamera], and clamped to what the camera can do. Changed while
  /// the camera is open, the camera zooms there at once.
  ///
  /// Unlike [setZoom] it leaves automatic zoom on: from one of its steps
  /// (1×, 2×, a camera's own zoom) automatic zoom moves on when the focus
  /// asks for it; from another zoom it waits until the zoom is set to one
  /// of them.
  double? get initialZoom => _initialZoom;
  set initialZoom(double? zoom) {
    if (zoom == _initialZoom) {
      return;
    }
    _initialZoom = zoom;
    if (value.status.hasCamera) {
      unawaited(_zoom(zoom ?? 1));
    }
  }

  double? _initialZoom;

  /// Release the camera while the app is in the background and open it
  /// again when the app returns: the camera is stopped, not paused, so that
  /// other apps can use it. A scanner paused before stays paused.
  final bool stopInBackground;

  // --- internals ---------------------------------------------------------

  CameraFacing _facing;

  /// Whether the torch should be on: the `torch` given to the constructor,
  /// then the last [setTorch]. Applied on every start.
  bool _torch;

  /// Whether the device has a camera on the other side; `null` until a
  /// camera has opened.
  bool? _otherFacing;

  /// Sides whose camera turned out missing when [switchCamera] opened it.
  final Set<CameraFacing> _missing = <CameraFacing>{};

  /// The state of a closed camera.
  ScannerState get _closed =>
      ScannerState(facing: _facing, canSwitchCamera: _otherFacing ?? false);

  late EngineReadOptions _readOptions;
  CameraSource? _source;
  CameraCapabilities _capabilities = const CameraCapabilities();

  /// Whether a pinch on the preview is zooming now, and for a moment after
  /// it ended: zoom controls show a dial meanwhile (`ZoomControl`).
  ValueListenable<bool> get zoomGesture => _zoomGesture;
  final ValueNotifier<bool> _zoomGesture = ValueNotifier<bool>(false);
  Timer? _zoomGestureEnd;

  /// A pinch began ([active]) or ended: the dial stays a moment longer, so
  /// that it can be read.
  void _pinching(bool active) {
    _zoomGestureEnd?.cancel();
    if (active) {
      _zoomGesture.value = true;
    } else {
      _zoomGestureEnd = Timer(
        const Duration(milliseconds: 1200),
        () => _zoomGesture.value = false,
      );
    }
  }

  // Identifies the current camera session: bumped by every start and stop,
  // so that a decode loop or an open that outlived its session stops.
  int _session = 0;
  Completer<void>? _resumed;

  /// While paused, the code a template's window still looks for; see
  /// [ScannerControllerGlimpse].
  _Glimpse? _glimpse;
  int _engineFailures = 0;
  int _cameraRestarts = 0;
  int _engineRestarts = 0;
  (CameraFrame, Rect?)? _lastFrame;
  bool _disposed = false;

  final StreamController<BarcodeCapture> _barcodes =
      StreamController<BarcodeCapture>.broadcast();
  late final StreamController<ScannerFrameSample> _samples =
      StreamController<ScannerFrameSample>.broadcast(
        onListen: _pushSettings,
        onCancel: _pushSettings,
      );

  // What the overlay shows: the latest barcodes, in the display frame.
  final ValueNotifier<_Visible?> _visible = ValueNotifier<_Visible?>(null);
  // Counts the images [readImage] found no code in: a template says so.
  final ValueNotifier<int> _imagesWithoutCodes = ValueNotifier<int>(0);
  final List<_Track> _tracks = <_Track>[];
  int _nextTrack = 0;
  Size? _trackedIn;

  // DetectionMode.distinct: when each barcode in view was last seen.
  final Map<String, DateTime> _seen = <String, DateTime>{};

  // Reported by the BarcodeScanner widgets showing this controller.
  _View? _view;
  int _widgets = 0;
  bool _startedByWidget = false;

  // Background handling (stopInBackground).
  AppLifecycleListener? _lifecycle;
  ScannerStatus? _statusBeforeHide;

  // Set by ScannerControllerDebug, for the example's diagnostics page.
  int _debugEngineFlags = 0;
  Duration? _debugReadInterval;
  bool _debugPixels = false;

  // Camera frames are opaque: without ignoreAlpha the engine would look
  // at the alpha of every pixel of an RGBA or BGRA frame, every frame.
  EngineReadOptions _engineOptions() => EngineReadOptions.from(
    _formats,
    _options,
    maxSymbols: _maxBarcodes ?? 0,
  ).withFlags(FzxFlags.ignoreAlpha | _debugEngineFlags);

  // Applies changed settings to a running scanner.
  void _onConfigChanged() {
    _readOptions = _engineOptions();
    _seen.clear();
    _pushSettings();
  }

  /// Tells a camera that reads its frames itself how and where to read: the
  /// scan window as the user sees it, in fractions of the camera's picture.
  void _pushSettings() {
    final CameraSource? source = _source;
    if (source == null || !source.readsItself || _disposed) {
      return;
    }
    final FrameTransform? preview = source.previewTransform.value;
    Rect window = const Rect.fromLTWH(0, 0, 1, 1);
    if (preview != null) {
      final Size shown = preview.displaySize;
      final _View? view = _view;
      final Rect? inPreview = view == null
          ? _scanWindow.resolve(shown)
          : PreviewFit(
              shown,
              view.size,
              view.fit,
            ).rectToFrame(_scanWindow.resolve(view.size));
      window = inPreview == null
          // Nothing of the picture: the camera reads nothing.
          ? Rect.zero
          : Rect.fromLTRB(
              inPreview.left / shown.width,
              inPreview.top / shown.height,
              inPreview.right / shown.width,
              inPreview.bottom / shown.height,
            );
      if (_flipped) {
        // The camera knows its picture as it shows it, not flipped here.
        window = Rect.fromLTRB(
          1 - window.right,
          window.top,
          1 - window.left,
          window.bottom,
        );
      }
    }
    source.configure(
      _readOptions,
      window,
      once: _detection == DetectionMode.once && _glimpse == null,
      samples: _samples.hasListener,
      pixels: _debugPixels,
    );
  }

  // --- lenses ----------------------------------------------------------------

  /// See [CameraCapabilities.ultraWide]; `null` without an ultra-wide
  /// camera to switch to.
  double? _ultraWide;

  /// See [CameraCapabilities.telephoto]; `null` without a telephoto camera
  /// to switch to.
  double? _telephoto;

  /// The camera that is open. Zoom factors stay in the main camera's terms
  /// ([ScannerState.zoom] 0.5 is the ultra-wide camera's 1, 4 a 4×
  /// telephoto camera's 1).
  CameraLens _lens = CameraLens.main;

  /// The zoom of [lens]'s own 1, in the main camera's terms.
  double _lensZoom(CameraLens lens) => switch (lens) {
    CameraLens.main => 1,
    CameraLens.ultraWide => _ultraWide ?? 1,
    CameraLens.telephoto => _telephoto ?? 1,
  };

  /// The camera that shows [zoom]: below 1 the ultra-wide camera, from the
  /// telephoto camera's zoom on the telephoto camera, the main one between.
  CameraLens _lensFor(double zoom) {
    final double? telephoto = _telephoto;
    if (_ultraWide != null && zoom < 1 - 1e-6) {
      return CameraLens.ultraWide;
    }
    if (telephoto != null && zoom >= telephoto - 1e-6) {
      return CameraLens.telephoto;
    }
    return CameraLens.main;
  }

  /// Largest zoom factor of the lens that is open, in its own terms.
  double _lensMaxZoom = 1;

  Future<void>? _lensSwitch;

  /// The last zoom asked for by [setZoom] and not applied yet.
  double? _wantedZoom;
  Future<void>? _zoomWorker;

  Future<void> _applyWantedZoom() async {
    while (!_disposed) {
      while (_lensSwitch != null) {
        await _lensSwitch;
      }
      final double? zoom = _wantedZoom;
      _wantedZoom = null;
      if (zoom == null || !value.status.hasCamera) {
        return;
      }
      await _switchLens(_lensFor(zoom), zoom);
    }
  }

  /// Opens [lens] at [zoom] (in the main camera's terms), keeping the
  /// scanner's state: no "starting" state in between, the torch stays on.
  Future<void> _switchLens(CameraLens lens, double zoom) => _lensSwitch ??=
      _doSwitchLens(lens, zoom).whenComplete(() => _lensSwitch = null);

  Future<void> _doSwitchLens(CameraLens lens, double zoom) async {
    final CameraSource? source = _source;
    if (source == null || !value.status.hasCamera) {
      return;
    }
    int session = _session;
    if (lens != _lens) {
      session = ++_session;
      _wakeUp();
      _clearResults();
      _unlisten(source);
      try {
        await source.close();
        if (session != _session || _disposed) {
          // Stopped while the camera closed: its close came before this
          // open, so nothing would close the camera opened now.
          return;
        }
        final CameraCapabilities capabilities = await source.open(
          _facing,
          resolution,
          lens: lens,
          cameraId: _cameraId,
        );
        if (session != _session || _disposed) {
          return; // stopped meanwhile: its close comes after this open
        }
        _lens = lens;
        _lensMaxZoom = capabilities.maxZoom;
      } on Object catch (e) {
        if (session == _session) {
          await _fail(
            e is ScannerException ? e : CameraFailureException('$e'),
            session,
          );
        }
        return;
      }
      _listen(source);
      // The torch as chosen now: setTorch may have been called meanwhile,
      // and reached the camera that closed.
      if (_torch && value.torch != TorchState.unavailable) {
        await _setTorch(source, true);
        if (session != _session || _disposed) {
          return;
        }
      }
      _set(
        value.copyWith(previewSize: source.previewTransform.value?.displaySize),
      );
      unawaited(_loop(session, source));
    }
    final double lensZoom = _lensZoom(_lens);
    final double physical = (zoom / lensZoom).clamp(
      1.0,
      math.max(1.0, _lensMaxZoom),
    );
    await source.setZoom(physical);
    if (session == _session) {
      _set(value.copyWith(zoom: physical * lensZoom));
    }
  }

  void _set(ScannerState state) {
    if (!_disposed) {
      value = state;
      // A paused scanner shows the preview only: no frames to copy.
      if (state.status != ScannerStatus.paused) {
        _endGlimpse();
      }
      switch (state.status) {
        case ScannerStatus.paused:
          // A glimpse still reads a few frames.
          _source?.setFramesWanted(_glimpse != null);
        case ScannerStatus.running:
          _source?.setFramesWanted(true);
        case _:
      }
    }
  }

  /// Barcodes found in the camera frames, according to [detection].
  Stream<BarcodeCapture> get barcodes => _barcodes.stream;

  /// Opens the camera and starts decoding.
  ///
  /// Errors (no permission, no camera) do not throw: they are reported in
  /// [ScannerState.error] and the status becomes [ScannerStatus.error].
  /// After a denied permission, the camera is tried again when the app
  /// returns to the foreground while a `BarcodeScanner` shows this
  /// controller: the user may have turned access on in the settings.
  ///
  /// While another app holds the camera ([ScannerState.interruption]), it
  /// opens the camera again: "Try again" of the error view.
  Future<void> start() async {
    if (!_disposed && value.interruption != null && value.status.hasCamera) {
      await _restart(_pausedNow);
      return;
    }
    if (_disposed ||
        value.status == ScannerStatus.starting ||
        value.status == ScannerStatus.running ||
        value.status == ScannerStatus.paused) {
      return;
    }
    _lifecycle ??= AppLifecycleListener(onHide: _onHide, onShow: _onShow);
    final int session = ++_session;
    _engineFailures = 0;
    _lens = CameraLens.main;
    _set(_closed.copyWith(status: ScannerStatus.starting));
    final CameraSource source = _source ??= _cameraFactory();
    _unlisten(source);
    try {
      final CameraCapabilities capabilities = await source.open(
        _facing,
        resolution,
        cameraId: _cameraId,
      );
      if (session != _session || _disposed) {
        // Stopped meanwhile: the stop asked the camera to close after this
        // open. A close asked for now would come after a newer open, and
        // close that camera.
        return;
      }
      _capabilities = capabilities;
      // A camera chosen by its id is on its own side.
      _facing = capabilities.camera?.facing ?? _facing;
      _ultraWide = capabilities.ultraWide;
      _telephoto = capabilities.telephoto;
      _lensMaxZoom = capabilities.maxZoom;
      _otherFacing =
          capabilities.hasOtherFacing && !_missing.contains(_facing.other);
    } on Object catch (e) {
      if (session == _session) {
        await _fail(
          e is ScannerException ? e : CameraFailureException('$e'),
          session,
        );
      }
      return;
    }
    _listen(source);
    _pushSettings();
    final bool paused = _pauseWhenStarted;
    _pauseWhenStarted = false;
    _set(
      ScannerState(
        status: paused ? ScannerStatus.paused : ScannerStatus.running,
        // Taken by another app already: it comes back by itself.
        interruption: source.interruption,
        torch: _capabilities.hasTorch ? TorchState.off : TorchState.unavailable,
        minZoom:
            _ultraWide ??
            (_capabilities.minZoom > 0.2
                ? math.min(1, _capabilities.minZoom)
                : 1),
        maxZoom: math.max(_telephoto ?? 1, _capabilities.maxZoom),
        lensZooms: _capabilities.lensZooms.isNotEmpty
            ? _capabilities.lensZooms
            : <double>[?_ultraWide, 1, ?_telephoto],
        minExposureOffset: _capabilities.minExposureOffset,
        maxExposureOffset: _capabilities.maxExposureOffset,
        facing: _facing,
        canSwitchCamera: _otherFacing ?? false,
        previewSize: source.previewTransform.value?.displaySize,
        camera: _capabilities.camera,
        mirrored: _mirrored,
      ),
    );
    unawaited(_loop(session, source));
    if (_torch && _capabilities.hasTorch && session == _session) {
      await _setTorch(source, true);
    }
    final double? zoom = _initialZoom;
    if (zoom != null && session == _session && !_disposed) {
      await _zoom(zoom);
    }
  }

  /// Stops decoding and releases the camera. Stopped in the background, the
  /// camera stays closed when the app returns.
  Future<void> stop() {
    _statusBeforeHide = null;
    return _stop();
  }

  Future<void> _stop() async {
    _session++;
    _pauseWhenStarted = false;
    _wakeUp();
    _clearResults();
    _lastFrame = null;
    final CameraSource? source = _source;
    _unlisten(source);
    _set(_closed);
    await source?.close();
  }

  /// Stops decoding but keeps the camera and the preview running, e.g. while
  /// a result sheet is shown: the camera sends no frames meanwhile, so a
  /// paused scanner costs little more than the preview. While the camera is
  /// starting, it starts paused.
  Future<void> pause() async {
    _resumedWhileStopped = false;
    if (value.status == ScannerStatus.running) {
      _set(value.copyWith(status: ScannerStatus.paused));
    } else if (value.status == ScannerStatus.starting) {
      _pauseWhenStarted = true;
    } else if (_statusBeforeHide != null) {
      // In the background: the camera comes back paused.
      _statusBeforeHide = ScannerStatus.paused;
    }
  }

  /// Whether [pause] was called while the camera was starting.
  bool _pauseWhenStarted = false;

  /// Whether [resume] was called with no camera, such as while a hidden
  /// `BarcodeScanner` had let it go: it comes back scanning, not paused.
  bool _resumedWhileStopped = false;

  /// Resumes decoding after [pause] (or after a [DetectionMode.once] result).
  /// With [DetectionMode.distinct], the codes in view are reported anew.
  Future<void> resume() async {
    _pauseWhenStarted = false;
    // A hidden scanner let the camera go: it comes back scanning.
    _resumedWhileStopped = !value.status.hasCamera;
    if (_statusBeforeHide == ScannerStatus.paused) {
      // In the background: the camera comes back scanning.
      _statusBeforeHide = ScannerStatus.running;
    }
    if (value.status == ScannerStatus.paused) {
      _seen.clear();
      _set(value.copyWith(status: ScannerStatus.running));
      _source?.goOn();
      _wakeUp();
    }
  }

  /// Reads the barcodes in an image file, such as a photo picked from the
  /// gallery, with this controller's [formats] and [maxBarcodes], and
  /// reports them on [barcodes] like a camera frame: `onDetect` and the
  /// scanner templates see them too. Returns the capture, or `null` when
  /// the image has no barcode.
  ///
  /// The image is searched as thoroughly as by `BarcodeReader` (inverted
  /// codes included), with the other [options] of this controller. With
  /// [DetectionMode.once], a barcode found pauses the camera like a camera
  /// result.
  ///
  /// Throws [ImageDecodeException] if [encodedImage] is not a readable
  /// image or is too large (see `BarcodeReader.read`), and
  /// [EngineException] if the engine failed (see [EngineException]).
  Future<BarcodeCapture?> readImage(Uint8List encodedImage) async {
    final EngineReadResult result = await _photoEngine().readImage(
      encodedImage,
      EngineReadOptions.from(
        _formats,
        _options.copyWith(tryInvert: true, tryRotate: true, tryDownscale: true),
        maxSymbols: _maxBarcodes ?? 0,
      ),
    );
    final List<Barcode> barcodes = <Barcode>[
      for (final Barcode b in result.barcodes)
        if (b.isValid) b,
    ];
    if (_disposed) {
      return null;
    }
    if (barcodes.isEmpty) {
      _imagesWithoutCodes.value++;
      return null;
    }
    final BarcodeCapture capture = BarcodeCapture._(
      barcodes: barcodes,
      imageSize: Size(
        result.imageWidth.toDouble(),
        result.imageHeight.toDouble(),
      ),
      time: _now(),
      source: CaptureSource.image,
      positions: <BarcodePosition>[
        for (final Barcode b in barcodes) b.position,
      ],
      encoded: encodedImage,
    );
    if (!_barcodes.isClosed) {
      _barcodes.add(capture);
    }
    if (_detection == DetectionMode.once) {
      await pause();
    }
    return capture;
  }

  /// The last decoded camera frame in color, turned and mirrored the way
  /// the preview shows it, at most 1280 pixels on its longest side: the
  /// whole picture a code was found in, for example to keep it with the
  /// result or to freeze the screen on it. After [pause] it is the frame
  /// decoded last before it.
  ///
  /// ```dart
  /// await controller.pause();
  /// final ui.Image? frame = await controller.lastFrameImage();
  /// ```
  ///
  /// Each call makes a new image, which the caller disposes. `null` before
  /// the first decoded frame, after [stop] and [switchCamera] until the
  /// next one, and on the web, where frames are not kept in memory. For one
  /// barcode, cut out and straightened, use [BarcodeCapture.snapshot].
  Future<ui.Image?> lastFrameImage() async {
    final CameraFrame? frame = _lastFrame?.$1;
    FrameColors? colors = frame?.colors;
    FrameTransform? transform = frame?.transform;
    final CameraSource? source = _source;
    if (source != null && source.readsItself) {
      // Such a camera keeps the colors of a find with DetectionMode.once;
      // otherwise those of the next frame.
      if (value.status != ScannerStatus.paused || colors == null) {
        colors = null;
        if (value.status.hasCamera) {
          final int session = _session;
          final (FrameColors, FrameTransform)? next = await source.nextColors();
          if (next != null && session == _session) {
            (colors, transform) = next;
          }
        }
      }
    }
    if (colors == null || transform == null) {
      return null;
    }
    try {
      final (Uint8List rgba, int width, int height) = await compute(
        frameToRgba,
        (colors, _shown(transform)),
      );
      final Completer<ui.Image> image = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        rgba,
        width,
        height,
        ui.PixelFormat.rgba8888,
        image.complete,
      );
      return await image.future;
    } on Object {
      return null;
    }
  }

  /// Turns the torch on or off. No-op if [ScannerState.torch] is
  /// [TorchState.unavailable].
  ///
  /// The choice is kept: the torch comes on again when the camera opens
  /// again (after the background, [switchCamera] or [stop] and [start]).
  /// The constructor's `torch` is the choice before the first call.
  Future<void> setTorch(bool enabled) async {
    final CameraSource? source = _source;
    if (source == null || value.torch == TorchState.unavailable) {
      return;
    }
    _torch = enabled;
    await _setTorch(source, enabled);
  }

  Future<void> _setTorch(CameraSource source, bool enabled) async {
    final int session = _session;
    TorchState state;
    try {
      await source.setTorch(enabled);
      state = enabled ? TorchState.on : TorchState.off;
    } on Object {
      // The camera says it has no torch after all.
      state = TorchState.unavailable;
    }
    // A camera closed meanwhile has no torch to report.
    if (session == _session) {
      _set(value.copyWith(torch: state));
    }
  }

  /// Turns the torch on if it is off, and off if it is on.
  Future<void> toggleTorch() => setTorch(value.torch != TorchState.on);

  /// Zooms to [zoom], clamped to [ScannerState.minZoom] …
  /// [ScannerState.maxZoom]. Below 1 an iPhone's ultra-wide camera is used
  /// (0.5 is its whole view); it also focuses much closer. Where one camera
  /// joins several lenses ([ScannerState.lensZooms]), it changes lens by
  /// itself.
  Future<void> setZoom(double zoom) => _zoom(zoom);

  Future<void> _zoom(double zoom) async {
    final CameraSource? source = _source;
    final double clamped = zoom.clamp(
      value.minZoom,
      math.max(1.0, value.maxZoom),
    );
    if (source == null || !value.status.hasCamera) {
      return;
    }
    if (_ultraWide != null || _telephoto != null) {
      // Pinching sends many zooms while a lens opens: only the last one is
      // applied, so the lenses do not open one after the other.
      _wantedZoom = clamped;
      await (_zoomWorker ??= _applyWantedZoom().whenComplete(
        () => _zoomWorker = null,
      ));
      return;
    }
    final int session = _session;
    await source.setZoom(clamped);
    if (session == _session) {
      _set(value.copyWith(zoom: clamped));
    }
  }

  /// Focuses and meters exposure at [point], given as fractions of the
  /// camera preview as shown, not of the widget: (0, 0) is the preview's
  /// top-left corner, (1, 1) its bottom-right, also where the widget covers
  /// only part of it ([BoxFit.cover]). Values outside are clamped.
  /// `BarcodeScanner` calls this on tap; from a tap of your own, map the
  /// position with [ScannerLayout.previewRect]:
  ///
  /// ```dart
  /// final Rect preview = layout.previewRect!;
  /// controller.setFocusPoint(Offset(
  ///   (tap.dx - preview.left) / preview.width,
  ///   (tap.dy - preview.top) / preview.height,
  /// ));
  /// ```
  ///
  /// With [lock], focus and exposure stay on that place until [resetFocus]
  /// or a focus without `lock`, whatever the scene does, where the camera
  /// can hold them ([ScannerState.focusLocked] tells); `BarcodeScanner`
  /// locks on a long press.
  ///
  /// Does nothing where the camera cannot focus on a point.
  Future<void> setFocusPoint(Offset point, {bool lock = false}) async {
    final CameraSource? source = _source;
    if (source != null && value.status.hasCamera) {
      // The camera knows its preview as it shows it, not flipped here.
      final double x = point.dx.clamp(0, 1).toDouble();
      await source.setFocusPoint(
        Offset(_flipped ? 1 - x : x, point.dy.clamp(0, 1)),
        lock: lock,
      );
      _onSourceChanged();
    }
  }

  /// Makes the picture brighter (above 0) or darker by [offset] EV,
  /// clamped to [ScannerState.minExposureOffset] …
  /// [ScannerState.maxExposureOffset]; [ScannerState.exposureOffset] tells
  /// it. `BarcodeScanner` sets it when the sun beside a tap's focus square
  /// is dragged, and back to 0 on the next tap.
  ///
  /// Does nothing where the camera cannot
  /// ([ScannerState.canAdjustExposure]).
  Future<void> setExposureOffset(double offset) async {
    final CameraSource? source = _source;
    if (source == null ||
        !value.status.hasCamera ||
        !value.canAdjustExposure ||
        !offset.isFinite) {
      return;
    }
    final double clamped = offset.clamp(
      value.minExposureOffset,
      value.maxExposureOffset,
    );
    // Shown at once: a drag sends many offsets.
    _set(value.copyWith(exposureOffset: clamped));
    await source.setExposureOffset(clamped);
  }

  /// Lets the camera focus and meter on its own again, also from a lock
  /// ([setFocusPoint] with `lock`).
  Future<void> resetFocus() async {
    final CameraSource? source = _source;
    if (source != null && value.status.hasCamera) {
      await source.resetFocus();
      _onSourceChanged();
    }
  }

  /// Switches to the camera with [facing], or to the other one if `null`.
  ///
  /// Does nothing where the device has no camera on that side
  /// ([ScannerState.canSwitchCamera] is `false` once a camera has opened);
  /// if that turns out only when the camera opens, the camera that was
  /// open opens again. A paused scanner stays paused. While the camera is
  /// closed, only the camera [start] opens changes.
  Future<void> switchCamera([CameraFacing? facing]) async {
    final CameraFacing previous = _facing;
    final CameraFacing target = facing ?? previous.other;
    // A camera chosen by its id gives way to the main camera of the side,
    // also of its own side.
    final bool chosen = _cameraId != null;
    if ((target == previous && !chosen) ||
        (target != previous && _otherFacing == false)) {
      return;
    }
    _cameraId = null;
    _facing = target;
    final ScannerStatus status = value.status;
    if (status.hasCamera || status == ScannerStatus.starting) {
      final bool paused = _pausedNow;
      if (!await _restart(paused)) {
        return;
      }
      if (value.status == ScannerStatus.error &&
          value.error is CameraNotFoundException &&
          _facing == target) {
        // No camera there after all: back to the one that worked.
        _missing.add(target);
        _facing = previous;
        await _startUnlessHidden(paused);
      }
    } else {
      _set(value.copyWith(facing: target));
    }
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _session++;
    _endGlimpse();
    _wakeUp();
    _fade?.cancel();
    _lastFrame = null;
    _lifecycle?.dispose();
    final CameraSource? source = _source;
    _unlisten(source);
    if (source != null) {
      unawaited(source.close().whenComplete(source.dispose));
    }
    _disposed = true;
    unawaited(_barcodes.close());
    unawaited(_samples.close());
    _visible.dispose();
    _imagesWithoutCodes.dispose();
    _zoomGestureEnd?.cancel();
    _zoomGesture.dispose();
    super.dispose();
  }

  // --- decoding ------------------------------------------------------------

  Future<void> _loop(int session, CameraSource source) async {
    // Whether the decoder waited since the last frame it decoded: the
    // frames the camera sent meanwhile are not frames it missed.
    bool waited = false;
    while (session == _session && !_disposed) {
      if (value.status == ScannerStatus.paused && _glimpse == null) {
        waited = true;
        await (_resumed ??= Completer<void>()).future;
        continue;
      }
      final CameraFrame? frame;
      try {
        // A camera that reads itself is silent while there is nothing to
        // find, and watches for its own stalls.
        frame = source.readsItself
            ? await source.nextFrame()
            : await source.nextFrame().timeout(_cameraStall);
      } on ScannerException catch (e) {
        await _fail(e, session);
        return;
      } on TimeoutException {
        if (session != _session) {
          return;
        }
        if (value.status != ScannerStatus.running) {
          continue; // paused meanwhile: wait for the resume
        }
        debugPrint(
          'flutter_zxing: the camera sent no frame for '
          '${_cameraStall.inSeconds} s; opening it again',
        );
        _cameraRestarts++;
        unawaited(_reopen());
        return;
      }
      if (frame == null || session != _session || _disposed) {
        return;
      }
      if (value.status != ScannerStatus.running && _glimpse == null) {
        continue;
      }
      final (bool visible, Rect? crop) = source.readsItself
          ? (true, frame.readCrop)
          : _cropFor(_shown(frame.transform));
      if (!visible) {
        continue; // the scan window shows none of the frame
      }
      final Stopwatch clock = Stopwatch()..start();
      final EngineReadResult result;
      try {
        result = await frame
            .read(BarcodeEngine.scanner, crop, _readOptions)
            .timeout(_decodeStall);
      } on ScannerException catch (e) {
        await _fail(e, session);
        return;
      } on TimeoutException {
        // The frame stays with the stuck engine; the next one goes to a new
        // engine.
        debugPrint(
          'flutter_zxing: a frame took more than ${_decodeStall.inSeconds} s '
          'to decode; starting a new engine',
        );
        _engineRestarts++;
        unawaited(BarcodeEngine.scanner.shutdown());
        continue;
      } on Object catch (e) {
        // The engine restarts itself on the next call; give up only if it
        // keeps failing.
        if (++_engineFailures >= _maxEngineFailures) {
          await _fail(
            CameraFailureException('The barcode engine failed: $e'),
            session,
          );
          return;
        }
        continue;
      }
      _engineFailures = 0;
      if (session != _session || _disposed) {
        return;
      }
      if (value.status != ScannerStatus.running) {
        // Paused while it was decoded: nothing more is reported, only to a
        // glimpse.
        _glimpseAt(frame, result);
        waited = true;
        continue;
      }
      _lastFrame = (frame, crop);
      _onFrame(
        frame,
        result,
        crop,
        clock.elapsedMicroseconds,
        dropped: waited ? 0 : frame.dropped,
      );
      waited = false;
      final Duration? interval = _debugReadInterval;
      if (interval != null && clock.elapsed < interval) {
        await Future<void>.delayed(interval - clock.elapsed);
      }
    }
  }

  /// Opens the camera again, keeping a paused scanner paused.
  Future<void> _reopen() => _restart(_pausedNow);

  /// Whether the scanner is paused, or starts paused.
  bool get _pausedNow =>
      value.status == ScannerStatus.paused ||
      (value.status == ScannerStatus.starting && _pauseWhenStarted);

  /// Closes the camera and opens it again ([paused]: paused), for
  /// [switchCamera] and a stalled camera. Returns `false` if it gave up:
  /// the camera was stopped meanwhile by someone else ([stop], the
  /// background, [dispose]).
  Future<bool> _restart(bool paused) async {
    final Future<void> stopped = _stop();
    final int session = _session;
    await stopped;
    if (session != _session || _disposed) {
      return false;
    }
    await _startUnlessHidden(paused);
    return true;
  }

  /// [start] ([paused]: paused); in the background, where [stop] would
  /// close the camera again, it opens when the app returns.
  Future<void> _startUnlessHidden(bool paused) async {
    final AppLifecycleState? app = WidgetsBinding.instance.lifecycleState;
    if (stopInBackground &&
        (app == AppLifecycleState.hidden || app == AppLifecycleState.paused)) {
      _statusBeforeHide = paused ? ScannerStatus.paused : ScannerStatus.running;
      return;
    }
    _pauseWhenStarted = paused;
    await start();
  }

  /// The pixels of [frame] to decode: the scan window as the user sees it.
  /// The first value is `false` if the window shows none of the frame.
  (bool, Rect?) _cropFor(FrameTransform frame) {
    final Size display = frame.displaySize;
    final _View? view = _view;
    final FrameTransform? preview = _source?.previewTransform.value;
    Rect window;
    if (view == null || preview == null) {
      window = _scanWindow.resolve(display);
    } else {
      // The preview may come in another size than the frames (but shows the
      // same picture): scale between the two.
      final Size shown = preview.displaySize;
      final Rect? inPreview = PreviewFit(
        shown,
        view.size,
        view.fit,
      ).rectToFrame(_scanWindow.resolve(view.size));
      if (inPreview == null) {
        return (false, null);
      }
      final double sx = display.width / shown.width;
      final double sy = display.height / shown.height;
      window = Rect.fromLTRB(
        inPreview.left * sx,
        inPreview.top * sy,
        inPreview.right * sx,
        inPreview.bottom * sy,
      );
    }
    final Rect? crop = pixelCrop(frame.rectToFrame(window), frame.frameSize);
    if (crop == null) {
      return (false, null);
    }
    return (true, crop == Offset.zero & frame.frameSize ? null : crop);
  }

  void _onFrame(
    CameraFrame camera,
    EngineReadResult result,
    Rect? crop,
    int micros, {
    required int dropped,
  }) {
    final FrameTransform frame = _shown(camera.transform);
    final Size display = frame.displaySize;
    final List<Barcode> found = <Barcode>[
      for (final Barcode b in result.barcodes)
        if (b.isValid) b,
    ];
    final List<Barcode> barcodes = <Barcode>[
      for (final Barcode b in found) frame.barcodeToDisplay(b),
    ];
    final DateTime now = _now();
    if (_samples.hasListener) {
      _samples.add(
        ScannerFrameSample(
          found: barcodes.isNotEmpty,
          engineMicros: result.engineMicros,
          roundTripMicros: micros,
          latencyMicros: cameraClock.elapsedMicroseconds - camera.arrivalMicros,
          dropped: dropped,
          frameSize: frame.frameSize,
          crop: crop,
          failed: result.barcodes.length - found.length,
          details: result.details,
          reads: found,
        ),
      );
    }
    _follow(barcodes, display, now);
    _scheduleFade();

    _seen.removeWhere(
      (String _, DateTime seen) => now.difference(seen) > _repeatAfter,
    );
    if (barcodes.isEmpty) {
      return;
    }
    switch (_detection) {
      case DetectionMode.continuous:
        _emit(camera, found, barcodes, display, now);
      case DetectionMode.once:
        _emit(camera, found, barcodes, display, now);
        unawaited(pause());
      case DetectionMode.distinct:
        final List<int> fresh = <int>[
          for (int i = 0; i < barcodes.length; i++)
            if (!_seen.containsKey(_keyOf(barcodes[i]))) i,
        ];
        for (final Barcode b in barcodes) {
          _seen[_keyOf(b)] = now;
        }
        if (fresh.isNotEmpty) {
          _emit(
            camera,
            <Barcode>[for (final int i in fresh) found[i]],
            <Barcode>[for (final int i in fresh) barcodes[i]],
            display,
            now,
          );
        }
    }
  }

  static String _keyOf(Barcode b) =>
      '${b.format.index}|${b.text}|${b.bytes.length}';

  /// Matches the codes of a frame to the codes in view: each to the nearest
  /// one with the same content (two codes may have the same), a new one
  /// when there is none. A code the frame missed stays for [_outlineHold],
  /// so that codes neither flicker nor change their order.
  void _follow(List<Barcode> barcodes, Size frame, DateTime now) {
    if (_trackedIn != frame) {
      // Another camera or a turned device: positions start anew.
      _tracks.clear();
      _trackedIn = frame;
      _visible.value = null;
    }
    if (barcodes.isEmpty && _tracks.isEmpty) {
      return;
    }
    final double still = frame.shortestSide * 0.02;
    bool changed = false;
    final List<_Track> open = List<_Track>.of(_tracks);
    for (final Barcode found in barcodes) {
      final Offset center = found.position.bounds.center;
      _Track? nearest;
      double distance = double.infinity;
      for (final _Track track in open) {
        if (track.barcode.format != found.format ||
            track.barcode.text != found.text) {
          continue;
        }
        final double d =
            (track.barcode.position.bounds.center - center).distance;
        if (d < distance) {
          nearest = track;
          distance = d;
        }
      }
      if (nearest == null) {
        _tracks.add(_Track(_nextTrack++, found, found.position.corners, now));
        changed = true;
      } else {
        open.remove(nearest);
        changed |= nearest.update(found, now, still);
      }
    }
    final int before = _tracks.length;
    _tracks.removeWhere(
      (_Track track) => now.difference(track.seen) > _outlineHold,
    );
    if (!changed && _tracks.length == before) {
      // Nothing moved: the overlay is not built again for a code that only
      // trembles, 30 times a second while it is in view.
      return;
    }
    _visible.value = _tracks.isEmpty
        ? null
        : _Visible(<_Seen>[for (final _Track t in _tracks) t.seenAs], frame);
  }

  /// A camera that reads itself sends nothing while there is nothing to
  /// find: the outlines of codes that are gone fade out without a frame.
  Timer? _fade;

  void _scheduleFade() {
    _fade?.cancel();
    _fade = null;
    final Size? frame = _trackedIn;
    if (_tracks.isEmpty || frame == null || !(_source?.readsItself ?? false)) {
      return;
    }
    _fade = Timer(_outlineHold + const Duration(milliseconds: 50), () {
      _fade = null;
      if (!_disposed && _trackedIn == frame) {
        _follow(const <Barcode>[], frame, _now());
        _scheduleFade();
      }
    });
  }

  /// Reports [barcodes] ([raw]: the same in frame pixels) with the part of
  /// the frame around them, for [BarcodeCapture.snapshot].
  void _emit(
    CameraFrame camera,
    List<Barcode> raw,
    List<Barcode> barcodes,
    Size display,
    DateTime now,
  ) {
    if (_barcodes.isClosed) {
      return;
    }
    final List<BarcodePosition> positions = <BarcodePosition>[
      for (final Barcode b in raw) b.position,
    ];
    _barcodes.add(
      BarcodeCapture._(
        barcodes: barcodes,
        imageSize: display,
        time: now,
        source: CaptureSource.camera,
        cut: camera.cut(
          positions,
          linear: <bool>[for (final Barcode b in raw) b.format.isLinear],
        ),
        positions: positions,
        mirrored: camera.mirrored,
      ),
    );
  }

  Future<void> _fail(ScannerException error, int session) async {
    if (session != _session) {
      return;
    }
    _session++;
    _clearResults();
    _lastFrame = null;
    final CameraSource? source = _source;
    _unlisten(source);
    _set(_closed.copyWith(status: ScannerStatus.error, error: error));
    await source?.close();
  }

  /// Hands the code a glimpse looks for in [result] of [frame] to it.
  void _glimpseAt(CameraFrame frame, EngineReadResult result) {
    final _Glimpse? glimpse = _glimpse;
    if (glimpse == null) {
      return;
    }
    for (final Barcode b in result.barcodes) {
      if (!b.isValid ||
          b.format != glimpse.barcode.format ||
          b.text != glimpse.barcode.text) {
        continue;
      }
      glimpse.onFrame(
        BarcodeCapture._(
          barcodes: <Barcode>[_shown(frame.transform).barcodeToDisplay(b)],
          imageSize: frame.transform.displaySize,
          time: _now(),
          source: CaptureSource.camera,
          cut: frame.cut(
            <BarcodePosition>[b.position],
            linear: <bool>[b.format.isLinear],
          ),
          positions: <BarcodePosition>[b.position],
          mirrored: frame.mirrored,
        ),
      );
      return;
    }
  }

  /// Ends the glimpse, if any: a paused camera sends no more frames.
  void _endGlimpse() {
    final _Glimpse? glimpse = _glimpse;
    if (glimpse == null) {
      return;
    }
    glimpse.end.cancel();
    _glimpse = null;
    _pushSettings();
    if (!_disposed && value.status == ScannerStatus.paused) {
      _source?.setFramesWanted(false);
    }
  }

  void _wakeUp() {
    final Completer<void>? resumed = _resumed;
    _resumed = null;
    resumed?.complete();
  }

  void _clearResults() {
    _fade?.cancel();
    _fade = null;
    _seen.clear();
    _tracks.clear();
    if (!_disposed) {
      _visible.value = null;
    }
  }

  /// Follows [source]'s preview and the controls it changes by itself.
  void _listen(CameraSource source) {
    source.previewTransform.addListener(_onPreviewChanged);
    source.changes?.addListener(_onSourceChanged);
  }

  void _unlisten(CameraSource? source) {
    source?.previewTransform.removeListener(_onPreviewChanged);
    source?.changes?.removeListener(_onSourceChanged);
  }

  /// A lock of focus that began or ended, also by itself (another device),
  /// and a camera another app took or gave back.
  void _onSourceChanged() {
    if (!value.status.hasCamera || _disposed) {
      return;
    }
    final bool locked = _source?.focusLocked ?? false;
    final ScannerException? interruption = _source?.interruption;
    ScannerState next = value;
    if (locked != next.focusLocked) {
      next = next.copyWith(focusLocked: locked);
    }
    if (interruption != next.interruption) {
      next = next._interrupted(interruption);
    }
    if (next != value) {
      _set(next);
    }
  }

  void _onPreviewChanged() {
    _pushSettings();
    final Size? size = _source?.previewTransform.value?.displaySize;
    if (size != null && value.status.hasCamera && !_disposed) {
      final ScannerState before = value;
      _set(value.copyWith(previewSize: size));
      if (value == before) {
        // The preview is back at the same size (another lens opened, its
        // first frame arrived): a scanner built while it was missing shows
        // its placeholder until told.
        notifyListeners();
      }
    }
  }

  // --- background ----------------------------------------------------------

  void _onHide() {
    final ScannerStatus status = value.status;
    if (stopInBackground &&
        (status.hasCamera || status == ScannerStatus.starting)) {
      final bool paused =
          status == ScannerStatus.paused ||
          (status == ScannerStatus.starting && _pauseWhenStarted);
      unawaited(_stop());
      _statusBeforeHide = paused ? ScannerStatus.paused : ScannerStatus.running;
    }
  }

  void _onShow() {
    final ScannerStatus? before = _statusBeforeHide;
    _statusBeforeHide = null;
    if (before != null && value.status == ScannerStatus.idle) {
      _pauseWhenStarted = before == ScannerStatus.paused;
      unawaited(start());
    } else if (_widgets > 0 &&
        value.status == ScannerStatus.error &&
        value.error is CameraPermissionException) {
      // Back from the settings, where camera access may have been turned
      // on.
      unawaited(start());
    }
  }

  // --- widgets ---------------------------------------------------------------

  void _attach() {
    _widgets++;
    if (autoStart && value.status == ScannerStatus.idle) {
      _startedByWidget = true;
      // Starting changes the state at once, but its listeners hear of it
      // right after the build that shows the scanner, not in it: the app's
      // widgets built before the scanner in that frame listen too.
      _quiet = true;
      try {
        unawaited(start());
      } finally {
        _quiet = false;
      }
      if (_heldBack) {
        _heldBack = false;
        scheduleMicrotask(() {
          if (!_disposed) {
            notifyListeners();
          }
        });
      }
    }
  }

  /// Listeners are not told now ([_attach]); [_heldBack] when they missed
  /// a change.
  bool _quiet = false;
  bool _heldBack = false;

  @override
  void notifyListeners() {
    if (_quiet) {
      _heldBack = true;
      return;
    }
    super.notifyListeners();
  }

  void _detach() {
    _widgets--;
    if (_widgets == 0) {
      _view = null;
      if (_startedByWidget && !_disposed) {
        _startedByWidget = false;
        unawaited(stop());
      }
    }
  }

  void _layout(Size size, BoxFit fit) {
    final _View view = _View(size, fit);
    if (view != _view) {
      _view = view;
      _pushSettings();
    }
  }
}

extension on CameraFacing {
  /// The camera on the other side.
  CameraFacing get other =>
      this == CameraFacing.back ? CameraFacing.front : CameraFacing.back;
}

extension on ScannerStatus {
  /// Whether the camera is open.
  bool get hasCamera =>
      this == ScannerStatus.running || this == ScannerStatus.paused;
}

/// The barcodes in view of a controller, for the overlay.
@immutable
final class _Visible {
  const _Visible(this.barcodes, this.frameSize);

  /// In the order they came into view; positions in the display frame of
  /// [frameSize].
  final List<_Seen> barcodes;
  final Size frameSize;
}

/// A barcode in view as the overlay shows it.
@immutable
final class _Seen {
  const _Seen(this.id, this.barcode, this.corners);

  /// See [VisibleBarcode.id].
  final int id;
  final Barcode barcode;

  /// Smoothed corners in the display frame.
  final List<Offset> corners;
}

/// A barcode followed from frame to frame: the engine does not find every
/// code in every frame, and finds it a pixel or two off each time.
final class _Track {
  _Track(this.id, this.barcode, this.corners, this.seen);

  final int id;
  Barcode barcode;
  List<Offset> corners;
  DateTime seen;

  /// Takes [found], the same code in a newer frame: a small move is
  /// smoothed away, a large one followed at once, and a tremble of a pixel
  /// or two (a quarter of [still]) leaves the corners where they are.
  /// [still] is how far counts as small, in display frame pixels. Returns
  /// whether the corners moved.
  bool update(Barcode found, DateTime now, double still) {
    final List<Offset> next = found.position.corners;
    double moved = 0;
    for (int i = 0; i < 4; i++) {
      moved = math.max(moved, (next[i] - corners[i]).distance);
    }
    barcode = found;
    seen = now;
    if (moved <= still / 4) {
      return false;
    }
    corners = moved > still
        ? next
        : <Offset>[
            for (int i = 0; i < 4; i++) Offset.lerp(corners[i], next[i], 0.5)!,
          ];
    return true;
  }

  _Seen get seenAs => _Seen(id, barcode, corners);
}

/// Where a `BarcodeScanner` shows the preview.
@immutable
final class _View {
  const _View(this.size, this.fit);
  final Size size;
  final BoxFit fit;

  @override
  bool operator ==(Object other) =>
      other is _View && other.size == size && other.fit == fit;

  @override
  int get hashCode => Object.hash(size, fit);
}

/// While paused, the code a template's window still looks for.
final class _Glimpse {
  _Glimpse(this.barcode, this.onFrame, this.end);

  final Barcode barcode;
  final ValueChanged<BarcodeCapture> onFrame;

  /// Ends it.
  final Timer end;
}

/// For the scanner's templates. Not exported.
extension ScannerControllerGlimpse on ScannerController {
  /// While the scanner is paused on [barcode], reads the camera on for at
  /// most [within] and hands each frame [barcode] is found in (its format
  /// and text) to [onFrame], as a capture of that code alone: for a
  /// sharper picture of it than the frame it was read from. Nothing is
  /// reported on [ScannerController.barcodes], the outlines and
  /// [ScannerController.lastFrameImage] stay as they were.
  ///
  /// Ends after [within], with [endGlimpse], and when the scanner resumes,
  /// stops, fails or is disposed. Does nothing unless the scanner is
  /// paused; a new glimpse replaces the one before.
  void glimpse(
    Barcode barcode,
    Duration within,
    ValueChanged<BarcodeCapture> onFrame,
  ) {
    _endGlimpse();
    if (_disposed || value.status != ScannerStatus.paused) {
      return;
    }
    late final _Glimpse glimpse;
    glimpse = _Glimpse(
      barcode,
      onFrame,
      Timer(within, () {
        if (_glimpse == glimpse) {
          _endGlimpse();
        }
      }),
    );
    _glimpse = glimpse;
    // Reads every frame meanwhile, also with DetectionMode.once.
    _pushSettings();
    _source?.setFramesWanted(true);
    _wakeUp();
  }

  /// Ends a [glimpse].
  void endGlimpse() => _endGlimpse();

  /// Whether a [glimpse] reads the camera.
  bool get glimpsing => _glimpse != null;
}
