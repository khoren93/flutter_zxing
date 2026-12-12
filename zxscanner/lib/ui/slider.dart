import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// A slider, 44 high: a track, the accent up to the thumb, and an optional
/// tick at a value of note, such as the standard one.
///
/// Keyboard: the arrows move a [step], Page Up and Page Down a tenth of the
/// range, Home and End to the ends. Screen readers hear a slider with
/// [semanticLabel] and [valueLabel] of the value, and can raise or lower
/// it by a step.
class ZxSlider extends StatefulWidget {
  const ZxSlider({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.semanticLabel,
    this.step,
    this.mark,
    this.valueLabel,
    this.track,
    this.thumbColor,
    this.focusNode,
    super.key,
  });

  final double value;
  final double min;
  final double max;

  /// `null` disables the slider.
  final ValueChanged<double>? onChanged;

  /// What the slider sets, for screen readers.
  final String semanticLabel;

  /// The value snaps to multiples of it from [min]; `null` moves freely,
  /// the keys then by a hundredth of the range.
  final double? step;

  /// A value marked with a tick on the track.
  final double? mark;

  /// The value in words, for screen readers; the number by default.
  final String Function(double value)? valueLabel;

  /// Colours painted along the track instead of the accent: a hue or
  /// brightness ramp.
  final List<Color>? track;

  /// The thumb's fill; white by default.
  final Color? thumbColor;

  final FocusNode? focusNode;

  @override
  State<ZxSlider> createState() => _ZxSliderState();
}

class _ZxSliderState extends State<ZxSlider> {
  static const double _thumb = 24;
  bool _focused = false;
  bool _hovered = false;
  FocusNode? _own;

  FocusNode get _node => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  double get _range => widget.max - widget.min;

  double get _keyStep => widget.step ?? _range / 100;

  double _snap(double v) {
    double out = v.clamp(widget.min, widget.max);
    final double? step = widget.step;
    if (step != null && step > 0) {
      out = widget.min + ((out - widget.min) / step).round() * step;
      out = out.clamp(widget.min, widget.max);
    }
    // 0.22, not 0.22000000000000003: values are kept and compared.
    return double.parse(out.toStringAsFixed(6));
  }

  void _set(double v) {
    final double next = _snap(v);
    if (next != widget.value) {
      widget.onChanged?.call(next);
    }
  }

  void _at(double dx, double width) {
    // A tap or a drag takes the focus, so the keys go on from there.
    _node.requestFocus();
    final double usable = width - _thumb;
    if (usable <= 0 || _range <= 0) {
      return;
    }
    final double t = ((dx - _thumb / 2) / usable).clamp(0, 1);
    _set(widget.min + t * _range);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (widget.onChanged == null) {
      return KeyEventResult.ignored;
    }
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final LogicalKeyboardKey key = event.logicalKey;
    final double v = widget.value;
    final double page = _range / 10;
    final double? next = switch (key) {
      LogicalKeyboardKey.arrowUp => v + _keyStep,
      LogicalKeyboardKey.arrowDown => v - _keyStep,
      LogicalKeyboardKey.arrowRight => rtl ? v - _keyStep : v + _keyStep,
      LogicalKeyboardKey.arrowLeft => rtl ? v + _keyStep : v - _keyStep,
      LogicalKeyboardKey.pageUp => v + page,
      LogicalKeyboardKey.pageDown => v - page,
      LogicalKeyboardKey.home => widget.min,
      LogicalKeyboardKey.end => widget.max,
      _ => null,
    };
    if (next == null) {
      return KeyEventResult.ignored;
    }
    _set(next);
    return KeyEventResult.handled;
  }

