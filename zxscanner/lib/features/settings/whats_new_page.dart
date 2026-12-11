import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'settings_scaffold.dart';

/// Settings › About › What's new in 2.0: the highlights of the release, as
/// the stores' release notes tell them (store/*/release_notes.txt).
class WhatsNewPage extends StatelessWidget {
  const WhatsNewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final List<(ScannerIconData, String, String)> items =
        <(ScannerIconData, String, String)>[
          (ZxIcons.scan, l10n.whatsNewReads, l10n.whatsNewReadsDetail),
          (ZxIcons.newIcon, l10n.whatsNewKnows, l10n.whatsNewKnowsDetail),
          (ZxIcons.history, l10n.whatsNewHistory, l10n.whatsNewHistoryDetail),
          (ZxIcons.create, l10n.whatsNewMakes, l10n.whatsNewMakesDetail),
          (ZxIcons.device, l10n.whatsNewWidgets, l10n.whatsNewWidgetsDetail),
          (ZxIcons.shield, l10n.whatsNewFree, l10n.whatsNewFreeDetail),
        ];
    return SettingsScaffold(
      title: l10n.settingsWhatsNew,
      gap: 14,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: space1),
          child: Text(
            l10n.whatsNewIntro,
            style: zx.text.body.copyWith(color: zx.colors.inkMuted),
          ),
        ),
        ZxGroup(
          children: <Widget>[
            for (final (ScannerIconData icon, String title, String detail)
                in items)
              ZxRow(leading: ZxIconTile(icon), title: title, detail: detail),
          ],
        ),
      ],
    );
  }
}
