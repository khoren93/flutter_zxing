import 'package:flutter/widgets.dart';

import 'scanner_theme.dart';

/// A tap target of the scanner widgets that shrinks while pressed and shows a focus ring for the
/// keyboard ([FocusRing]); reacts to Enter and Space.
class Pressable extends StatefulWidget {
  /// Creates the target.
  const Pressable({
    super.key,
    required this.onPressed,
    required this.shape,
    required this.child,
  });

  /// Called on tap, Enter or Space; `null` disables the target.
  final VoidCallback? onPressed;

  /// The outline of the focus ring.
  final ShapeBorder shape;

  /// The content.
  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;
  bool _focused = false;

  void _press(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onPressed = widget.onPressed;
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return FocusableActionDetector(
      enabled: onPressed != null,
      mouseCursor: onPressed != null
          ? SystemMouseCursors.click
          : MouseCursor.defer,
      onShowFocusHighlight: (bool value) => setState(() => _focused = value),
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (ActivateIntent _) {
            onPressed?.call();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: onPressed == null
            ? null
            : (TapDownDetails _) => _press(true),
        onTapUp: onPressed == null ? null : (TapUpDetails _) => _press(false),
        onTapCancel: onPressed == null ? null : () => _press(false),
        onTap: onPressed,
        child: AnimatedScale(
          // Reduce motion: no shrinking, the press shows by what it does.
          scale: _pressed && !still ? 0.94 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: FocusRing(
            focused: _focused,
            shape: widget.shape,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// The keyboard focus ring of the scanner's controls around [child]: in
/// [ScannerTheme.focusColor], [ScannerTheme.focusWidth] wide, 2 pixels
/// outside [shape].
class FocusRing extends StatelessWidget {
  /// Creates the ring.
  const FocusRing({
    super.key,
    required this.focused,
    required this.shape,
    required this.child,
  });

  /// Whether the ring shows.
  final bool focused;

  /// The outline the ring follows.
  final ShapeBorder shape;

  /// The control.
  final Widget child;

  /// The space between the control and the ring.
  static const double gap = 2;

  @override
  Widget build(BuildContext context) {
    if (!focused) {
      return child;
    }
    final ScannerTheme theme = ScannerTheme.of(context);
    return CustomPaint(
      foregroundPainter: _RingPainter(
        shape,
        theme.focusColor,
        theme.focusWidth,
        Directionality.maybeOf(context),
      ),
      child: child,
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.shape, this.color, this.width, this.direction);

  final ShapeBorder shape;
  final Color color;
  final double width;
  final TextDirection? direction;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      shape.getOuterPath(
        (Offset.zero & size).inflate(FocusRing.gap + width / 2),
        textDirection: direction,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.shape != shape ||
      old.color != color ||
      old.width != width ||
      old.direction != direction;
}