  String _label(double v) =>
      widget.valueLabel?.call(v) ??
      (widget.step != null && widget.step! >= 1
          ? v.round().toString()
          : v.toStringAsFixed(2));

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final bool enabled = widget.onChanged != null;
    final double v = widget.value.clamp(widget.min, widget.max);
    final double up = _snap(v + _keyStep);
    final double down = _snap(v - _keyStep);
    return Semantics(
      slider: true,
      enabled: enabled,
      focusable: enabled,
      label: widget.semanticLabel,
      value: _label(v),
      increasedValue: _label(up),
      decreasedValue: _label(down),
      onIncrease: enabled && up != v ? () => _set(up) : null,
      onDecrease: enabled && down != v ? () => _set(down) : null,
      child: ExcludeSemantics(
        child: Focus(
          focusNode: _node,
          canRequestFocus: enabled,
          onKeyEvent: _key,
          onFocusChange: (bool on) => setState(() => _focused = on),
          child: MouseRegion(
            cursor: enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                final double width = box.maxWidth;
                final bool rtl =
                    Directionality.of(context) == TextDirection.rtl;
                double local(double dx) => rtl ? width - dx : dx;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapDown: enabled
                      ? (TapDownDetails d) {
                          _at(local(d.localPosition.dx), width);
                        }
                      : null,
                  onHorizontalDragStart: enabled
                      ? (DragStartDetails d) =>
                            _at(local(d.localPosition.dx), width)
                      : null,
                  onHorizontalDragUpdate: enabled
                      ? (DragUpdateDetails d) =>
                            _at(local(d.localPosition.dx), width)
                      : null,
                  child: SizedBox(
                    height: 44,
                    width: width,
                    child: CustomPaint(
                      painter: _SliderPainter(
                        t: _range <= 0 ? 0 : (v - widget.min) / _range,
                        mark: widget.mark == null || _range <= 0
                            ? null
                            : ((widget.mark! - widget.min) / _range).clamp(
                                0,
                                1,
                              ),
                        rtl: rtl,
                        track: widget.track,
                        line: c.line,
                        fill: zx.highContrast ? c.ink : zx.accent.fill,
                        markColor: c.inkMuted,
                        thumb: widget.thumbColor ?? const Color(0xFFFFFFFF),
                        thumbEdge: zx.highContrast
                            ? c.ink
                            : const Color(0x33000000),
                        focus: _focused ? c.focus : null,
                        focusWidth: zx.focusWidth,
                        hovered: _hovered && enabled,
                        enabled: enabled,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SliderPainter extends CustomPainter {
  const _SliderPainter({
    required this.t,
    required this.mark,
    required this.rtl,
    required this.track,
    required this.line,
    required this.fill,
    required this.markColor,
    required this.thumb,
    required this.thumbEdge,
    required this.focus,
    required this.focusWidth,
    required this.hovered,
    required this.enabled,
  });

  final double t;
  final double? mark;
  final bool rtl;
  final List<Color>? track;
  final Color line;
  final Color fill;
  final Color markColor;
  final Color thumb;
  final Color thumbEdge;
  final Color? focus;
  final double focusWidth;
  final bool hovered;
  final bool enabled;

  static const double _thumb = 24;

  @override
  void paint(Canvas canvas, Size size) {
    final double mid = size.height / 2;
    const double left = _thumb / 2;
    final double right = size.width - _thumb / 2;
    double x(double f) =>
        rtl ? right - f * (right - left) : left + f * (right - left);
    final List<Color>? ramp = track;
    final double h = ramp == null ? 6 : 12;
    final RRect bar = RRect.fromLTRBR(
      left - h / 2,
      mid - h / 2,
      right + h / 2,
      mid + h / 2,
      Radius.circular(h / 2),
    );
    final Paint paint = Paint();
    if (ramp != null) {
      paint.shader = LinearGradient(colors: rtl ? ramp.reversed.toList() : ramp)
          .createShader(bar.outerRect);
      canvas.drawRRect(bar, paint);
      canvas.drawRRect(
        bar,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = line,
      );
    } else {
      canvas.drawRRect(bar, paint..color = line);
      final double at = x(t);
      final RRect done = RRect.fromLTRBR(
        rtl ? at : left - h / 2,
        mid - h / 2,
        rtl ? right + h / 2 : at,
        mid + h / 2,
        Radius.circular(h / 2),
      );
      canvas.drawRRect(
        done,
        Paint()..color = enabled ? fill : fill.withValues(alpha: 0.4),
      );
    }
    if (mark case final double m) {
      final double mx = x(m);
      canvas.drawRRect(
        RRect.fromLTRBR(
          mx - 1,
          mid + h / 2 + 3,
          mx + 1,
          mid + h / 2 + 9,
          const Radius.circular(1),
        ),
        Paint()..color = markColor,
      );
      canvas.drawRRect(
        RRect.fromLTRBR(
          mx - 1,
          mid - h / 2 - 9,
          mx + 1,
          mid - h / 2 - 3,
          const Radius.circular(1),
        ),
        Paint()..color = markColor,
      );
    }
    final Offset centre = Offset(x(t), mid);
    final double r = _thumb / 2 + (hovered ? 1 : 0);
    canvas.drawCircle(
      centre + const Offset(0, 1),
      r,
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawCircle(centre, r, Paint()..color = thumb);
    canvas.drawCircle(
      centre,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = thumbEdge,
    );
    if (focus case final Color ring) {
      canvas.drawCircle(
        centre,
        r + focusRingGap + focusWidth / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = focusWidth
          ..color = ring,
      );
    }
  }

  @override
  bool shouldRepaint(_SliderPainter old) =>
      old.t != t ||
      old.mark != mark ||
      old.rtl != rtl ||
      old.track != track ||
      old.line != line ||
      old.fill != fill ||
      old.thumb != thumb ||
      old.focus != focus ||
      old.hovered != hovered ||
      old.enabled != enabled;
}
