import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// The state of a control while it is drawn.
@immutable
final class TapState {
  const TapState({
    this.pressed = false,
    this.hovered = false,
    this.focused = false,
    this.enabled = true,
  });

  /// A finger or the mouse is down on it.
  final bool pressed;

  /// The mouse is over it.
  final bool hovered;

  /// It has keyboard focus and the focus is shown (keyboard use).
  final bool focused;

  /// It reacts to taps.
  final bool enabled;
}

/// The base of every control of the app: tap, keyboard activation
/// (Return, Space), hover, the focus ring and the semantics of a button.
///
/// [builder] draws the control for its [TapState]; the focus ring is drawn
/// around it, [focusRadius] away from its edge.
class Tappable extends StatefulWidget {
  const Tappable({
    required this.builder,
    required this.onTap,
    this.semanticLabel,
    this.tooltip,
    this.focusRadius = const BorderRadius.all(Radius.circular(999)),
    this.selected,
    this.toggled,
    this.role,
    this.focusNode,
    this.autofocus = false,
    this.excludeChildSemantics = false,
    this.semanticValue,
    this.expanded,
    this.controlsNodes,
    this.onLongPress,
    this.customActions,
    super.key,
  });

  /// Draws the control.
  final Widget Function(BuildContext context, TapState state) builder;

  /// Called on a tap or keyboard activation; `null` disables the control.
  final VoidCallback? onTap;

  /// Read by screen readers instead of the control's text.
  final String? semanticLabel;

  /// Shown on hover and long press; also the semantic label when
  /// [semanticLabel] is `null`.
  final String? tooltip;

  /// The corners of the focus ring.
  final BorderRadius focusRadius;

  /// For a control that is one of a set: whether it is the current one.
  final bool? selected;

  /// For an on/off control: whether it is on.
  final bool? toggled;

  /// A role other than a button.
  final SemanticsRole? role;

  /// The focus node; one is made when `null`.
  final FocusNode? focusNode;

  /// Whether it takes focus when shown.
  final bool autofocus;

  /// Whether the label replaces what the child says.
  final bool excludeChildSemantics;

  /// The current value, such as a dropdown's choice.
  final String? semanticValue;

  /// For a control that opens something: whether it is open.
  final bool? expanded;

  /// The identifiers of what the control opens.
  final Set<String>? controlsNodes;

  /// A menu or another second action on a long press, also offered to
  /// screen readers on the control itself.
  final VoidCallback? onLongPress;

  /// More actions screen readers list for the control, such as Delete.
  final Map<CustomSemanticsAction, VoidCallback>? customActions;

  @override
  State<Tappable> createState() => _TappableState();
}

class _TappableState extends State<Tappable> {
  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;

  late final Map<Type, Action<Intent>> _actions = <Type, Action<Intent>>{
    ActivateIntent: CallbackAction<ActivateIntent>(
      onInvoke: (ActivateIntent intent) => widget.onTap?.call(),
    ),
    ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
      onInvoke: (ButtonActivateIntent intent) => widget.onTap?.call(),
    ),
  };

  void _press(bool pressed) {
    if (_pressed != pressed) {
      setState(() => _pressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onTap != null;
    final ZxTheme zx = ZxTheme.of(context);
    final TapState state = TapState(
      pressed: _pressed && enabled,
      hovered: _hovered && enabled,
      focused: _focused && enabled,
      enabled: enabled,
    );
    Widget child = CustomPaint(
      foregroundPainter: state.focused
          ? FocusRingPainter(
              color: zx.colors.focus,
              width: zx.focusWidth,
              radius: widget.focusRadius,
            )
          : null,
      child: widget.builder(context, state),
    );
    child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      // The tap is in the semantics below: a second one made a separate,
      // unlabelled node for screen readers.
      excludeFromSemantics: true,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      onTapDown: enabled ? (_) => _press(true) : null,
      onTapUp: enabled ? (_) => _press(false) : null,
      onTapCancel: () => _press(false),
      child: child,
    );
    child = FocusableActionDetector(
      enabled: enabled,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      actions: _actions,
      mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onShowFocusHighlight: (bool value) => setState(() => _focused = value),
      onShowHoverHighlight: (bool value) => setState(() => _hovered = value),
      child: child,
    );
    child = _TargetSemantics(
      excludeSemantics: widget.excludeChildSemantics,
      properties: SemanticsProperties(
        button: widget.role == null,
        role: widget.role,
        enabled: enabled,
        selected: widget.selected,
        toggled: widget.toggled,
        label: widget.semanticLabel ?? widget.tooltip,
        value: widget.semanticValue,
        expanded: widget.expanded,
        controlsNodes: widget.controlsNodes,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        customSemanticsActions: widget.customActions,
      ),
      child: child,
    );
    if (widget.tooltip != null) {
      child = Tooltip(
        message: widget.tooltip,
        excludeFromSemantics: true,
        child: child,
      );
    }
    return child;
  }
}

