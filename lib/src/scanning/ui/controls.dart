import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../l10n/scanner_localizations.dart';
import '../scanner_controller.dart';
import 'glass.dart';
import 'large_content.dart';
import 'pressable.dart';
import 'scanner_icons.dart';
import 'scanner_theme.dart';

/// A glass button that turns the torch on and off; hidden when the camera
/// has no torch. Its icons are the theme's `icons.torchOn` and
/// `icons.torchOff`.
class TorchButton extends StatelessWidget {
  /// Creates the button.
  const TorchButton(this.controller, {super.key});

  /// The controller whose torch to toggle.
  final ScannerController controller;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ScannerState>(
    valueListenable: controller,
    builder: (BuildContext context, ScannerState state, Widget? _) {
      if (state.torch == TorchState.unavailable) {
        return const SizedBox.shrink();
      }
      final ScannerLocalizations texts = ScannerLocalizations.of(context);
      final ScannerIconSet icons = ScannerTheme.of(context).icons;
      final bool on = state.torch == TorchState.on;
      return ScannerButton(
        icon: on ? icons.torchOn : icons.torchOff,
        label: on ? texts.torchOff : texts.torchOn,
        selected: on,
        isToggle: true,
        onPressed: () => unawaited(controller.toggleTorch()),
      );
    },
  );
}

/// An amber pill while focus and exposure are held on a place
/// ([ScannerState.focusLocked]: a long press on the preview, or
/// [ScannerController.setFocusPoint] with `lock`): "Focus locked ×". A tap
/// unlocks ([ScannerController.resetFocus]). Hidden while focus is not
/// locked. The templates show it in place of their title.
class FocusLockButton extends StatelessWidget {
  /// Creates the button.
  const FocusLockButton(this.controller, {super.key});

