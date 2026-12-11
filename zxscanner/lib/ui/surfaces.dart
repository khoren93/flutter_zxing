import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import 'controls.dart';
import 'dropdown.dart';
import 'icons.dart';
import 'large_content.dart';
import 'tappable.dart';
import 'theme.dart';
import 'tokens.dart';

/// A raised card on the page.
class ZxCard extends StatelessWidget {
  const ZxCard({
    required this.child,
    this.padding = const EdgeInsets.all(space4),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Container(
      padding: padding,
      decoration: ShapeDecoration(
        color: zx.colors.raised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXl),
          side: BorderSide(color: zx.colors.line, width: zx.edgeWidth),
        ),
      ),
      child: child,
    );
  }
}

/// Rows in one raised group with hairlines between them: settings, the
/// details of a result.
class ZxGroup extends StatelessWidget {
  const ZxGroup({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final BorderSide line = BorderSide(
      color: zx.colors.line,
      width: zx.edgeWidth,
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: zx.colors.raised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: line,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radiusLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < children.length; i++)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: i == children.length - 1
                      ? null
                      : Border(bottom: line),
                ),
                child: children[i],
              ),
          ],
        ),
      ),
    );
  }
}

/// A row of a [ZxGroup] or a list: an optional icon, a title, a detail and
/// something at the end (a value, a switch, a chevron).
class ZxRow extends StatelessWidget {
  const ZxRow({
    required this.title,
    this.detail,
    this.leading,
    this.trailing,
    this.onTap,
    this.chevron = false,
    this.semanticLabel,
    this.onLongPress,
    super.key,
  });

  final String title;
  final String? detail;
  final Widget? leading;
  final Widget? trailing;

  /// Opens or changes something; `null` for a row that only shows.
  final VoidCallback? onTap;

  /// Shows that the row opens a page.
  final bool chevron;

  final String? semanticLabel;

  /// A menu on a long press, also offered to screen readers.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    Widget row(TapState? state) => Container(
      constraints: const BoxConstraints(minHeight: 56),
      color: state != null && (state.hovered || state.pressed)
          ? c.ink.withValues(alpha: state.pressed ? 0.06 : 0.03)
          : null,
      padding: const EdgeInsets.symmetric(horizontal: space4, vertical: space2),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          // With large text on a phone the control goes under the title,
          // which then keeps whole words.
          final bool stacked =
              trailing != null && box.maxWidth < 600 && isLargeText(context);
          return Row(
            children: <Widget>[
              if (leading != null) ...<Widget>[
                leading!,
                const SizedBox(width: space3),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    // A switch or a menu at the end is labelled with the
                    // title already: merged, the title was read twice.
                    ExcludeSemantics(
                      excluding:
                          onTap == null &&
                          (trailing is ZxSwitch || trailing is ZxDropdown),
                      child: Text(
                        title,
                        style: zx.text.row.copyWith(color: c.ink),
                      ),
                    ),
                    if (detail != null)
                      Text(
                        detail!,
                        style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                      ),
                    if (stacked) ...<Widget>[
                      const SizedBox(height: space1),
                      trailing!,
                    ],
                  ],
                ),
              ),
              if (trailing != null && !stacked) ...<Widget>[
                const SizedBox(width: space3),
                // A long value, such as a language with the system's, gives
                // way to the title and ends with an ellipsis.
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * 0.6),
                  child: trailing,
                ),
              ],
              if (chevron) ...<Widget>[
                const SizedBox(width: space2),
                ScannerIcon(ZxIcons.chev, size: 20, color: c.inkMuted),
              ],
            ],
          );
        },
      ),
    );
    if (onTap == null) {
      return MergeSemantics(child: row(null));
    }
    return Tappable(
      onTap: onTap,
      onLongPress: onLongPress,
      semanticLabel: semanticLabel,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => row(state),
    );
  }
}

/// How a [ZxIconTile] looks.
enum ZxTileTone {
  /// Settings rows: surface with an edge, 32.
  neutral,

  /// Rows that open a flow: mint, 40.
  brand,
}

/// The rounded square with an icon at the start of a row.
class ZxIconTile extends StatelessWidget {
  const ZxIconTile(this.icon, {this.tone = ZxTileTone.neutral, super.key});

  final ScannerIconData icon;
  final ZxTileTone tone;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final bool brand = tone == ZxTileTone.brand;
    return Container(
      width: brand ? 40 : 32,
      height: brand ? 40 : 32,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: brand ? c.lockSoft : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(brand ? 12 : radiusSm),
          side: brand
              ? BorderSide.none
              : BorderSide(color: c.line, width: zx.edgeWidth),
        ),
      ),
      child: ScannerIcon(
        icon,
        size: brand ? 22 : 18,
        color: brand ? c.lockInk : c.ink,
      ),
    );
  }
}

/// The small all-caps label above a group of rows.
class ZxSectionLabel extends StatelessWidget {
  const ZxSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(space3, space3, space3, space1),
      child: Semantics(
        container: true,
        header: true,
        child: Text(
          text.toUpperCase(),
          style: zx.text.caption.copyWith(color: zx.colors.inkMuted),
        ),
      ),
    );
  }
}

/// How a [ZxTag] looks.
enum ZxTagTone { neutral, made, ok, warn, danger }

/// A small all-caps tag: the kind of a code, "Created", a check's result.
class ZxTag extends StatelessWidget {
  const ZxTag(this.text, {this.tone = ZxTagTone.neutral, super.key});

  final String text;
  final ZxTagTone tone;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final (Color fill, Color ink) = switch (tone) {
      ZxTagTone.neutral => (c.surface, c.inkMuted),
      ZxTagTone.made => (c.made, c.madeInk),
      ZxTagTone.ok => (c.lockSoft, c.lockInk),
      ZxTagTone.warn => (c.warnSoft, c.signalInk),
      ZxTagTone.danger => (c.dangerSoft, c.danger),
    };
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: space2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
        border: zx.highContrast ? Border.all(color: ink) : null,
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          text.toUpperCase(),
          style: zx.text.caption.copyWith(
            color: ink,
            fontSize: 11,
            height: 14 / 11,
          ),
        ),
      ),
    );
  }
}