/// Tab and Shift+Tab in reading order; the control they move to is
/// scrolled into view either way. Flutter's own looks only the way the key
/// goes: Tab from the last control to the first left it off screen.
final FocusTraversalPolicy keyboardTraversal = ReadingOrderTraversalPolicy(
  requestFocusCallback:
      (
        FocusNode node, {
        ScrollPositionAlignmentPolicy? alignmentPolicy,
        double? alignment,
        Duration? duration,
        Curve? curve,
      }) {
        if (alignmentPolicy == null ||
            alignmentPolicy == ScrollPositionAlignmentPolicy.explicit ||
            node.context == null) {
          FocusTraversalPolicy.defaultTraversalRequestFocusCallback(
            node,
            alignmentPolicy: alignmentPolicy,
            alignment: alignment,
            duration: duration,
            curve: curve,
          );
          return;
        }
        node.requestFocus();
        for (final ScrollPositionAlignmentPolicy policy
            in <ScrollPositionAlignmentPolicy>[
              ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
              ScrollPositionAlignmentPolicy.keepVisibleAtStart,
            ]) {
          unawaited(
            Scrollable.ensureVisible(node.context!, alignmentPolicy: policy),
          );
        }
      },
);

/// For a page's Return shortcut: Return on a focused control presses that
/// control, as everywhere else; only elsewhere is it the page's [action].
VoidCallback pressFocusedOr(VoidCallback action) => () {
  final BuildContext? on = FocusManager.instance.primaryFocus?.context;
  if (on != null && on.findAncestorWidgetOfExactType<Tappable>() != null) {
    Actions.maybeInvoke(on, const ActivateIntent());
    return;
  }
  action();
};

/// The smallest target a control gives touch and screen readers: Android's
/// 48 × 48 (iOS asks for 44).
const double minTapTarget = 48;

/// The semantics of a control whose target is at least [minTapTarget]
/// square, while it keeps the size it is drawn at: a 44 icon button or a
/// 34 chip is found by touch and by explore-by-touch around its edge too,
/// as Material's padded targets are, without moving the layout.
class _TargetSemantics extends Semantics {
  const _TargetSemantics({
    required super.properties,
    super.excludeSemantics,
    super.child,
  }) : super.fromProperties(container: true);

  @override
  RenderSemanticsAnnotations createRenderObject(BuildContext context) =>
      _RenderTarget(
        properties: properties,
        container: container,
        explicitChildNodes: explicitChildNodes,
        excludeSemantics: excludeSemantics,
        blockUserActions: blockUserActions,
        localeForSubtree: localeForSubtree,
        textDirection:
            properties.textDirection ?? Directionality.maybeOf(context),
      );
}

class _RenderTarget extends RenderSemanticsAnnotations {
  _RenderTarget({
    required super.properties,
    super.container,
    super.explicitChildNodes,
    super.excludeSemantics,
    super.blockUserActions,
    super.localeForSubtree,
    super.textDirection,
  });

  Rect get _target {
    final double dx = math.max(0, minTapTarget - size.width) / 2;
    final double dy = math.max(0, minTapTarget - size.height) / 2;
    return Rect.fromLTRB(-dx, -dy, size.width + dx, size.height + dy);
  }

  @override
  Rect get semanticBounds => _target;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) {
      return true;
    }
    final RenderBox? child = this.child;
    if (child == null || !_target.contains(position)) {
      return false;
    }
    // A touch beside the drawn control lands on its centre.
    final Offset center = child.size.center(Offset.zero);
    return result.addWithRawTransform(
      transform: MatrixUtils.forceToPoint(center),
      position: center,
      hitTest: (BoxHitTestResult result, Offset position) =>
          child.hitTest(result, position: center),
    );
  }
}

/// The keyboard focus ring: [width] wide, [focusRingGap] outside the
/// control's edge.
class FocusRingPainter extends CustomPainter {
  const FocusRingPainter({
    required this.color,
    required this.width,
    required this.radius,
  });

  final Color color;
  final double width;
  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final double out = focusRingGap + width / 2;
    final RRect ring = radius.toRRect(Offset.zero & size).inflate(out);
    canvas.drawRRect(
      ring,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
  }

  @override
  bool shouldRepaint(FocusRingPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.width != width ||
      oldDelegate.radius != radius;
}

/// Dims a control while pressed and when disabled.
class PressFade extends StatelessWidget {
  const PressFade({required this.state, required this.child, super.key});

  final TapState state;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: !state.enabled ? 0.4 : (state.pressed ? 0.72 : 1),
    duration: motion(context, motionFast),
    curve: easeStandard,
    child: child,
  );
}
