import 'dart:ui' show SemanticsRole;

import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import 'icons.dart';
import 'tappable.dart';
import 'theme.dart';
import 'tokens.dart';

/// An on/off switch, 52 × 32: the accent when on.
class ZxSwitch extends StatelessWidget {
  const ZxSwitch({
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    super.key,
  });

  final bool value;

  /// `null` disables it.
  final ValueChanged<bool>? onChanged;

  /// What it turns on; the switch is usually inside a row that says it, so
  /// give the same words.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final Duration d = motion(context, motionFast);
    return Tappable(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      semanticLabel: semanticLabel,
      toggled: value,
      excludeChildSemantics: true,
      builder: (BuildContext context, TapState state) => PressFade(
        state: state.enabled ? const TapState() : state,
        child: AnimatedContainer(
          duration: d,
          curve: easeStandard,
          width: 52,
          height: 32,
          padding: const EdgeInsets.all(3),
          decoration: ShapeDecoration(
            color: value ? c.primaryFill : c.line,
            shape: StadiumBorder(
              side: zx.highContrast && !value
                  ? BorderSide(color: c.ink, width: zx.edgeWidth)
                  : BorderSide.none,
            ),
          ),
          child: AnimatedAlign(
            duration: d,
            curve: easeStandard,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 26,
              height: 26,
              decoration: const BoxDecoration(
                color: Color(0xFFFFFFFF),
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 3,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice of a [ZxSegmented].
@immutable
final class ZxSegment<T> {
  const ZxSegment(this.value, this.label, {this.icon, this.glyph});

  final T value;
  final String label;

  /// Before the label.
  final ScannerIconData? icon;

  /// A Material icon in place of [icon], for a [ZxPictureChoice]: the
  /// shapes of modules and eyes, as the library's example shows them.
  final IconData? glyph;
}

/// A few choices side by side in a pill: the current one is ink.
class ZxSegmented<T> extends StatelessWidget {
  const ZxSegmented({
    required this.segments,
    required this.value,
    required this.onChanged,
    this.expand = false,
    this.semanticLabel,
    super.key,
  });

  final List<ZxSegment<T>> segments;
  final T value;
  final ValueChanged<T> onChanged;

  /// Takes the whole width, the choices sharing it equally.
  final bool expand;

  /// What is chosen, for screen readers.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Semantics(
      role: SemanticsRole.radioGroup,
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: ShapeDecoration(
          color: c.raised,
          shape: StadiumBorder(
            side: BorderSide(color: c.line, width: zx.edgeWidth),
          ),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: <Widget>[
            for (final ZxSegment<T> s in segments)
              Flexible(
                fit: expand ? FlexFit.tight : FlexFit.loose,
                child: Tappable(
                  onTap: () => onChanged(s.value),
                  selected: s.value == value,
                  semanticLabel: s.label,
                  excludeChildSemantics: true,
                  builder: (BuildContext context, TapState state) {
                    final bool on = s.value == value;
                    return AnimatedContainer(
                      duration: motion(context, motionFast),
                      curve: easeStandard,
                      height: 36,
                      padding: EdgeInsets.symmetric(
                        horizontal: s.icon == null ? space3 : space2,
                      ),
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        color: on
                            ? c.ink
                            : (state.hovered
                                  ? c.ink.withValues(alpha: 0.05)
                                  : c.raised.withValues(alpha: 0)),
                        shape: const StadiumBorder(),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (s.icon
                              case final ScannerIconData icon) ...<Widget>[
                            ScannerIcon(
                              icon,
                              size: 16,
                              color: on ? c.raised : c.ink,
                            ),
                            const SizedBox(width: 5),
                          ],
                          Flexible(
                            child: Text(
                              s.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: zx.text.row.copyWith(
                                fontSize: 14,
                                color: on ? c.raised : c.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A few choices as tiles sharing the width, each a picture over its
/// name, such as the shapes of a code's modules: the chosen one outlined
/// in ink.
class ZxPictureChoice<T> extends StatelessWidget {
  const ZxPictureChoice({
    required this.segments,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    super.key,
  });

  /// The choices; each needs its [ZxSegment.icon], the picture.
  final List<ZxSegment<T>> segments;
  final T value;
  final ValueChanged<T> onChanged;

  /// What is chosen, for screen readers.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Semantics(
      role: SemanticsRole.radioGroup,
      label: semanticLabel,
      child: Row(
        children: <Widget>[
          for (final (int i, ZxSegment<T> s) in segments.indexed) ...<Widget>[
            if (i > 0) const SizedBox(width: space2),
            Expanded(
              child: Tappable(
                onTap: () => onChanged(s.value),
                selected: s.value == value,
                semanticLabel: s.label,
                excludeChildSemantics: true,
                focusRadius: BorderRadius.circular(radiusMd),
                builder: (BuildContext context, TapState state) {
                  final bool on = s.value == value;
                  return AnimatedContainer(
                    duration: motion(context, motionFast),
                    curve: easeStandard,
                    height: 76,
                    padding: const EdgeInsets.symmetric(horizontal: space2),
                    decoration: BoxDecoration(
                      color: state.hovered
                          ? Color.alphaBlend(
                              c.ink.withValues(alpha: 0.04),
                              c.raised,
                            )
                          : c.raised,
                      borderRadius: BorderRadius.circular(radiusMd),
                      border: Border.all(
                        color: on ? c.ink : c.line,
                        width: on ? 2 : zx.edgeWidth,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        if (s.glyph case final IconData glyph)
                          Icon(glyph, size: 28, color: on ? c.ink : c.inkMuted)
                        else if (s.icon case final ScannerIconData icon)
                          ScannerIcon(
                            icon,
                            size: 28,
                            color: on ? c.ink : c.inkMuted,
                          ),
                        const SizedBox(height: 6),
                        Text(
                          s.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: zx.text.row.copyWith(
                            fontSize: 13,
                            color: c.ink,
                            fontWeight: on ? FontWeight.w600 : null,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A filter chip, 34 high: ink when selected, with an optional count.
class ZxChip extends StatelessWidget {
  const ZxChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.checkWhenSelected = false,
    this.onLongPress,
    this.icon,
    super.key,
  });

  final String label;

  /// Before the label, such as a service's logo.
  final ScannerIconData? icon;
  final bool selected;
  final VoidCallback? onTap;
  final int? count;

  /// A tick before the label while selected: chips that turn things on.
  final bool checkWhenSelected;

  /// A menu on a long press, also offered to screen readers.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Tappable(
      onTap: onTap,
      onLongPress: onLongPress,
      toggled: selected,
      semanticLabel: count == null ? label : '$label, $count',
      excludeChildSemantics: true,
      builder: (BuildContext context, TapState state) {
        final Color ink = selected ? c.raised : c.ink;
        return PressFade(
          state: state,
          child: AnimatedContainer(
            duration: motion(context, motionFast),
            curve: easeStandard,
            // Grows with large text instead of cutting it.
            constraints: const BoxConstraints(minHeight: 34),
            padding: const EdgeInsets.symmetric(horizontal: space3),
            decoration: ShapeDecoration(
              color: selected ? c.ink : c.raised,
              shape: StadiumBorder(
                side: selected
                    ? BorderSide.none
                    : BorderSide(color: c.line, width: zx.edgeWidth),
              ),
            ),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                final Widget text = Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: zx.text.label.copyWith(letterSpacing: 0, color: ink),
                );
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (checkWhenSelected && selected) ...<Widget>[
                      ScannerIcon(ZxIcons.check, size: 16, color: ink),
                      const SizedBox(width: 6),
                    ] else if (icon != null) ...<Widget>[
                      ScannerIcon(icon!, size: 16, color: ink),
                      const SizedBox(width: 6),
                    ],
                    // In a scrolling row the chip is as wide as its label; in a
                    // narrow window a long label ends with an ellipsis.
                    if (box.maxWidth.isFinite) Flexible(child: text) else text,
                    if (count != null) ...<Widget>[
                      const SizedBox(width: 6),
                      Text(
                        '$count',
                        style: zx.text.mono.copyWith(
                          fontSize: 11,
                          letterSpacing: 0,
                          color: ink.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// A round check mark for selecting rows: the accent with a tick when on.
class ZxCheck extends StatelessWidget {
  const ZxCheck({required this.value, super.key});

  final bool value;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Semantics(
      checked: value,
      child: AnimatedContainer(
        duration: motion(context, motionFast),
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: value ? c.primaryFill : null,
          border: value ? null : Border.all(color: c.line, width: 2),
        ),
        child: value
            ? CustomPaint(painter: _TickPainter(c.onPrimaryFill))
            : null,
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  const _TickPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 24;
    canvas.drawPath(
      Path()
        ..moveTo(7 * s, 12.5 * s)
        ..lineTo(10.5 * s, 16 * s)
        ..lineTo(17 * s, 8.5 * s),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter oldDelegate) => oldDelegate.color != color;
}

/// A radio mark: a thick ring of the accent when on.
class ZxRadio extends StatelessWidget {
  const ZxRadio({required this.value, super.key});

  final bool value;

  @override
  Widget build(BuildContext context) {
    final ZxColors c = ZxTheme.of(context).colors;
    return Semantics(
      checked: value,
      inMutuallyExclusiveGroup: true,
      child: AnimatedContainer(
        duration: motion(context, motionFast),
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: value ? c.primaryFill : c.line,
            width: value ? 7 : 2,
          ),
        ),
      ),
    );
  }
}
