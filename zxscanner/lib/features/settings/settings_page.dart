import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/preferences.dart';
import '../../app/routes.dart';
import '../../app/version.dart';
import '../../platform/capabilities.dart';
import '../../platform/desktop_menu.dart';
import '../../platform/scan_sounds.dart';
import '../../platform/system_actions.dart';
import '../../ui/controls.dart';
import '../../ui/dropdown.dart';
import '../../ui/icons.dart';
import '../../ui/mark.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../scan/code_formats.dart';
import '../scan/scan_behaviour.dart';
import 'lock.dart';
import 'menu_bar.dart';
import 'online.dart';
import 'privacy.dart';
import 'settings_scaffold.dart';
import 'sync.dart';
import 'sync_page.dart';

/// Settings, one page (board ZxsSettingsMain): what changes often is right
/// here, the rest one step deeper.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    return SettingsScaffold(
      title: l10n.settings,
      gap: 0,
      children: <Widget>[
        ZxSectionLabel(l10n.settingsScanning),
        const ScanningGroup(),
        const SizedBox(height: space4),
        ZxSectionLabel(l10n.settingsAppearance),
        const AppearanceGroup(),
        // The menu bar item or the tray icon: computers only.
        if (ref.watch(desktopMenuProvider).supported) ...<Widget>[
          const SizedBox(height: space4),
          const MenuBarGroup(),
        ],
        const SizedBox(height: space4),
        ZxSectionLabel(l10n.settingsPrivacyData),
        const PrivacyDataGroup(),
        const SizedBox(height: space4),
        ZxSectionLabel(l10n.settingsAboutApp),
        const AboutGroup(),
        if (kDebugMode) ...<Widget>[
          const SizedBox(height: space4),
          ZxSectionLabel(l10n.settingsDebug),
          ZxGroup(
            children: <Widget>[
              ZxRow(
                leading: const ZxIconTile(ZxIcons.stack),
                title: l10n.settingsComponents,
                detail: l10n.settingsComponentsDetail,
                chevron: true,
                onTap: () => context.push(componentsPath),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// A row value in muted ink, as the end of a row that opens a page.
class _Value extends StatelessWidget {
  const _Value(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: zx.text.row.copyWith(color: zx.colors.inkMuted),
    );
  }
}

/// Sound, vibration, what follows a scan, how long the same code is
/// skipped, copying each code, and the codes to read.
class ScanningGroup extends ConsumerWidget {
  const ScanningGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final ScanBehaviour b = ref.watch(scanBehaviourProvider);
    final ReadFormats formats = ref.watch(readFormatsProvider);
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
        if (b.sound)
          ZxRow(
            leading: const ZxIconTile(ZxIcons.volume),
            title: l10n.settingsTone,
            trailing: ZxDropdown<ScanSound>(
              inline: true,
              semanticLabel: l10n.settingsTone,
              value: b.tone,
              items: <ZxDropdownItem<ScanSound>>[
                for (final ScanSound tone in ScanSound.choices)
                  ZxDropdownItem<ScanSound>(tone, toneName(l10n, tone)),
              ],
              onChanged: (ScanSound tone) {
                ref.read(systemActionsProvider).scanSound(tone);
                update((ScanBehaviour b) => b.copyWith(tone: tone));
              },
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
                AfterScan.openPage,
                l10n.afterScanOpenPage,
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
        ZxRow(
          leading: const ZxIconTile(ZxIcons.qr),
          title: l10n.settingsCodesToRead,
          trailing: _Value(
            formats.all
                ? l10n.settingsCodesAll(CodeFamily.values.length)
                : l10n.settingsCodesSome(
                    formats.chosen.length,
                    CodeFamily.values.length,
                  ),
          ),
          chevron: true,
          onTap: () => context.push(settingsFormatsPath),
        ),
      ],
    );
  }
}

/// The language, the theme and the accent.
class AppearanceGroup extends ConsumerWidget {
  const AppearanceGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final TextStyle heading = zx.text.row.copyWith(
      color: zx.colors.ink,
      fontWeight: FontWeight.w600,
    );
    final ZxAccent accent = ref.watch(accentProvider);
    return ZxGroup(
      children: <Widget>[
        const LanguageRow(),
        Padding(
          padding: const EdgeInsets.fromLTRB(space4, 14, space4, space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ExcludeSemantics(child: Text(l10n.settingsTheme, style: heading)),
              const SizedBox(height: 10),
              ZxSegmented<ThemeMode>(
                expand: true,
                semanticLabel: l10n.settingsTheme,
                segments: <ZxSegment<ThemeMode>>[
                  ZxSegment<ThemeMode>(
                    ThemeMode.system,
                    l10n.settingsThemeSystem,
                  ),
                  ZxSegment<ThemeMode>(
                    ThemeMode.light,
                    l10n.settingsThemeLight,
                  ),
                  ZxSegment<ThemeMode>(ThemeMode.dark, l10n.settingsThemeDark),
                ],
                value: ref.watch(themeModeProvider),
                onChanged: ref.read(themeModeProvider.notifier).choose,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(space4, 14, space4, space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: Text(l10n.settingsAccent, style: heading),
              ),
              const SizedBox(height: 10),
              Semantics(
                role: SemanticsRole.radioGroup,
                label: l10n.settingsAccent,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final ZxAccent a in ZxAccent.values)
                      AccentSwatch(
                        accent: a,
                        selected: a == accent,
                        label: accentName(l10n, a),
                        onTap: () =>
                            ref.read(accentProvider.notifier).choose(a),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The name of [accent] in the app's language.
String accentName(AppLocalizations l10n, ZxAccent accent) => switch (accent) {
  ZxAccent.mint => l10n.settingsAccentMint,
  ZxAccent.blue => l10n.settingsAccentBlue,
  ZxAccent.violet => l10n.settingsAccentViolet,
  ZxAccent.coral => l10n.settingsAccentCoral,
  ZxAccent.pink => l10n.settingsAccentPink,
};

/// One accent: a round swatch, ringed when chosen.
class AccentSwatch extends StatelessWidget {
  const AccentSwatch({
    required this.accent,
    required this.selected,
    required this.label,
    required this.onTap,
    super.key,
  });

  final ZxAccent accent;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    selected: selected,
    semanticLabel: label,
    excludeChildSemantics: true,
    builder: (BuildContext context, TapState state) => PressFade(
      state: state,
      child: Container(
        width: 44,
        height: 44,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? accent.fill : const Color(0x00000000),
            width: 2,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: accent.fill,
            shape: BoxShape.circle,
            // A thin edge keeps a light swatch apart from a light card.
            border: Border.all(color: const Color(0x14000000)),
          ),
        ),
      ),
    ),
  );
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
      leading: const ZxIconTile(ZxIcons.lang),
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

/// Online features, privacy and sync, each a page of its own.
class PrivacyDataGroup extends ConsumerWidget {
  const PrivacyDataGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final int on = ref.watch(onlineFeaturesProvider).on.length;
    final Retention keep = ref.watch(privacyProvider).keep;
    final bool lockOn =
        ref.watch(lockSettingsProvider).on &&
        ref.watch(lockMethodProvider).value != null;
    final bool syncing = ref.watch(
      syncProvider.select((SyncSettings s) => s.on),
    );
    return ZxGroup(
      children: <Widget>[
        ZxRow(
          leading: const ZxIconTile(ZxIcons.globe),
          title: l10n.settingsOnline,
          trailing: _Value(
            on == 0 ? l10n.settingsOnlineAllOff : l10n.settingsOnlineSomeOn(on),
          ),
          chevron: true,
          onTap: () => context.push(settingsOnlinePath),
        ),
        ZxRow(
          leading: const ZxIconTile(ZxIcons.lock),
          title: l10n.settingsPrivacy,
          trailing: _Value(
            !lockOn
                ? retentionLabel(l10n, keep)
                : ref.watch(historyLockedProvider)
                ? l10n.lockLocked
                : l10n.lockUnlocked,
          ),
          chevron: true,
          onTap: () => context.push(settingsPrivacyPath),
        ),
        ZxRow(
          leading: const ZxIconTile(ZxIcons.download),
          title: l10n.transferTitle,
          chevron: true,
          onTap: () => context.push(historyTransferPath()),
        ),
        ZxRow(
          leading: const ZxIconTile(ZxIcons.cloud),
          title: l10n.settingsSync,
          trailing: _Value(
            syncing
                ? placeName(l10n, ref.watch(syncPlaceProvider))
                : l10n.settingsSyncOff,
          ),
          chevron: true,
          onTap: () => context.push(settingsSyncPath),
        ),
      ],
    );
  }
}

/// How long History keeps codes, in words.
String retentionLabel(AppLocalizations l10n, Retention keep) => switch (keep) {
  Retention.forever => l10n.settingsKeepForever,
  Retention.year => l10n.settingsKeepYear,
  Retention.months3 => l10n.settingsKeepMonths3,
  Retention.month => l10n.settingsKeepMonth,
  Retention.week => l10n.settingsKeepWeek,
};

/// The app with its version, and the library it is made with.
class AboutGroup extends ConsumerWidget {
  const AboutGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    return ZxGroup(
      children: <Widget>[
        ZxRow(
          leading: const ZxMark(size: 32),
          title: 'ZXScanner',
          detail: l10n.settingsAboutVersionLine(appVersion),
          chevron: true,
          onTap: () => context.push(settingsAboutPath),
        ),
        ZxRow(
          leading: const ZxIconTile(ZxIcons.heart),
          title: l10n.settingsMadeWith,
          detail: l10n.settingsMadeWithDetail,
          trailing: const ExternalMark(),
          onTap: () => unawaited(
            ref.read(systemActionsProvider).openLink(flutterZxingUrl),
          ),
        ),
      ],
    );
  }
}

/// The name of [tone] in Settings.
String toneName(AppLocalizations l10n, ScanSound tone) => switch (tone) {
  ScanSound.classic => l10n.toneClassic,
  ScanSound.soft => l10n.toneSoft,
  ScanSound.chirp => l10n.toneChirp,
  ScanSound.twice => l10n.toneTwice,
  ScanSound.blip => l10n.toneBlip,
  ScanSound.buzz => l10n.toneBuzz,
};
