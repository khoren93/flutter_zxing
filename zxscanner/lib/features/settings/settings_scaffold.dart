import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';

/// The widest Settings page: on a computer the rows stay a readable width.
const double _maxWidth = 640;

/// A page of Settings (boards ZxsSettings*): a round back button and the
/// title, then the page in a column that scrolls.
class SettingsScaffold extends StatelessWidget {
  const SettingsScaffold({
    required this.title,
    required this.children,
    this.gap = space2,
    super.key,
  });

  final String title;
  final List<Widget> children;

  /// The space between [children].
  final double gap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                  child: Row(
                    children: <Widget>[
                      if (GoRouter.of(context).canPop()) ...<Widget>[
                        ZxIconButton(
                          icon: ZxIcons.back,
                          tooltip: context.l10n.back,
                          onPressed: () => context.pop(),
                        ),
                        const SizedBox(width: space3),
                      ],
                      Expanded(
                        child: Semantics(
                          container: true,
                          header: true,
                          child: Text(
                            title,
                            style: zx.text.title.copyWith(color: zx.colors.ink),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      space2,
                      16,
                      space6 + MediaQuery.viewPaddingOf(context).bottom,
                    ),
                    children: <Widget>[
                      for (int i = 0; i < children.length; i++) ...<Widget>[
                        if (i > 0) SizedBox(height: gap),
                        children[i],
                      ],
                    ],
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

/// A switch row of a group: the title, a line under it, and the switch.
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.detail,
    this.icon,
    super.key,
  });

  final String title;
  final String? detail;
  final ScannerIconData? icon;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => ZxRow(
    leading: icon == null ? null : ZxIconTile(icon!),
    title: title,
    detail: detail,
    trailing: ZxSwitch(
      value: value,
      semanticLabel: title,
      onChanged: onChanged,
    ),
  );
}

/// A note at the end of a page: an icon and a few lines, in a soft box.
class SettingsNote extends StatelessWidget {
  const SettingsNote({required this.icon, required this.child, super.key});

  final ScannerIconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(
        // Solid with Increase Contrast: nothing shows through.
        color: zx.highContrast ? c.raised : c.raised.withValues(alpha: 0.6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: BorderSide(color: c.line, width: zx.edgeWidth),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(top: 1),
              child: ScannerIcon(icon, size: 18, color: c.inkMuted),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DefaultTextStyle.merge(
              style: zx.text.rowDetail.copyWith(color: c.inkMuted),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// The end of a row that opens a page in the browser.
class ExternalMark extends StatelessWidget {
  const ExternalMark({super.key});

  @override
  Widget build(BuildContext context) => ScannerIcon(
    ZxIcons.open,
    size: 18,
    color: ZxTheme.of(context).colors.inkMuted,
  );
}
