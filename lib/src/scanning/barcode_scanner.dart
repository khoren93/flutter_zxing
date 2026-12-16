part of 'scanner_controller.dart';

/// Builds what is drawn over the camera preview.
typedef ScannerOverlayBuilder =
    Widget Function(BuildContext context, ScannerLayout layout);

/// A camera preview that scans barcodes.
///
/// ```dart
/// BarcodeScanner(onDetect: (capture) => print(capture.barcode.text))
/// ```
///
/// Without a [controller] it creates one and disposes it with the widget;
/// pass your own to configure formats, the scan window or detection, and
/// to control the camera.
///
/// By default it dims the camera around the scan window, whose brackets
/// lock onto the code found, and outlines the codes. A [template] adds a
/// whole screen around it: buttons, hints and a result sheet:
///
/// ```dart
/// BarcodeScanner(
///   template: ScannerTemplate.minimal(),
///   theme: ScannerTheme(accent: Color(0xFFFF6A1A)),
/// )
/// ```
///
/// Replace the overlay with [overlayBuilder], or add your own buttons over
/// it with [foregroundBuilder]. Tap to focus and pinch to zoom are on.
///
/// While the scanner is not shown, such as under another page or in a tab
/// that is not selected ([TickerMode] off), it stops decoding, and after a
/// few seconds releases the camera; see [pauseWhenHidden].
class BarcodeScanner extends StatefulWidget {
  /// Creates a scanner.
  const BarcodeScanner({
    super.key,
    this.controller,
    this.onDetect,
    this.template,
    this.theme,
    this.texts,
    this.overlayBuilder,
    this.foregroundBuilder,
    this.errorBuilder,
    this.placeholderBuilder,
    this.onOpenSettings,
    this.onPickImage,
    this.fit = BoxFit.cover,
    this.tapToFocus = true,
    this.pinchToZoom = true,
    this.pauseWhenHidden = true,
  });

  /// The controller. `null` creates one with the [template]'s scan window,
  /// formats and detection, or with default settings.
  final ScannerController? controller;

  /// Called for every capture the controller reports.
  final ValueChanged<BarcodeCapture>? onDetect;

  /// A ready-made screen around the camera; see [ScannerTemplate].
  final ScannerTemplate? template;

  /// Colors and shapes, merged onto the [template]'s theme, which is
  /// merged onto the theme of a [ScannerScope] around the scanner.
  final ScannerTheme? theme;

  /// The texts; default those of a [ScannerScope] around the scanner, or
  /// the built-in translation for the app's locale
  /// ([ScannerLocalizations.of]).
  final ScannerLocalizations? texts;

  /// Builds the overlay while the camera runs, instead of the [template]'s
  /// or the default [ScannerOverlay]. Return `const SizedBox.shrink()` for
  /// none.
  final ScannerOverlayBuilder? overlayBuilder;

  /// Builds a layer of your own over the overlay (the [template]'s too),
  /// in every state of the camera ([ScannerLayout.state]), with the
  /// scanner's theme: buttons of your own beside the template's.
  ///
  /// ```dart
  /// BarcodeScanner(
  ///   template: ScannerTemplate.minimal(),
  ///   foregroundBuilder: (context, layout) => Positioned(
  ///     left: 16,
  ///     top: layout.scanWindow.bottom + 72,
  ///     child: ScannerButton(icon: ScannerIcons.binary, label: 'Help', onPressed: help),
  ///   ),
  /// )
  /// ```
  ///
  /// It is laid out in a [Stack] that fills the scanner; leave the rest of
  /// it free of taps, so they reach the overlay and the camera.
  final ScannerOverlayBuilder? foregroundBuilder;

  /// Opens the app's settings, where the user allows the camera: the
  /// default error view (and the [template]'s) then offers "Open Settings"
  /// when camera access is off, instead of "Try again". Opening the
  /// settings needs a plugin such as `app_settings`; default
  /// [ScannerTemplate.onOpenSettings].
  final VoidCallback? onOpenSettings;

  /// Called by the [template]'s photo button, and by its error view's,
  /// with the scanner's controller: the app picks photos, with
  /// `image_picker` or its own sources such as files or the clipboard, and
  /// reads them with [ScannerController.readImage]. The template shows the
  /// codes found, or says there is none. The buttons show only with it (or
  /// the template's [ScannerTemplate.onPickImage], which this replaces) and
  /// [ScannerTemplate.photoButton].
  ///
  /// ```dart
  /// onPickImage: (controller) async {
  ///   final photo = await ImagePicker().pickImage(source: ImageSource.gallery);
  ///   if (photo != null) await controller.readImage(await photo.readAsBytes());
  /// },
  /// ```
  final ValueChanged<ScannerController>? onPickImage;

  /// Shown instead of the preview when the camera cannot be used. Default
  /// [ScannerErrorView].
  final Widget Function(BuildContext context, ScannerException error)?
  errorBuilder;

  /// Shown while the camera is starting or stopped. Default
  /// [ScannerPlaceholder].
  final WidgetBuilder? placeholderBuilder;

  /// How the preview fills the widget. With [BoxFit.cover] (the default)
  /// the edges of the camera image may be cut off; the scan window and
  /// barcode outlines always match what is visible.
  final BoxFit fit;

  /// Focus where the user taps.
  final bool tapToFocus;

  /// Zoom with a pinch gesture.
  final bool pinchToZoom;

  /// While the scanner is not shown ([TickerMode] off: under another
  /// page, in a tab that is not selected), pause decoding, and release the
  /// camera after a few seconds; when it shows again, go on as before.
  /// Nothing is reported to `onDetect` meanwhile. `false` keeps the camera
  /// as it is.
  final bool pauseWhenHidden;

  @override
  State<BarcodeScanner> createState() => _BarcodeScannerState();
}

/// How long a hidden scanner keeps the camera, so that a quick look at
/// another tab does not open it again.
const Duration _releaseHidden = Duration(seconds: 3);

class _BarcodeScannerState extends State<BarcodeScanner> {
  ScannerController? _own;
  StreamSubscription<BarcodeCapture>? _detections;
  double _zoomAtPinchStart = 1;
  bool _pinching = false;

