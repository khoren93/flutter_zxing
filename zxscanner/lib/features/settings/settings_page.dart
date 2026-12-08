import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/preferences.dart';
import '../../app/routes.dart';
import '../../platform/capabilities.dart';
import '../../ui/controls.dart';
import '../../ui/dropdown.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../scan/scan_behaviour.dart';

/// Settings (board ZxsSettingsMain). Built in C3; the language is here
/// from C0-05, scanning from C1-05.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.settings)),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        ZxSectionLabel(context.l10n.settingsScanning),
        const ScanningGroup(),
        const SizedBox(height: 24),
        ZxSectionLabel(context.l10n.settingsAppearance),
        const ZxGroup(children: <Widget>[LanguageRow()]),
        if (kDebugMode) ...<Widget>[
          const SizedBox(height: 24),
          ZxSectionLabel(context.l10n.settingsDebug),
          ZxGroup(
            children: <Widget>[
              ZxRow(
                leading: const ZxIconTile(ZxIcons.stack),
                title: context.l10n.settingsComponents,
                detail: context.l10n.settingsComponentsDetail,
                chevron: true,
                onTap: () => context.push(componentsPath),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}

/// Sound, vibration, what follows a scan, how long the same code is
/// skipped, and copying each code.
class ScanningGroup extends ConsumerWidget {
  const ScanningGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final ScanBehaviour b = ref.watch(scanBehaviourProvider);
    final bool canVibrate = ref.watch(capabilitiesProvider).canVibrate;
    void update(ScanBehaviour Function(ScanBehaviour) change) =>
        ref.read(scanBehaviourProvider.notifier).update(change);
    return ZxGroup(
      children: <Widget>[
        ZxRow(
          leading: const ZxIconTile(ZxIcons.volume),
          title: l10n.settingsSound,
          trailing: ZxSwitch(
            value: b.sound,
            semanticLabel: l10n.settingsSound,
            onChanged: (bool on) =>
                update((ScanBehaviour b) => b.copyWith(sound: on)),
          ),
        ),
        ZxRow(
          leading: const ZxIconTile(ZxIcons.vibrate),
          title: l10n.settingsVibration,
          detail: canVibrate ? null : l10n.settingsNoVibration,
          trailing: ZxSwitch(
            value: canVibrate && b.vibration,
            semanticLabel: l10n.settingsVibration,
            onChanged: canVibrate
                ? (bool on) =>
                      update((ScanBehaviour b) => b.copyWith(vibration: on))
                : null,
          ),
        ),
        ZxRow(
          leading: const ZxIconTile(ZxIcons.open),
          title: l10n.settingsAfterScan,
          trailing: ZxDropdown<AfterScan>(
            inline: true,
            semanticLabel: l10n.settingsAfterScan,
            value: b.afterScan,
            items: <ZxDropdownItem<AfterScan>>[
              ZxDropdownItem<AfterScan>(
                AfterScan.showResult,
                l10n.afterScanResult,
              ),
              ZxDropdownItem<AfterScan>(
                AfterScan.openLinks,
                l10n.afterScanOpenLinks,
              ),
            ],
            onChanged: (AfterScan after) =>
                update((ScanBehaviour b) => b.copyWith(afterScan: after)),
          ),
        ),
        ZxRow(
          leading: const ZxIconTile(ZxIcons.refresh),
          title: l10n.settingsRepeat,
          trailing: ZxDropdown<Duration>(
            inline: true,
            semanticLabel: l10n.settingsRepeat,
            value: b.repeatGap,
            items: <ZxDropdownItem<Duration>>[
              for (final Duration gap in repeatGaps)
                ZxDropdownItem<Duration>(
                  gap,
                  l10n.repeatSkip(
                    gap.inSeconds < 60
                        ? l10n.durationSeconds(gap.inSeconds)
                        : l10n.durationMinutes(gap.inMinutes),
                  ),
                ),
            ],
            onChanged: (Duration gap) =>
                update((ScanBehaviour b) => b.copyWith(repeatGap: gap)),
          ),
        ),
        ZxRow(
          leading: const ZxIconTile(ZxIcons.copy),
          title: l10n.settingsCopy,
          detail: l10n.settingsCopyDetail,
          trailing: ZxSwitch(
            value: b.copy,
            semanticLabel: l10n.settingsCopy,
            onChanged: (bool on) =>
                update((ScanBehaviour b) => b.copyWith(copy: on)),
          ),
        ),
      ],
    );
  }
}

/// Picks the app's language; it changes at once. Every language is named
/// in itself, and "System" says which language the system gives now.
class LanguageRow extends ConsumerWidget {
  const LanguageRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLanguage current = ref.watch(languageProvider);
    final Locale system = Localizations.localeOf(context);
    final String systemName = AppLanguage.of(
      current == AppLanguage.system
          ? system
          // The language the system would give, when another is chosen.
          : basicLocaleListResolution(
              WidgetsBinding.instance.platformDispatcher.locales,
              AppLocalizations.supportedLocales,
            ),
    ).endonym;
    return ZxRow(
      leading: const ZxIconTile(ZxIcons.globe),
      title: context.l10n.settingsLanguage,
      trailing: ZxDropdown<AppLanguage>(
        inline: true,
        semanticLabel: context.l10n.settingsLanguage,
        value: current,
        items: <ZxDropdownItem<AppLanguage>>[
          for (final AppLanguage l in AppLanguage.values)
            ZxDropdownItem<AppLanguage>(
              l,
              l == AppLanguage.system
                  ? context.l10n.languageSystem(systemName)
                  : l.endonym,
            ),
        ],
        onChanged: ref.read(languageProvider.notifier).choose,
      ),
    );
  }
}