  /// The controller whose lock to show and end.
  final ScannerController controller;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ScannerState>(
    valueListenable: controller,
    builder: (BuildContext context, ScannerState state, Widget? _) {
      if (!state.focusLocked) {
        return const SizedBox.shrink();
      }
      final ScannerLocalizations texts = ScannerLocalizations.of(context);
      final ScannerTheme theme = ScannerTheme.of(context);
      final Color ink = theme.onSignalColor;
      return LargeContent(
        label: texts.focusLocked,
        icon: theme.icons.focusLock,
        child: Semantics(
          container: true,
          button: true,
          label: texts.unlockFocus,
          child: Pressable(
            onPressed: () => unawaited(controller.resetFocus()),
            shape: theme.pillBorder,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: theme.pillBorder,
                  color: theme.signalColor,
                  shadows: <BoxShadow>[
                    BoxShadow(
                      color: theme.shadowColor,
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 10, 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        ScannerIcon(
                          theme.icons.focusLock,
                          size: 18,
                          color: ink,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            texts.focusLocked,
                            style: theme.hintStyle.copyWith(
                              color: ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ink.withValues(alpha: 0.14),
                          ),
                          child: SizedBox.square(
                            dimension: 20,
                            child: Center(
                              child: ScannerIcon(
                                ScannerIcons.close,
                                size: 12,
                                color: ink,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// A glass button that switches between the back and the front camera;
/// hidden when there is no camera to switch to
/// ([ScannerState.canSwitchCamera]).
class SwitchCameraButton extends StatelessWidget {
  /// Creates the button.
  const SwitchCameraButton(this.controller, {super.key});

  /// The controller whose camera to switch.
  final ScannerController controller;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ScannerState>(
    valueListenable: controller,
    builder: (BuildContext context, ScannerState state, Widget? _) {
      if (!state.canSwitchCamera) {
        return const SizedBox.shrink();
      }
      return ScannerButton(
        icon: ScannerTheme.of(context).icons.switchCamera,
        label: ScannerLocalizations.of(context).switchCamera,
        onPressed: () => unawaited(controller.switchCamera()),
      );
    },
  );
}

/// A glass button that closes the scanner: by default it pops the current
/// route.
class ScannerCloseButton extends StatelessWidget {
  /// Creates the button.
  const ScannerCloseButton({super.key, this.onPressed});

  /// Called on tap; default `Navigator.maybePop`.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => ScannerButton(
    icon: ScannerTheme.of(context).icons.close,
    label: ScannerLocalizations.of(context).close,
    onPressed: onPressed ?? () => unawaited(Navigator.maybePop(context)),
  );
}

/// A glass button with the photo icon, for an app that picks photos itself
/// and reads them with [ScannerController.readImage]: the codes are then
/// reported like the camera's. The package has no photo picker; the app
/// can use `image_picker` or its own sources, such as files or the
/// clipboard.
class PickImageButton extends StatelessWidget {
  /// Creates the button.
  const PickImageButton({super.key, required this.onPressed});

  /// Called on tap: the app picks and reads images.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ScannerButton(
    icon: ScannerTheme.of(context).icons.photo,
    label: ScannerLocalizations.of(context).pickImage,
    onPressed: onPressed,
  );
}

/// A glass button that opens settings, such as the app's own settings
/// page; labelled "Settings" for screen readers. Its icon is the theme's
/// `icons.settings`. The templates have no settings of their own: put it
/// in [BarcodeScanner.foregroundBuilder] or your own overlay.
class ScannerSettingsButton extends StatelessWidget {
  /// Creates the button.
  const ScannerSettingsButton({super.key, required this.onPressed});

  /// Called on tap: the app opens its settings.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ScannerButton(
    icon: ScannerTheme.of(context).icons.settings,
    label: ScannerLocalizations.of(context).settings,
    onPressed: onPressed,
  );
}

/// Glass zoom presets; hidden when there are fewer than two. On a device
/// with several lenses on this side they are its lenses
/// ([ScannerState.lensZooms]: "0.5×", "1×" and "4×" on an iPhone 17 Pro).
/// Elsewhere "1×", "2×" and "4×", as far as the camera zooms, after
/// [ScannerState.minZoom] when it is below 1 (an Android camera that zooms
/// out). A preset selected after pinching shows the actual zoom ("1.6×").
class ZoomButtons extends StatelessWidget {
  /// Creates the buttons.
  const ZoomButtons(
    this.controller, {
    super.key,
    this.levels,
    this.direction = Axis.horizontal,
  });

  /// The controller to zoom.
  final ScannerController controller;

  /// Zoom factors to offer instead, in ascending order; those above
  /// [ScannerState.maxZoom] are left out. [ScannerState.minZoom] is added in
  /// front when it is below 1.
  final List<double>? levels;

  /// A row, or a column (beside the window in landscape).
  final Axis direction;

  static String _format(double zoom) {
    final double rounded = (zoom * 10).roundToDouble() / 10;
    return rounded == rounded.roundToDouble()
        ? '${rounded.round()}×'
        : '${rounded.toStringAsFixed(1)}×';
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ScannerState>(
    valueListenable: controller,
    builder: (BuildContext context, ScannerState state, Widget? _) {
      // The lenses themselves where the device has several on this side;
      // elsewhere digital zoom levels.
      final List<double> lenses = state.lensZooms;
      final List<double> available = levels == null && lenses.length > 1
          ? <double>[
              for (final double lens in lenses)
                if (lens >= state.minZoom - 0.01 &&
                    lens <= state.maxZoom + 0.01)
                  lens,
            ]
          : <double>[
              if (state.minZoom < 0.95) state.minZoom,
              for (final double level in levels ?? const <double>[1, 2, 4])
                if (level >= 1 && level <= state.maxZoom + 0.01) level,
            ];
      if (available.length < 2) {
        return const SizedBox.shrink();
      }
      final ScannerLocalizations texts = ScannerLocalizations.of(context);
      final ScannerTheme theme = ScannerTheme.of(context);
      final Color pressedText = theme.isDark
          ? const Color(0xFF161A21)
          : const Color(0xFFFFFFFF);

      Widget button({
        required String text,
        required String label,
        required bool selected,
        required VoidCallback onPressed,
      }) => LargeContent(
        label: text,
        child: Semantics(
          container: true,
          button: true,
          selected: selected,
          label: label,
          child: Pressable(
            onPressed: onPressed,
            shape: theme.pillBorder,
            // A 48 × 48 target around the 44 × 36 pill.
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                child: ExcludeSemantics(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 36,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: ShapeDecoration(
                      shape: theme.pillBorder,
                      color: selected
                          ? theme.inkColor
                          : const Color(0x00000000),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      text,
                      style: theme.labelStyle.copyWith(
                        fontSize: 13,
                        height: 18 / 13,
                        color: selected ? pressedText : theme.inkColor,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      int current = 0;
      for (int i = 0; i < available.length; i++) {
        if (state.zoom >= available[i] - 0.05) {
          current = i;
        }
      }
      final List<Widget> buttons = <Widget>[
        for (int i = 0; i < available.length; i++)
          button(
            text: i == current && (state.zoom - available[i]).abs() > 0.05
                ? _format(state.zoom)
                : _format(available[i]),
            label: _format(available[i]),
            selected: i == current,
            onPressed: () => unawaited(controller.setZoom(available[i])),
          ),
      ];
      return Semantics(
        container: true,
        label: texts.zoom,
        // The targets reach the glass's edge; the pills keep their inset.
        child: ScannerGlass(
          padding: direction == Axis.horizontal
              ? const EdgeInsets.symmetric(horizontal: 2)
              : const EdgeInsets.symmetric(vertical: 2),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            child: Flex(
              direction: direction,
              mainAxisSize: MainAxisSize.min,
              children: buttons,
            ),
          ),
        ),
      );
    },
  );
}

/// The zoom of a scanner's bottom row: [ZoomButtons], and a dial in their
/// place while the zoom is being changed (board `ZxsScanZoom`): during a
/// pinch on the preview ([ScannerController.zoomGesture]) and while the
/// buttons are dragged sideways, which zooms smoothly between and beyond
/// them. Fills the width it is given; the buttons shrink to fit it.
class ZoomControl extends StatefulWidget {
  /// Creates the control.
  const ZoomControl(this.controller, {super.key, this.levels});

  /// The controller to zoom.
  final ScannerController controller;

  /// [ZoomButtons.levels].
  final List<double>? levels;

  @override
  State<ZoomControl> createState() => _ZoomControlState();
}

class _ZoomControlState extends State<ZoomControl> {
  bool _dragging = false;
  Timer? _hide;
  double _zoomAtDragStart = 1;
  double _dx = 0;

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  void _start(DragStartDetails _) {
    _hide?.cancel();
    _zoomAtDragStart = widget.controller.value.zoom;
    _dx = 0;
    setState(() => _dragging = true);
  }

  void _update(DragUpdateDetails details) {
    _dx += details.delta.dx;
    // The scale moves with the finger: to the left brings larger zooms.
    unawaited(
      widget.controller.setZoom(
        _zoomAtDragStart * math.pow(2, -_dx / ZoomDial.stopWidth),
      ),
    );
  }

  void _end([DragEndDetails? _]) {
    _hide?.cancel();
    _hide = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() => _dragging = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ScannerState>(
    valueListenable: widget.controller,
    builder: (BuildContext context, ScannerState state, Widget? _) {
      final bool zooms = state.maxZoom > state.minZoom + 0.01;
      return GestureDetector(
        onHorizontalDragStart: zooms ? _start : null,
        onHorizontalDragUpdate: zooms ? _update : null,
        onHorizontalDragEnd: zooms ? _end : null,
        onHorizontalDragCancel: zooms ? _end : null,
        child: ValueListenableBuilder<bool>(
          valueListenable: widget.controller.zoomGesture,
          builder: (BuildContext context, bool pinching, Widget? _) =>
              // The dial's numbers stop growing with the buttons' text.
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: controlTextScale,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: (_dragging || pinching) && zooms
                      ? ZoomDial(state)
                      : Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: ZoomButtons(
                              widget.controller,
                              levels: widget.levels,
                            ),
                          ),
                        ),
                ),
              ),
        ),
      );
    },
  );
}

/// A scale of zooms with the current one in the middle and above it, as
/// [ZoomControl] shows while zooming. Each doubling of the zoom takes
/// [stopWidth] pixels. The value above it reaches out of its 48 pixels of
/// height.
class ZoomDial extends StatelessWidget {
  /// Creates the dial for [state].
  const ZoomDial(this.state, {super.key});

  /// The zoom to show, and its range.
  final ScannerState state;

  /// The width of one doubling of the zoom on the scale.
  static const double stopWidth = 64;

  @override
  Widget build(BuildContext context) {
    final ScannerTheme theme = ScannerTheme.of(context);
    final ScannerLocalizations texts = ScannerLocalizations.of(context);
    final String value = ZoomButtons._format(state.zoom);
    return Semantics(
      container: true,
      slider: true,
      label: texts.zoom,
      value: value,
      child: ExcludeSemantics(
        child: SizedBox(
          height: 48,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: <Widget>[
              Positioned.fill(
                child: CustomPaint(
                  painter: _DialPainter(
                    zoom: state.zoom,
                    minZoom: state.minZoom,
                    maxZoom: state.maxZoom,
                    centre: theme.lockColor,
                    labels: theme.labelStyle.copyWith(
                      fontSize: 11,
                      height: 14 / 11,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ),
              // The value, above the scale where the lenses' row has room.
              Positioned(
                top: -62,
                child: Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: const ShapeDecoration(
                    shape: StadiumBorder(
                      side: BorderSide(color: Color(0x2EFFFFFF)),
                    ),
                    color: Color(0x8C0C0F14),
                  ),
                  child: Text(
                    value,
                    style: theme.labelStyle.copyWith(
                      fontSize: 15,
                      height: 1,
                      color: theme.lockColor,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.zoom,
    required this.minZoom,
    required this.maxZoom,
    required this.centre,
    required this.labels,
  });

  final double zoom;
  final double minZoom;
  final double maxZoom;
  final Color centre;
  final TextStyle labels;

  /// Zooms named on the scale, where the camera reaches them.
  static const List<double> _named = <double>[
    0.5, 1, 2, 3, 5, 10, 15, 20, 30, 50, 100, //
  ];

  static double _log2(double v) => math.log(v) / math.ln2;

  @override
  void paint(Canvas canvas, Size size) {
    final double mid = size.width / 2;
    double x(double z) => mid + (_log2(z) - _log2(zoom)) * ZoomDial.stopWidth;
    // Fades out towards both ends.
    double fade(double at) {
      final double edge = size.width * 0.18;
      return (math.min(at, size.width - at) / edge).clamp(0, 1).toDouble();
    }

    final double from = x(minZoom);
    final double to = x(math.max(minZoom, maxZoom));
    final Paint tick = Paint()..strokeWidth = 1;
    for (double at = from; at <= to + 0.5; at += 8) {
      if (at < 0 || at > size.width) {
        continue;
      }
      tick.color = const Color(0x8CFFFFFF).withValues(alpha: 0.55 * fade(at));
      canvas.drawLine(Offset(at, 4), Offset(at, 22), tick);
    }
    for (final double z in _named) {
      if (z < minZoom - 0.01 || z > maxZoom + 0.01) {
        continue;
      }
      final double at = x(z);
      if (at < 0 || at > size.width) {
        continue;
      }
      final bool near = (z - zoom).abs() < 0.05;
      final TextPainter label = TextPainter(
        text: TextSpan(
          text: z < 1 ? z.toString().replaceFirst('0.', '.') : '${z.round()}',
          style: labels.copyWith(
            color: const Color(
              0xFFFFFFFF,
            ).withValues(alpha: (near ? 0.95 : 0.6) * fade(at)),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(at - label.width / 2, 30));
      label.dispose();
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(mid - 1, 0, 2, 26),
        const Radius.circular(2),
      ),
      Paint()..color = centre,
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.zoom != zoom ||
      old.minZoom != minZoom ||
      old.maxZoom != maxZoom ||
      old.centre != centre ||
      old.labels != labels;
}