  /// A one-finger drag that makes the picture brighter or darker, beside a
  /// tap's square or a lock: where it began and the offset then; `null`
  /// for other drags.
  Offset? _exposureDragFrom;
  double _exposureAtDragStart = 0;

  /// The mark a press replaced while it might become a long one; back if
  /// it does not.
  _FocusMark? _beforeHold;

  /// Whether the exposure is being dragged: the focus mark stays meanwhile.
  final ValueNotifier<bool> _adjustingExposure = ValueNotifier<bool>(false);
  final BackdropKey _backdrop = BackdropKey();

  /// Where a tap focused, a long press that is locking focus, or the lock,
  /// in fractions of the preview as shown.
  final ValueNotifier<_FocusMark?> _focusMark = ValueNotifier<_FocusMark?>(
    null,
  );

  /// [BarcodeScanner.pauseWhenHidden]: whether tickers are on here, and
  /// whether the scanner is treated as hidden.
  bool _shown = true;
  bool _hidden = false;
  bool _firstDependencies = true;

  /// What hiding did, to undo when the scanner shows again: paused the
  /// camera, stopped it (and whether it was paused before).
  bool _pausedByHiding = false;
  bool _stoppedByHiding = false;
  bool _pausedBeforeStop = false;
  Timer? _release;

  /// Whether the blur the theme leaves to the scanner (a `null`
  /// [ScannerTheme.blur] or [ScannerTheme.scrimBlur]) is off for good: the
  /// device did not draw the frames in time with it.
  bool _blurTooSlow = false;
  bool _watchingFrames = false;
  int _framesSeen = 0;

  /// How long each judged frame took to build or to draw, whichever is
  /// longer.
  final List<Duration> _frameTimes = <Duration>[];

  /// Frames not judged after the watch starts: shaders compile, the camera
  /// opens.
  static const int _warmupFrames = 15;

  /// Frames judged, about three seconds. The blur goes at once when
  /// [_lateFrames] of them take longer than [_frameBudget], and after them
  /// when one in ten takes longer than [_frameRoom]: a device without that
  /// room misses frames now and then, which a device that keeps up never
  /// does. A blur kept after them is still watched by the same two rules
  /// over the last [_judgedFrames] frames, as the scanner can draw more
  /// later than in its first seconds (a code found, its picture in the
  /// window, a result sheet).
  static const int _judgedFrames = 90;
  static const int _lateFrames = 5;
  static const Duration _frameBudget = Duration(microseconds: 16667);
  static const Duration _frameRoom = Duration(milliseconds: 8);

  void _watchFrames(bool watch) {
    if (watch == _watchingFrames) {
      return;
    }
    _watchingFrames = watch;
    if (watch) {
      _framesSeen = 0;
      _frameTimes.clear();
      SchedulerBinding.instance.addTimingsCallback(_onTimings);
    } else {
      SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    }
  }

  void _onTimings(List<ui.FrameTiming> timings) {
    for (final ui.FrameTiming t in timings) {
      if (++_framesSeen <= _warmupFrames) {
        continue;
      }
      _frameTimes.add(
        t.rasterDuration > t.buildDuration ? t.rasterDuration : t.buildDuration,
      );
      if (_kept && _frameTimes.length > _judgedFrames) {
        _frameTimes.removeAt(0);
      }
      final int late = _frameTimes
          .where((Duration d) => d > _frameBudget)
          .length;
      if (late >= _lateFrames) {
        _dropBlur('$late of ${_frameTimes.length} late');
        return;
      }
      if (_kept) {
        // One in ten of the last frames over [_frameRoom].
        final int tight = _frameTimes
            .where((Duration d) => d > _frameRoom)
            .length;
        if (tight > _judgedFrames ~/ 10) {
          _dropBlur(
            '$tight of the last ${_frameTimes.length} took '
            '${_frameRoom.inMilliseconds} ms or more',
          );
          return;
        }
        continue;
      }
      if (_frameTimes.length >= _judgedFrames) {
        final List<Duration> sorted = List<Duration>.of(_frameTimes)..sort();
        final Duration p90 = sorted[(sorted.length * 0.9).floor()];
        final String why =
            'one in ten took ${p90.inMicroseconds / 1000} ms or more';
        if (p90 > _frameRoom) {
          _dropBlur(why);
          return;
        }
        _kept = true;
      }
    }
  }

  /// Stops watching the frames: the blur goes for good.
  void _dropBlur(String why) {
    _watchFrames(false);
    debugPrint(
      'flutter_zxing: the frames have no room for blur ($why); the '
      'scanner stops blurring (set ScannerTheme.blur and scrimBlur to '
      'choose)',
    );
    if (mounted) {
      setState(() => _blurTooSlow = true);
    }
  }

  /// Whether the first frames had room for the blur: from then on the
  /// last [_judgedFrames] frames are judged.
  bool _kept = false;

  ScannerController get _controller =>
      widget.controller ?? (_own ??= _create(widget.template));

