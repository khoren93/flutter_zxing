import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../platform/link_online.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'online.dart';
import 'pdf_font.dart';
import 'settings_scaffold.dart';

/// Settings › Online features (board ZxsSettingsOnline): each off until
/// turned on, with what goes where under it; at the end the font for
/// Cyrillic and Armenian in PDFs, downloaded only when asked for.
class OnlinePage extends ConsumerWidget {
  const OnlinePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final OnlineFeatures features = ref.watch(onlineFeaturesProvider);
    Widget toggle(OnlineFeature f, String title, String detail) =>
        SettingsSwitchRow(
          title: title,
          detail: detail,
          value: features.allows(f),
          onChanged: (bool on) =>
              ref.read(onlineFeaturesProvider.notifier).set(f, on: on),
        );
    return SettingsScaffold(
      title: l10n.settingsOnline,
      children: <Widget>[
        ZxCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const ZxIconTile(ZxIcons.globe, tone: ZxTileTone.brand),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      container: true,
                      header: true,
                      child: Text(
                        l10n.settingsOnlineHeadline,
                        style: zx.text.bodyStrong.copyWith(
                          color: zx.colors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: space1),
                    Text(
                      l10n.settingsOnlineIntro,
                      style: zx.text.rowDetail.copyWith(
                        color: zx.colors.inkMuted,
                        fontSize: 14,
                        height: 20 / 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ZxSectionLabel(l10n.settingsOnlineLinks),
        ZxGroup(
          children: <Widget>[
            toggle(
              OnlineFeature.safeBrowsing,
              l10n.settingsOnlineSafeBrowsing,
              // A build without a key cannot ask Google: it says so.
              ref.watch(linkOnlineProvider).canCheckSafeBrowsing
                  ? l10n.settingsOnlineSafeBrowsingDetail
                  : '${l10n.settingsOnlineSafeBrowsingDetail} '
                        '${l10n.linkOnlineSafeNoKey}.',
            ),
            toggle(
              OnlineFeature.shortLinks,
              l10n.settingsOnlineShortLinks,
              l10n.settingsOnlineShortLinksDetail,
            ),
          ],
        ),
        ZxSectionLabel(l10n.settingsOnlineFacts),
        ZxGroup(
          children: <Widget>[
            toggle(
              OnlineFeature.products,
              l10n.settingsOnlineProducts,
              l10n.settingsOnlineProductsDetail,
            ),
            toggle(
              OnlineFeature.books,
              l10n.settingsOnlineBooks,
              l10n.settingsOnlineBooksDetail,
            ),
            toggle(
              OnlineFeature.vehicles,
              l10n.settingsOnlineVehicles,
              l10n.settingsOnlineVehiclesDetail,
            ),
          ],
        ),
        ZxSectionLabel(l10n.settingsOnlinePdf),
        const ZxGroup(children: <Widget>[PdfFontRow()]),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: space3),
          child: Text(
            l10n.settingsOnlineFoot,
            textAlign: TextAlign.center,
            style: zx.text.rowDetail.copyWith(color: zx.colors.inkMuted),
          ),
        ),
      ],
    );
  }
}
