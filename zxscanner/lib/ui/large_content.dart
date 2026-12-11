import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// The system text at 150 % or more: rows put their controls under the
/// text and grids use fewer columns (board ZxsA11yText).
bool isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) >= 15;

/// How far the text of a camera control or a tab grows: further would hide
/// the camera picture (board ZxsA11yText2).
const double cappedTextScale = 1.35;

/// [child] with the system text size capped at [cappedTextScale], and
/// while the cap holds, a long press shows [label] (and [icon]) large in
/// the middle of the screen, as iOS's Large Content Viewer does.
///
/// Screen readers get the label from the control itself.
class CappedText extends StatefulWidget {
  const CappedText({
    required this.label,
    required this.child,
    this.icon,
    super.key,
  });

  final String label;
  final ScannerIconData? icon;
  final Widget child;

  @override
  State<CappedText> createState() => _CappedTextState();
}

class _CappedTextState extends State<CappedText> {
  OverlayEntry? _large;

  void _show() {
    _hide();
    final OverlayEntry entry = OverlayEntry(
      builder: (BuildContext context) =>
          _LargeContent(label: widget.label, icon: widget.icon),
    );
    Overlay.of(context).insert(entry);
    _large = entry;
  }

  void _hide() {
    _large?.remove();
    _large?.dispose();
    _large = null;
  }

  @override
  void dispose() {
    _hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool capped =
        MediaQuery.textScalerOf(context).scale(10) > 10 * cappedTextScale;
    final Widget child = MediaQuery.withClampedTextScaling(
      maxScaleFactor: cappedTextScale,
      child: widget.child,
    );
    if (!capped) {
      return child;
    }
    // Not a node of its own: the control's semantics say the label.
    return GestureDetector(
      excludeFromSemantics: true,
      onLongPressStart: (_) => _show(),
      onLongPressEnd: (_) => _hide(),
      onLongPressCancel: _hide,
      child: child,
    );
  }
}

class _LargeContent extends StatelessWidget {
  const _LargeContent({required this.label, this.icon});

  final String label;
  final ScannerIconData? icon;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return IgnorePointer(
      child: Center(
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: c.raised,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(radiusXl),
                  side: BorderSide(color: c.line, width: zx.edgeWidth),
                ),
                shadows: <BoxShadow>[
                  BoxShadow(color: c.shadow, blurRadius: 30),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(space5),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (icon case final ScannerIconData icon) ...<Widget>[
                      ScannerIcon(icon, size: 64, color: c.ink),
                      const SizedBox(height: space3),
                    ],
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: zx.text.title.copyWith(color: c.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