  static ScannerController _create(ScannerTemplate? template) =>
      template == null
      ? ScannerController()
      : ScannerController.fromTemplate(template);

  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void didUpdateWidget(BarcodeScanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    final ScannerController? old = oldWidget.controller ?? _own;
    if (widget.controller != oldWidget.controller) {
      if (_pausedByHiding) {
        unawaited(old!.resume());
      }
      _disconnect(old!);
      if (oldWidget.controller == null) {
        _own?.dispose();
        _own = null;
      }
      _pausedByHiding = false;
      _stoppedByHiding = false;
      _connect();
      if (_hidden) {
        // The new controller hides as well.
        _hidden = false;
        _setHidden(true, now: true);
      }
    } else if (_own case final ScannerController own
        when widget.template != oldWidget.template) {
      final ScannerTemplate? template = widget.template;
      own
        ..formats = template?.formats
        ..scanWindow = template?.scanWindow ?? const ScanWindow.centered()
        ..detection = template?.detection ?? DetectionMode.distinct
        ..maxBarcodes = template == null ? 1 : template.maxBarcodes
        ..repeatAfter = template?.repeatAfter ?? const Duration(seconds: 1)
        ..mirror = template?.mirror ?? PreviewMirror.auto
        ..initialZoom = template?.initialZoom;
      // Only when the template's side changes: the user's choice of camera
      // stays through rebuilds that make the template anew.
      final CameraFacing? facing = template?.facing;
      if (facing != oldWidget.template?.facing) {
        unawaited(own.switchCamera(facing ?? CameraFacing.back));
      }
    }
    if (widget.pauseWhenHidden != oldWidget.pauseWhenHidden) {
      _setHidden(widget.pauseWhenHidden && !_shown);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shown = TickerMode.valuesOf(context).enabled;
    final bool first = _firstDependencies;
    _firstDependencies = false;
    _setHidden(widget.pauseWhenHidden && !_shown, now: first);
  }

  @override
  void dispose() {
    _watchFrames(false);
    _release?.cancel();
    if (_pausedByHiding) {
      unawaited(_controller.resume());
    }
    _disconnect(_controller);
    _own?.dispose();
    _focusMark.dispose();
    _adjustingExposure.dispose();
    super.dispose();
  }

  /// Locks focus and exposure at [at], in fractions of the preview, with a
  /// tick; the mark goes if the camera did not hold them.
  Future<void> _lockFocus(ScannerController controller, Offset at) async {
    final _FocusMark mark = _FocusMark(_FocusKind.locked, at);
    _focusMark.value = mark;
    unawaited(HapticFeedback.selectionClick());
    await controller.setFocusPoint(at, lock: true);
    if (mounted && !controller.value.focusLocked && _focusMark.value == mark) {
      _focusMark.value = null;
    }
  }

  /// Pauses the camera when the scanner hides and releases it a little
  /// later ([now]: at once, for a scanner hidden from the start); undoes
  /// that when it shows again.
  void _setHidden(bool hidden, {bool now = false}) {
    if (hidden == _hidden) {
      return;
    }
    _hidden = hidden;
    final ScannerController controller = _controller;
    if (hidden) {
      final ScannerStatus status = controller.value.status;
      if (status == ScannerStatus.running ||
          (status == ScannerStatus.starting && !controller._pauseWhenStarted)) {
        _pausedByHiding = true;
        unawaited(controller.pause());
      }
      _release?.cancel();
      _release = now ? null : Timer(_releaseHidden, _releaseCamera);
      if (now) {
        _releaseCamera();
      }
      return;
    }
    _release?.cancel();
    _release = null;
    final ScannerStatus status = controller.value.status;
    if (_stoppedByHiding) {
      final bool paused =
          _pausedBeforeStop &&
          !_pausedByHiding &&
          !controller._resumedWhileStopped;
      controller._resumedWhileStopped = false;
      _stoppedByHiding = false;
      _pausedByHiding = false;
      if (status == ScannerStatus.idle || status == ScannerStatus.error) {
        unawaited(controller.start());
        if (paused) {
          unawaited(controller.pause());
        }
      }
    } else if (_pausedByHiding) {
      _pausedByHiding = false;
      if (status == ScannerStatus.error) {
        // The camera failed meanwhile, such as taken by another page.
        unawaited(controller.start());
      } else {
        unawaited(controller.resume());
      }
    }
  }

  void _releaseCamera() {
    _release = null;
    if (!mounted || !_hidden) {
      return;
    }
    final ScannerController controller = _controller;
    final ScannerStatus status = controller.value.status;
    if (status.hasCamera || status == ScannerStatus.starting) {
      _stoppedByHiding = true;
      _pausedBeforeStop =
          status == ScannerStatus.paused || controller._pauseWhenStarted;
      unawaited(controller.stop());
    } else if (controller._statusBeforeHide case final ScannerStatus before) {
      // The app went to the background first, and the controller stopped
      // the camera itself: it opens again when this scanner shows, not when
      // the app returns.
      controller._statusBeforeHide = null;
      _stoppedByHiding = true;
      _pausedBeforeStop = before == ScannerStatus.paused;
    }
  }

  void _connect() {
    final ScannerController controller = _controller;
    _detections = controller.barcodes.listen(
      (BarcodeCapture capture) => widget.onDetect?.call(capture),
    );
    controller._attach();
  }

  void _disconnect(ScannerController controller) {
    unawaited(_detections?.cancel());
    _detections = null;
    controller._detach();
  }

  @override
  Widget build(BuildContext context) {
    final ScannerController controller = _controller;
    final Orientation shape = MediaQuery.orientationOf(context);
    final ScannerTemplate? template = widget.template;
    // A scope around the scanner gives the app's theme and texts; the
    // template's theme and the scanner's own go on top.
    final ScannerScope? around = context
        .dependOnInheritedWidgetOfExactType<ScannerScope>();
    ScannerTheme theme = (around?.theme ?? const ScannerTheme())
        .merge(template?.theme)
        .merge(widget.theme);
    // Blur left to the scanner goes when the device cannot draw it in time.
    final bool autoBlur = theme.blur == null || theme.scrimBlur == null;
    if (_blurTooSlow) {
      theme = theme.copyWith(
        blur: theme.blur ?? false,
        scrimBlur: theme.scrimBlur ?? false,
      );
    }
    _watchFrames(autoBlur && !_blurTooSlow && _shown);
    return resolvedScannerScope(
      context,
      theme: theme,
      texts: widget.texts ?? around?.texts,
      child: BackdropGroup(
        backdropKey: _backdrop,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size size = constraints.biggest;
            controller._layout(size, widget.fit);
            // Telling the camera about the UI's shape can turn the preview,
            // which rebuilds this widget: not while it is being built.
            if (controller._source?.uiShape != shape) {
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => controller._source?.uiShape = shape,
              );
            }
            return ValueListenableBuilder<ScannerState>(
              valueListenable: controller,
              builder: (BuildContext context, ScannerState state, Widget? _) =>
                  _buildState(context, controller, state, size),
            );
          },
        ),
      ),
    );
  }

  Widget _buildState(
    BuildContext context,
    ScannerController controller,
    ScannerState state,
    Size size,
  ) {
    final ScannerTemplate? template = widget.template;
    final bool templateOverlay =
        template != null && widget.overlayBuilder == null;
    // Another app holding the camera shows as an error until it comes back.
    final ScannerException? error = state.status == ScannerStatus.error
        ? state.error
        : state.interruption;
    final bool failed = error != null;
    final CameraSource? source = controller._source;
    final FrameTransform? preview = source?.previewTransform.value;
    final bool ready =
        !failed && source != null && preview != null && state.status.hasCamera;
    final PreviewFit? fit = ready
        ? PreviewFit(preview.displaySize, size, widget.fit)
        : null;

    final Widget base;
    if (ready) {
      // Rebuilt on every change of the transform, not only of its size: a
      // turn that keeps the shape (frames turned by the camera after the UI
      // turned) still changes how the preview is turned.
      base = ValueListenableBuilder<FrameTransform?>(
        valueListenable: source.previewTransform,
        builder: (BuildContext context, FrameTransform? transform, Widget? _) =>
            FittedBox(
              fit: widget.fit,
              clipBehavior: Clip.hardEdge,
              child: SizedBox.fromSize(
                size: (transform ?? preview).displaySize,
                // Flipped here when the controller's mirror differs from
                // what the camera shows.
                child: Transform.flip(
                  flipX: controller._flipped,
                  child: source.buildPreview(),
                ),
              ),
            ),
      );
    } else if (failed) {
      base =
          widget.errorBuilder?.call(context, error) ??
          (templateOverlay
              ? const SizedBox.expand()
              : ScannerErrorView(
                  error,
                  onRetry: () => unawaited(controller.start()),
                  onOpenSettings:
                      widget.onOpenSettings ?? template?.onOpenSettings,
                ));
    } else {
      base =
          widget.placeholderBuilder?.call(context) ??
          (templateOverlay
              ? const SizedBox.expand()
              : ScannerPlaceholder(
                  scanWindow: controller.scanWindow,
                  // Stopped, not starting: no "Starting the camera".
                  starting: state.status != ScannerStatus.idle,
                ));
    }

    ScannerLayout layoutOf(_Visible? visible) => ready
        ? _layoutOf(controller, state, size, fit!, preview, visible)
        : ScannerLayout(
            size: size,
            scanWindow: controller.scanWindow.resolve(size),
            barcodes: const <VisibleBarcode>[],
            state: state,
            controller: controller,
          );

    Widget? overlay;
    if (templateOverlay || ready) {
      overlay = ValueListenableBuilder<_Visible?>(
        valueListenable: controller._visible,
        builder: (BuildContext context, _Visible? visible, Widget? _) {
          final ScannerLayout layout = layoutOf(visible);
          if (templateOverlay) {
            return TemplateOverlay(
              template: template,
              layout: layout,
              drawPlaceholder: widget.placeholderBuilder == null,
              drawError: widget.errorBuilder == null,
              onOpenSettings: widget.onOpenSettings ?? template.onOpenSettings,
              onPickImage: switch (widget.onPickImage ?? template.onPickImage) {
                final ValueChanged<ScannerController> pick => () => pick(
                  controller,
                ),
                null => null,
              },
              imagesWithoutCodes: controller._imagesWithoutCodes,
            );
          }
          return widget.overlayBuilder?.call(context, layout) ??
              ScannerOverlay(layout);
        },
      );
    }
    final ScannerOverlayBuilder? foreground = widget.foregroundBuilder;

    final bool focus = ready && widget.tapToFocus;
    final bool zoom = ready && widget.pinchToZoom;
    // After a tap or a lock, one finger up or down makes the picture
    // brighter or darker, as in the system's camera.
    final bool exposure = focus && state.canAdjustExposure;
    // A long press locks focus and exposure where the camera can hold them;
    // elsewhere it is a tap.
    final bool lockable = focus && controller._capabilities.canLockFocus;
    // A place in the widget in fractions of the preview as shown, and back.
    Offset toPreview(Offset local) {
      final Offset p = fit!.toFrame(local);
      return Offset(
        p.dx / preview!.displaySize.width,
        p.dy / preview.displaySize.height,
      );
    }

    Offset toView(Offset at) => fit!.toView(
      Offset(
        at.dx * preview!.displaySize.width,
        at.dy * preview.displaySize.height,
      ),
    );
    // Gestures go to the preview only: the overlay's buttons, pills and
    // sheets take their own taps, and the camera gets the rest.
    Widget camera = !focus && !zoom
        ? base
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: focus
                ? (TapUpDetails details) {
                    final Offset at = toPreview(details.localPosition);
                    _focusMark.value = _FocusMark(_FocusKind.tap, at);
                    unawaited(controller.setFocusPoint(at));
                    // A new place is metered as it is.
                    if (state.exposureOffset != 0) {
                      unawaited(controller.setExposureOffset(0));
                    }
                  }
                : null,
            onLongPressDown: lockable
                ? (LongPressDownDetails details) {
                    _beforeHold = _focusMark.value;
                    _focusMark.value = _FocusMark(
                      _FocusKind.hold,
                      toPreview(details.localPosition),
                    );
                  }
                : null,
            onLongPressCancel: lockable
                ? () {
                    if (_focusMark.value?.kind == _FocusKind.hold) {
                      // Not a long press after all: a drag of the sun beside
                      // the mark before it, a pinch, or a tap that places a
                      // new one.
                      _focusMark.value = _beforeHold;
                    }
                    _beforeHold = null;
                  }
                : null,
            onLongPressStart: lockable
                ? (LongPressStartDetails details) => unawaited(
                    _lockFocus(controller, toPreview(details.localPosition)),
                  )
                : null,
            onScaleStart: zoom || exposure
                ? (ScaleStartDetails details) {
                    _zoomAtPinchStart = state.zoom;
                    final _FocusKind? kind =
                        (_focusMark.value?.kind == _FocusKind.hold
                                ? _beforeHold
                                : _focusMark.value)
                            ?.kind;
                    _exposureDragFrom =
                        exposure &&
                            details.pointerCount == 1 &&
                            (kind == _FocusKind.tap ||
                                kind == _FocusKind.locked)
                        ? details.localFocalPoint
                        : null;
                    _exposureAtDragStart = state.exposureOffset;
                  }
                : null,
            onScaleUpdate: zoom || exposure
                ? (ScaleUpdateDetails details) {
                    if (details.pointerCount > 1) {
                      if (!zoom) {
                        return;
                      }
                      _exposureDragFrom = null;
                      _adjustingExposure.value = false;
                      if (!_pinching) {
                        _pinching = true;
                        controller._pinching(true);
                      }
                      unawaited(
                        controller.setZoom(_zoomAtPinchStart * details.scale),
                      );
                    } else if (_exposureDragFrom case final Offset from) {
                      _adjustingExposure.value = true;
                      // The whole range over 200 pixels; up is brighter.
                      final double range =
                          state.maxExposureOffset - state.minExposureOffset;
                      final double dy = details.localFocalPoint.dy - from.dy;
                      unawaited(
                        controller.setExposureOffset(
                          _exposureAtDragStart - dy * range / 200,
                        ),
                      );
                    }
                  }
                : null,
            onScaleEnd: zoom || exposure
                ? (ScaleEndDetails _) {
                    _exposureDragFrom = null;
                    _adjustingExposure.value = false;
                    if (_pinching) {
                      _pinching = false;
                      controller._pinching(false);
                    }
                  }
                : null,
            child: base,
          );
    if (lockable && !state.focusLocked) {
      // For screen readers, the long press's lock on the scan window.
      camera = Semantics(
        customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
          CustomSemanticsAction(
            label: ScannerLocalizations.of(context).lockFocusOnWindow,
          ): () => unawaited(
            _lockFocus(
              controller,
              toPreview(controller.scanWindow.resolve(size).center),
            ),
          ),
        },
        child: camera,
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        KeyedSubtree(
          key: ValueKey<String>(
            ready
                ? 'preview'
                : failed
                ? 'error'
                : 'placeholder',
          ),
          child: camera,
        ),
        if (overlay != null)
          KeyedSubtree(key: const ValueKey<String>('overlay'), child: overlay),
        if (focus)
          KeyedSubtree(
            key: const ValueKey<String>('focus'),
            child: _FocusMarks(
              mark: _focusMark,
              adjusting: _adjustingExposure,
              controller: controller,
              toView: toView,
            ),
          ),
        if (foreground != null)
          KeyedSubtree(
            key: const ValueKey<String>('foreground'),
            child: ValueListenableBuilder<_Visible?>(
              valueListenable: controller._visible,
              builder: (BuildContext context, _Visible? visible, Widget? _) =>
                  Stack(
                    fit: StackFit.expand,
                    children: <Widget>[foreground(context, layoutOf(visible))],
                  ),
            ),
          ),
      ],
    );
  }

  /// The overlay's view of the controller: everything in widget pixels.
  static ScannerLayout _layoutOf(
    ScannerController controller,
    ScannerState state,
    Size size,
    PreviewFit fit,
    FrameTransform preview,
    _Visible? visible,
  ) {
    final List<VisibleBarcode> barcodes = <VisibleBarcode>[];
    if (visible != null) {
      // Frames may come in another size than the preview: scale first.
      final double sx = preview.displaySize.width / visible.frameSize.width;
      final double sy = preview.displaySize.height / visible.frameSize.height;
      for (final _Seen seen in visible.barcodes) {
        barcodes.add(
          VisibleBarcode(seen.barcode, <Offset>[
            for (final Offset c in seen.corners)
              fit.toView(Offset(c.dx * sx, c.dy * sy)),
          ], id: seen.id),
        );
      }
    }
    return ScannerLayout(
      previewRect: Rect.fromPoints(
        fit.toView(Offset.zero),
        fit.toView(preview.displaySize.bottomRight(Offset.zero)),
      ),
      size: size,
      scanWindow: controller.scanWindow.resolve(size),
      barcodes: barcodes,
      state: state,
      controller: controller,
    );
  }
}

