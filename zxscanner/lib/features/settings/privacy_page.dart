import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../data/providers.dart';
import '../../ui/buttons.dart';
import '../../ui/dropdown.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../import/import_start.dart';
import 'privacy.dart';
import 'settings_page.dart';
import 'settings_scaffold.dart';

/// Settings › Privacy (board ZxsSettingsPrivacy): what History keeps, and
/// Clear History. The lock (C3-04) joins this page later.
class PrivacyPage extends ConsumerWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final PrivacySettings privacy = ref.watch(privacyProvider);
    final PrivacyNotifier notifier = ref.read(privacyProvider.notifier);
    return SettingsScaffold(
      title: l10n.settingsPrivacy,
      children: <Widget>[
        ZxSectionLabel(l10n.settingsPrivacyKeeps),
        ZxGroup(
          children: <Widget>[
            ZxRow(
              leading: const ZxIconTile(ZxIcons.history),
              title: l10n.settingsKeep,
              detail: l10n.settingsKeepDetail,
              trailing: ZxDropdown<Retention>(
                inline: true,
                semanticLabel: l10n.settingsKeep,
                value: privacy.keep,
                items: <ZxDropdownItem<Retention>>[
                  for (final Retention r in Retention.values)
                    ZxDropdownItem<Retention>(r, retentionLabel(l10n, r)),
                ],
                onChanged: (Retention r) => unawaited(notifier.setKeep(r)),
              ),
            ),
            SettingsSwitchRow(
              icon: ZxIcons.image,
              title: l10n.settingsImages,
              value: privacy.images,
              onChanged: notifier.setImages,
            ),
            SettingsSwitchRow(
              icon: ZxIcons.pin,
              title: l10n.settingsPlace,
              detail: l10n.settingsPlaceDetail,
              value: privacy.place,
              onChanged: notifier.setPlace,
            ),
          ],
        ),
        const SizedBox(height: space1),
        ZxButton(
          label: l10n.settingsClear,
          icon: ZxIcons.trash,
          kind: ZxButtonKind.danger,
          large: true,
          expand: true,
          onPressed: () => unawaited(_clear(context, ref)),
        ),
        SettingsNote(
          icon: ZxIcons.shield,
          child: Text(l10n.settingsPrivacyNote),
        ),
      ],
    );
  }

  /// Asks first, then clears History.
  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => const ClearHistoryDialog(),
    );
    if (sure != true) {
      return;
    }
    await ref.read(historyProvider).clear();
    if (context.mounted) {
      showNotice(context, context.l10n.settingsCleared);
    }
  }
}

/// Asks before History is cleared; pops `true` to clear.
class ClearHistoryDialog extends StatelessWidget {
  const ClearHistoryDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    return Dialog(
      backgroundColor: c.raised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusLg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(space5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                container: true,
                header: true,
                child: Text(
                  l10n.settingsClearTitle,
                  style: zx.text.heading.copyWith(color: c.ink),
                ),
              ),
              const SizedBox(height: space2),
              Text(
                l10n.settingsClearBody,
                style: zx.text.body.copyWith(color: c.inkMuted),
              ),
              const SizedBox(height: space5),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: space2,
                runSpacing: space2,
                children: <Widget>[
                  ZxButton(
                    label: l10n.settingsCancel,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  ZxButton(
                    label: l10n.settingsClearConfirm,
                    icon: ZxIcons.trash,
                    kind: ZxButtonKind.danger,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
