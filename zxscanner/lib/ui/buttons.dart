import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import 'tappable.dart';
import 'theme.dart';
import 'tokens.dart';

/// How a [ZxButton] looks.
enum ZxButtonKind {
  /// The one main action: the accent with dark text.
  primary,

  /// A strong action that is not the brand's: ink with light text.
  ink,

  /// Every other action: raised with an edge.
  secondary,

  /// A quiet action in a top bar or a row: brand text, no fill.
  text,

  /// Deleting or another action that loses data: red text with an edge.
  danger,
}

/// A pill button with a label, an optional icon and an optional keyboard
/// shortcut shown on desktops.
class ZxButton extends StatelessWidget {
  const ZxButton({
    required this.label,
    required this.onPressed,
    this.kind = ZxButtonKind.secondary,
    this.icon,
    this.shortcut,
    this.large = false,
    this.expand = false,
    super.key,
  });

  /// The text.
  final String label;

  /// Called on a tap or Return; `null` disables the button.
  final VoidCallback? onPressed;

  /// The look.
  final ZxButtonKind kind;

  /// An icon before the label.
  final ScannerIconData? icon;

  /// A shortcut shown after the label, such as `⌘V`.
  final String? shortcut;

  /// 52 high instead of 48: the main actions of a sheet or a page.
  final bool large;

  /// Whether it takes the whole width.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final (Color fill, Color ink, Color? edge) = switch (kind) {
      ZxButtonKind.primary => (
        c.primaryFill,
        c.onPrimaryFill,
        zx.highContrast ? c.ink : null,
      ),
      ZxButtonKind.ink => (c.ink, c.raised, null),
      ZxButtonKind.secondary => (c.raised, c.ink, c.line),
      ZxButtonKind.text => (Colors.transparent, c.lockInk, null),
      ZxButtonKind.danger => (c.raised, c.danger, c.line),
    };
    final double height = kind == ZxButtonKind.text ? 36 : (large ? 52 : 48);
    final TextStyle style = (large ? zx.text.bodyStrong : zx.text.row).copyWith(
      color: ink,
    );
    return Tappable(
      onTap: onPressed,
      semanticLabel: label,
      excludeChildSemantics: true,
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: Container(
          height: height,
          constraints: const BoxConstraints(minWidth: 48),
          padding: EdgeInsets.symmetric(
            horizontal: kind == ZxButtonKind.text ? 12 : 18,
          ),
          decoration: ShapeDecoration(
            color: state.hovered && kind != ZxButtonKind.text
                ? Color.alphaBlend(ink.withValues(alpha: 0.06), fill)
                : fill,
            shape: StadiumBorder(
              side: edge == null
                  ? BorderSide.none
                  : BorderSide(color: edge, width: zx.edgeWidth),
            ),
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                ScannerIcon(icon!, size: 20, color: ink),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  style: style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (shortcut != null) ...<Widget>[
                const SizedBox(width: 10),
                ShortcutLabel(shortcut!, color: ink),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A keyboard shortcut in a small frame: `⌘1`, `Ctrl+V`.
class ShortcutLabel extends StatelessWidget {
  const ShortcutLabel(this.keys, {this.color, super.key});

  /// The keys.
  final String keys;

  /// The text colour; default muted ink.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final Color ink = color ?? zx.colors.inkMuted;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: ink.withValues(alpha: 0.3)),
        ),
        child: Text(keys, style: zx.text.mono.copyWith(color: ink)),
      ),
    );
  }
}

/// A round icon button, 44 × 44: raised with an edge, or [flat].
class ZxIconButton extends StatelessWidget {
  const ZxIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.flat = false,
    this.selected,
    super.key,
  });

  /// The icon.
  final ScannerIconData icon;

  /// What it does: the tooltip and the screen reader label.
  final String tooltip;

  /// Called on a tap; `null` disables it.
  final VoidCallback? onPressed;

  /// Without fill and edge: in top bars.
  final bool flat;

  /// For a toggle: whether it is on.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final bool on = selected ?? false;
    return Tappable(
      onTap: onPressed,
      tooltip: tooltip,
      toggled: selected,
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: Container(
          width: 44,
          height: 44,
          decoration: ShapeDecoration(
            color: on
                ? c.ink
                : flat
                ? (state.hovered ? c.ink.withValues(alpha: 0.06) : null)
                : c.raised,
            shape: CircleBorder(
              side: flat || on
                  ? BorderSide.none
                  : BorderSide(color: c.line, width: zx.edgeWidth),
            ),
          ),
          alignment: Alignment.center,
          child: ScannerIcon(icon, color: on ? c.raised : c.ink),
        ),
      ),
    );
  }
}