/// What an overlay needs to know, already in the coordinates of the
/// `BarcodeScanner` widget.
@immutable
final class ScannerLayout {
  /// Creates a layout.
  const ScannerLayout({
    required this.size,
    required this.scanWindow,
    required this.barcodes,
    required this.state,
    required this.controller,
    this.previewRect,
  });

  /// Size of the scanner widget.
  final Size size;

  /// Where the whole camera preview lies in the widget; it may reach past
  /// the widget's edges. `null` until the preview shows.
  final Rect? previewRect;

  /// The scan window.
  final Rect scanWindow;

  /// The barcodes in view, in the order they came into view. A barcode
  /// stays a moment after the camera last read it, so that frames that
  /// miss it do not make it flicker.
  final List<VisibleBarcode> barcodes;

  /// Camera state (torch, zoom, status).
  final ScannerState state;

  /// The controller, for buttons in the overlay.
  final ScannerController controller;
}

/// A barcode in view, positioned in the scanner widget.
@immutable
final class VisibleBarcode {
  /// Creates a visible barcode.
  const VisibleBarcode(this.barcode, this.corners, {this.id = 0});

  /// The barcode.
  final Barcode barcode;

  /// Stays the same while the barcode stays in view, and differs between
  /// barcodes in view, even two with the same content: a key for a widget
  /// that follows it.
  final int id;

