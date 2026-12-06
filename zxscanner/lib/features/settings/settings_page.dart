import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/preferences.dart';
import '../../app/routes.dart';
import '../../ui/dropdown.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';

/// Settings. Built in C3; the language is here from C0-05.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.settings)),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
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
