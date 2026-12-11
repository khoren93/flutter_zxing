import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'scanner_icons.dart';
import 'scanner_theme.dart';

/// How far the text of a control over the camera grows with the system's
/// text size: further would hide the camera picture. Hints and sheets grow
/// on.
const double controlTextScale = 1.35;

/// Whether [context]'s text size is above [controlTextScale]: the controls
/// over the camera are then capped and show [LargeContent] when held.
bool isControlTextCapped(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(100) > 100 * controlTextScale + 0.5;

/// A control over the camera, [child], whose text stops growing at
/// [controlTextScale]. While the cap holds, a long press shows [label] (and
/// [icon]) large: in the middle of the screen on iOS and macOS, as their
/// Large Content Viewer does, and as a tooltip over the control elsewhere.
///
/// Screen readers get the label from the control itself.
class LargeContent extends StatefulWidget {
  /// Wraps [child].
  const LargeContent({
    super.key,
    required this.label,
    this.icon,
    required this.child,
  });

  /// What the control is or does.
  final String label;

  /// The control's icon, shown above [label] in the large view.
  final ScannerIconData? icon;

  /// The control.
  final Widget child;

  /// How long a tooltip stays after the finger lifts.
  static const Duration tooltipLinger = Duration(milliseconds: 1500);

  @override
  State<LargeContent> createState() => _LargeContentState();
}

class _LargeContentState extends State<LargeContent> {
  OverlayEntry? _entry;
  Timer? _linger;

  bool get _bubble => switch (defaultTargetPlatform) {
    TargetPlatform.iOS || TargetPlatform.macOS => true,
    _ => false,
  };

  void _show() {
    _hide();
    final OverlayState? overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return;
    }
    final ScannerTheme theme = ScannerTheme.of(context);
    final TextDirection direction =
        Directionality.maybeOf(context) ?? TextDirection.ltr;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    Rect? anchor;
    final RenderObject? box = context.findRenderObject();
    final RenderObject? overlayBox = overlay.context.findRenderObject();
    if (box is RenderBox && overlayBox is RenderBox && box.hasSize) {
      anchor = box.localToGlobal(Offset.zero, ancestor: overlayBox) & box.size;
    }
    final OverlayEntry entry = OverlayEntry(
      builder: (BuildContext context) => Directionality(
        textDirection: direction,
        child: MediaQuery(
          data: (MediaQuery.maybeOf(context) ?? const MediaQueryData())
              .copyWith(textScaler: scaler),
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: _bubble || anchor == null
                  ? _Bubble(
                      theme: theme,
                      label: widget.label,
                      icon: widget.icon,
                    )
                  : _Tooltip(theme: theme, label: widget.label, anchor: anchor),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    _entry = entry;
  }

  void _hide() {
    _linger?.cancel();
    _linger = null;
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }

  void _release() {
    if (_bubble) {
      _hide();
      return;
    }
    // A tooltip stays a moment, to be read.
    _linger?.cancel();
    _linger = Timer(LargeContent.tooltipLinger, _hide);
  }

  @override
  void dispose() {
    _hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget child = MediaQuery.withClampedTextScaling(
      maxScaleFactor: controlTextScale,
      child: widget.child,
    );
    if (!isControlTextCapped(context)) {
      if (_entry != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _hide());
      }
      return child;
    }
    // Not a node of its own: the control's semantics say the label.
    return GestureDetector(
      excludeFromSemantics: true,
      onLongPressStart: (_) => _show(),
      onLongPressEnd: (_) => _release(),
      onLongPressCancel: _release,
      child: child,
    );
  }
}

/// The large view in the middle of the screen, as iOS's Large Content
/// Viewer shows it.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.theme, required this.label, this.icon});

  final ScannerTheme theme;
  final String label;
  final ScannerIconData? icon;

  static const Color _fill = Color(0xF01E222A);
  static const Color _ink = Color(0xFFEEF1F5);

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 180, maxWidth: 300),
      child: DecoratedBox(
        key: const ValueKey<String>('large content'),
        decoration: ShapeDecoration(
          color: _fill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: const BorderSide(color: Color(0x1FFFFFFF)),
          ),
          shadows: const <BoxShadow>[
            BoxShadow(
              color: Color(0x80000000),
              blurRadius: 50,
              offset: Offset(0, 18),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon case final ScannerIconData icon) ...<Widget>[
                ScannerIcon(icon, size: 64, color: _ink),
                const SizedBox(height: 10),
              ],
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.titleStyle.copyWith(
                  color: _ink,
                  fontSize: 28,
                  height: 34 / 28,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The label in a dark pill above the control, or below it when there is
/// no room above: Android's tooltip.
class _Tooltip extends StatelessWidget {
  const _Tooltip({
    required this.theme,
    required this.label,
    required this.anchor,
  });

  final ScannerTheme theme;
  final String label;
  final Rect anchor;

  @override
  Widget build(BuildContext context) => CustomSingleChildLayout(
    delegate: _TooltipLayout(anchor),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: DecoratedBox(
        key: const ValueKey<String>('large content'),
        decoration: const ShapeDecoration(
          color: Color(0xF02A2F37),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: theme.hintStyle.copyWith(
              color: const Color(0xFFFFFFFF),
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    ),
  );
}

class _TooltipLayout extends SingleChildLayoutDelegate {
  const _TooltipLayout(this.anchor);

  final Rect anchor;

  static const double _gap = 12;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(const EdgeInsets.all(8));

  @override
  Offset getPositionForChild(Size size, Size child) {
    final double above = anchor.top - _gap - child.height;
    final double y = above >= 8 ? above : anchor.bottom + _gap;
    final double x = (anchor.center.dx - child.width / 2).clamp(
      8,
      math.max(8, size.width - child.width - 8),
    );
    return Offset(x, y.clamp(8, math.max(8, size.height - child.height - 8)));
  }

  @override
  bool shouldRelayout(_TooltipLayout old) => old.anchor != anchor;
}