  /// Its corners in widget coordinates (top-left, top-right, bottom-right,
  /// bottom-left of the symbol).
  final List<Offset> corners;

  /// The smallest rectangle containing [corners].
  Rect get bounds => BarcodePosition(
    topLeft: corners[0],
    topRight: corners[1],
    bottomRight: corners[2],
    bottomLeft: corners[3],
  ).bounds;
}

/// How [scanBarcode] shows its scanner.
enum ScannerPresentation {
  /// A full-screen page.
  page,

  /// A sheet over the lower part of the screen; the page under it, such as
  /// the form being filled in, stays in view. A tap above it closes it.
  sheet,
}

/// Opens a scanner and returns the first barcode found (and accepted by
/// [check]), or `null` if the user closes it.
///
/// ```dart
/// final Barcode? barcode = await scanBarcode(context, formats: {BarcodeFormat.qrCode});
/// ```
///
/// The screen is [template] (default [ScannerTemplate.minimal]) without
/// its result sheet: the brackets lock onto the code and the screen
/// closes. Everything else of the template stays; one that collects codes
/// or keeps scanning takes one code here. [formats], [scanWindow],
/// [facing], [hint] and [check] replace the template's; [hint] is shown
/// under the scan window, e.g. "Point the camera at a QR code" (pass your
/// own localized text, or an empty string for none). A [check] that
/// refuses a code keeps the scanner open with the verdict's text.
/// [presentation] opens it as a page or as a sheet.
///
/// The theme and texts of a [ScannerScope] around [context] apply, under
/// the template's theme, [theme] and [texts].
Future<Barcode?> scanBarcode(
  BuildContext context, {
  Set<BarcodeFormat>? formats,
  ScanWindow? scanWindow,
  CameraFacing? facing,
  String? hint,
  ScannerCheck? check,
  ScannerPresentation presentation = ScannerPresentation.page,
  ScannerTemplate? template,
  ScannerTheme? theme,
  ScannerLocalizations? texts,
}) {
  final ScannerTemplate base = template ?? const ScannerTemplate.minimal();
  final ScannerTemplate page = base.copyWith(
    scanWindow: scanWindow,
    formats: formats == null ? null : () => formats,
    hint: hint == null ? null : () => hint,
    facing: facing == null ? null : () => facing,
    check: check == null ? null : () => check,
    // One code and the screen closes: a template that collects codes or
    // keeps scanning takes one at a time here.
    mode: switch (base.mode) {
      ScannerMode.collect || ScannerMode.continuous => ScannerMode.single,
      final ScannerMode mode => mode,
    },
    showResult: false,
    closeOnResult: true,
    // It counts the codes of a scanner that keeps scanning.
    counter: false,
  );
  return _pushScanner<Barcode>(
    context,
    template: page,
    presentation: presentation,
    theme: theme,
    texts: texts,
  );
}

/// Opens [template] as a screen of its own, with its result sheet, and
/// returns what the sheet passes to `ScannerResult.finish`, or `null` if
/// the user closes it. For a code that needs more than [scanBarcode]
/// gives, such as the customer a loyalty card belongs to:
///
/// ```dart
/// final Customer? customer = await openScanner<Customer>(
///   context,
///   template: ScannerTemplate.loyalty(
///     check: (barcode) async {
///       final Customer? c = await customers.find(barcode.text);
///       if (c == null) return const ScanVerdict.reject(title: 'Unknown card');
///       return ScanVerdict.accept(title: c.name, data: c);
///     },
///     actionsBuilder: (context, result) => [
///       ScannerAction(
///         label: 'Attach to the sale',
///         primary: true,
///         onPressed: () => result.finish(result.verdict?.data),
///       ),
///       ScannerAction.scanAgain(result.scanAgain),
///     ],
///   ),
/// );
/// ```
///
/// The theme and texts of a [ScannerScope] around [context] apply, under
/// the template's theme, [theme] and [texts]. [presentation] opens it as
/// a page or as a sheet.
Future<T?> openScanner<T>(
  BuildContext context, {
  ScannerTemplate template = const ScannerTemplate.minimal(),
  ScannerPresentation presentation = ScannerPresentation.page,
  ScannerTheme? theme,
  ScannerLocalizations? texts,
}) => _pushScanner<T>(
  context,
  template: template,
  presentation: presentation,
  theme: theme,
  texts: texts,
);

/// Opens a scanner that accepts only content of the kind [T], such as an
/// `OtpContent` or a `WifiContent`, and returns it, or `null` if the user
/// closes the scanner. Other codes are refused with [reject] (by default
/// [ScannerLocalizations.rejected]) and the scanner stays open. The other
/// parameters are those of [scanBarcode].
///
/// ```dart
/// final OtpContent? otp = await scanContent<OtpContent>(
///   context,
///   hint: 'Scan the QR code your service shows',
///   reject: const ScanVerdict.reject(title: 'Not a 2FA code'),
/// );
/// ```
Future<T?> scanContent<T extends BarcodeContent>(
  BuildContext context, {
  Set<BarcodeFormat>? formats,
  ScanWindow? scanWindow,
  CameraFacing? facing,
  String? hint,
  ScanVerdict? reject,
  ScannerPresentation presentation = ScannerPresentation.page,
  ScannerTemplate? template,
  ScannerTheme? theme,
  ScannerLocalizations? texts,
}) async {
  final Barcode? barcode = await scanBarcode(
    context,
    formats: formats,
    scanWindow: scanWindow,
    facing: facing,
    hint: hint,
    check: acceptOnly<T>(reject: reject),
    presentation: presentation,
    template: template,
    theme: theme,
    texts: texts,
  );
  return switch (barcode?.content) {
    final T content => content,
    _ => null,
  };
}

/// A [ScannerCheck] that accepts only content of the kind [T] and refuses
/// the rest with [reject] (by default [ScannerLocalizations.rejected]).
///
/// ```dart
/// ScannerTemplate.content(check: acceptOnly<WifiContent>(
///   reject: const ScanVerdict.reject(title: 'Not a Wi‑Fi code'),
/// ))
/// ```
ScannerCheck acceptOnly<T extends BarcodeContent>({ScanVerdict? reject}) =>
    (Barcode barcode) =>
        barcode.content is T ? null : reject ?? const ScanVerdict.reject();

Future<T?> _pushScanner<T>(
  BuildContext context, {
  required ScannerTemplate template,
  required ScannerPresentation presentation,
  ScannerTheme? theme,
  ScannerLocalizations? texts,
}) {
  final ScannerTemplate page = template;
  // The route is built under the navigator: take the caller's scope along.
  final ScannerScope? around = context
      .getInheritedWidgetOfExactType<ScannerScope>();
  final ScannerLocalizations resolved =
      texts ?? ScannerLocalizations.of(context);
  // The page has no Material: keep the caller's font.
  final TextStyle text = DefaultTextStyle.of(context).style;
  final Widget scanner = ScannerScope(
    theme: around?.theme ?? const ScannerTheme(),
    texts: resolved,
    child: DefaultTextStyle(
      style: text,
      child: _ScanPage(
        template: page,
        theme: theme,
        sheet: presentation == ScannerPresentation.sheet,
      ),
    ),
  );
  return Navigator.of(context).push<T>(switch (presentation) {
    ScannerPresentation.page => PageRouteBuilder<T>(
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder:
          (BuildContext context, Animation<double> _, Animation<double> _) =>
              scanner,
      transitionsBuilder:
          (
            BuildContext context,
            Animation<double> animation,
            Animation<double> _,
            Widget child,
          ) => FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          ),
    ),
    ScannerPresentation.sheet => PageRouteBuilder<T>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: const Color(0x6B06090D),
      barrierLabel: resolved.close,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder:
          (BuildContext context, Animation<double> _, Animation<double> _) =>
              scanner,
      transitionsBuilder:
          (
            BuildContext context,
            Animation<double> animation,
            Animation<double> _,
            Widget child,
          ) => SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
                .animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                    reverseCurve: Curves.easeInCubic,
                  ),
                ),
            child: child,
          ),
    ),
  });
}

class _ScanPage extends StatelessWidget {
  const _ScanPage({
    required this.template,
    required this.theme,
    required this.sheet,
  });

  final ScannerTemplate template;
  final ScannerTheme? theme;
  final bool sheet;

  @override
  Widget build(BuildContext context) {
    // The template's overlay closes the page with the code accepted.
    final Widget scanner = BarcodeScanner(template: template, theme: theme);
    if (!sheet) {
      return ColoredBox(color: const Color(0xFF000000), child: scanner);
    }
    final Size screen = MediaQuery.sizeOf(context);
    final double height = math.min(
      screen.height - MediaQuery.viewPaddingOf(context).top - 24,
      math.max(420, screen.height * 0.62),
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 640, maxHeight: height),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: ColoredBox(
            color: const Color(0xFF000000),
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                // The sheet is below the status bar.
                MediaQuery.removeViewPadding(
                  context: context,
                  removeTop: true,
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: scanner,
                  ),
                ),
                // A handle: the sheet can be closed.
                const Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: IgnorePointer(
                      child: SizedBox(
                        width: 40,
                        height: 5,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0x8CFFFFFF),
                            borderRadius: BorderRadius.all(Radius.circular(3)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _FocusKind {
  /// A tap focused there: a square that fades.
  tap,

  /// A finger rests there: a line runs round the square until it locks.
  hold,

  /// Focus and exposure are held there.
  locked,
}

/// A mark of focus on the preview, at [at] in fractions of the preview as
/// shown. Each mark is new: the same place twice starts again.
final class _FocusMark {
  _FocusMark(this.kind, this.at);

  final _FocusKind kind;
  final Offset at;
}

/// The marks of focus over the preview: the square of a tap, the line of a
/// long press, and the amber square of a lock while it holds.
class _FocusMarks extends StatefulWidget {
  const _FocusMarks({
    required this.mark,
    required this.adjusting,
    required this.controller,
    required this.toView,
  });

  final ValueNotifier<_FocusMark?> mark;

  /// Whether the exposure is being dragged: the mark holds still.
  final ValueListenable<bool> adjusting;
  final ScannerController controller;

  /// A place in fractions of the preview, in the widget.
  final Offset Function(Offset at) toView;

  @override
  State<_FocusMarks> createState() => _FocusMarksState();
}

class _FocusMarksState extends State<_FocusMarks>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(vsync: this);
  bool _wasLocked = false;
  double _exposure = 0;

  static const Map<_FocusKind, Duration> _durations = <_FocusKind, Duration>{
    _FocusKind.tap: Duration(milliseconds: 1000),
    // As long as the press takes to become a long one.
    _FocusKind.hold: kLongPressTimeout,
    _FocusKind.locked: Duration(milliseconds: 250),
  };

  @override
  void initState() {
    super.initState();
    widget.mark.addListener(_onMark);
    widget.adjusting.addListener(_onAdjusting);
    widget.controller.addListener(_onState);
    _wasLocked = widget.controller.value.focusLocked;
    _exposure = widget.controller.value.exposureOffset;
    _time.addStatusListener(_onTime);
  }

  @override
  void didUpdateWidget(_FocusMarks old) {
    super.didUpdateWidget(old);
    if (old.mark != widget.mark) {
      old.mark.removeListener(_onMark);
      widget.mark.addListener(_onMark);
    }
    if (old.adjusting != widget.adjusting) {
      old.adjusting.removeListener(_onAdjusting);
      widget.adjusting.addListener(_onAdjusting);
    }
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onState);
      widget.controller.addListener(_onState);
      _wasLocked = widget.controller.value.focusLocked;
    }
  }

  @override
  void dispose() {
    widget.mark.removeListener(_onMark);
    widget.adjusting.removeListener(_onAdjusting);
    widget.controller.removeListener(_onState);
    _time.dispose();
    super.dispose();
  }

  void _onMark() {
    final _FocusMark? mark = widget.mark.value;
    if (mark == null) {
      _time.stop();
    } else {
      // With a sun beside it, long enough to reach for the sun.
      _time.duration =
          mark.kind == _FocusKind.tap &&
              widget.controller.value.canAdjustExposure
          ? const Duration(milliseconds: 2000)
          : _durations[mark.kind];
      unawaited(_time.forward(from: 0));
    }
    setState(() {});
  }

  /// A tap's square is gone once it faded.
  void _onTime(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        widget.mark.value?.kind == _FocusKind.tap) {
      widget.mark.value = null;
    }
  }

  /// A tap's square stays while its sun is dragged, and fades after.
  void _onAdjusting() {
    if (widget.mark.value?.kind != _FocusKind.tap) {
      return;
    }
    if (widget.adjusting.value) {
      _time
        ..stop()
        ..value = math.min(_time.value, 0.2);
    } else {
      unawaited(_time.forward());
    }
  }

  /// The lock ended (a tap, the pill, another camera): its mark goes. The
  /// sun follows the exposure.
  void _onState() {
    final ScannerState state = widget.controller.value;
    final bool locked = state.focusLocked;
    if (_wasLocked && !locked && widget.mark.value?.kind == _FocusKind.locked) {
      widget.mark.value = null;
    }
    _wasLocked = locked;
    if (state.exposureOffset != _exposure) {
      _exposure = state.exposureOffset;
      if (widget.mark.value != null) {
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final _FocusMark? mark = widget.mark.value;
    if (mark == null) {
      return const SizedBox.shrink();
    }
    final ScannerTheme theme = ScannerTheme.of(context);
    final Offset at = widget.toView(mark.at);
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final ScannerState state = widget.controller.value;
    // The sun's place beside the square: -1 (darkest) … 1 (brightest).
    final double reach = math.max(
      state.maxExposureOffset.abs(),
      state.minExposureOffset.abs(),
    );
    final double? sun =
        state.canAdjustExposure && mark.kind != _FocusKind.hold && reach > 0
        ? (state.exposureOffset / reach).clamp(-1, 1).toDouble()
        : null;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _time,
        builder: (BuildContext context, Widget? _) {
          final double t = still && mark.kind != _FocusKind.hold
              ? 1
              : _time.value;
          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              CustomPaint(
                painter: _FocusMarkPainter(
                  kind: mark.kind,
                  at: at,
                  t: t,
                  window: theme.windowColor,
                  signal: theme.signalColor,
                  sun: sun,
                ),
              ),
              if (mark.kind == _FocusKind.locked)
                // The lock's badge on the square's corner.
                Positioned(
                  left: at.dx + _FocusMarkPainter.side / 2 - 12,
                  top: at.dy - _FocusMarkPainter.side / 2 - 12,
                  width: 24,
                  height: 24,
                  child: Opacity(
                    opacity: t,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: theme.signalColor,
                      ),
                      child: Center(
                        child: ScannerIcon(
                          theme.icons.focusLock,
                          size: 14,
                          color: theme.onSignalColor,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _FocusMarkPainter extends CustomPainter {
  _FocusMarkPainter({
    required this.kind,
    required this.at,
    required this.t,
    required this.window,
    required this.signal,
    this.sun,
  });

  /// The square's side, and that of a long press, which is a little
  /// larger: the finger's place, not yet the lock.
  static const double side = 72;
  static const double holdSide = 88;

  final _FocusKind kind;
  final Offset at;
  final double t;
  final Color window;
  final Color signal;

  /// The exposure beside the square, -1 … 1; `null` without one.
  final double? sun;

  @override
  void paint(Canvas canvas, Size size) {
    switch (kind) {
      case _FocusKind.tap:
        // Settles from a little larger, stays, then fades.
        final double grow = t < 0.2 ? 1 + 0.15 * (1 - t / 0.2) : 1;
        final double alpha = t < 0.6 ? 1 : 1 - (t - 0.6) / 0.4;
        final RRect square = _square(side * grow, 18);
        canvas
          ..drawRRect(
            square,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..color = const Color(0x2E000000).withValues(alpha: 0.18 * alpha),
          )
          ..drawRRect(
            square,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = window.withValues(alpha: alpha),
          );
      case _FocusKind.hold:
        // Nothing for a quick tap; then the line runs round.
        final double alpha = ((t - 0.2) / 0.15).clamp(0, 1);
        if (alpha == 0) {
          return;
        }
        final RRect square = _square(holdSide, 20);
        canvas.drawRRect(
          square,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = window.withValues(alpha: 0.35 * alpha),
        );
        final ui.PathMetric outline = (Path()..addRRect(square))
            .computeMetrics()
            .first;
        canvas.drawPath(
          outline.extractPath(0, outline.length * t),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round
            ..color = signal.withValues(alpha: alpha),
        );
      case _FocusKind.locked:
        final double grow = 1 + 0.2 * (1 - t);
        final RRect square = _square(side * grow, 18);
        canvas
          ..drawRRect(
            square,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
              ..color = signal.withValues(alpha: 0.45 * t),
          )
          ..drawRRect(
            square,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = signal,
          );
    }
    if (sun case final double level) {
      final double alpha = switch (kind) {
        _FocusKind.tap => t < 0.6 ? 1 : 1 - (t - 0.6) / 0.4,
        _ => t,
      };
      _paintSun(canvas, level, alpha);
    }
  }

  /// The exposure beside the square: a sun on a line, higher when brighter.
  void _paintSun(Canvas canvas, double level, double alpha) {
    if (alpha <= 0) {
      return;
    }
    final double x = at.dx + side / 2 + 14;
    final double top = at.dy - 42;
    final double bottom = at.dy + 42;
    final double y = at.dy - level * 30;
    final Paint line = Paint()
      ..strokeWidth = 1.5
      ..color = signal.withValues(alpha: alpha);
    if (y - 12 > top) {
      canvas.drawLine(Offset(x, top), Offset(x, y - 12), line);
    }
    if (y + 12 < bottom) {
      canvas.drawLine(
        Offset(x, y + 12),
        Offset(x, bottom),
        line..color = signal.withValues(alpha: alpha * 0.5),
      );
    }
    final Paint rays = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..color = signal.withValues(alpha: alpha);
    final Offset centre = Offset(x, y);
    canvas.drawCircle(centre, 4, rays);
    for (int i = 0; i < 8; i++) {
      final double a = i * math.pi / 4;
      final Offset d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(centre + d * 7, centre + d * 9.5, rays);
    }
  }

  RRect _square(double side, double radius) => RRect.fromRectAndRadius(
    Rect.fromCenter(center: at, width: side, height: side),
    Radius.circular(radius),
  );

  @override
  bool shouldRepaint(_FocusMarkPainter old) =>
      old.kind != kind ||
      old.at != at ||
      old.t != t ||
      old.window != window ||
      old.signal != signal ||
      old.sun != sun;
}
