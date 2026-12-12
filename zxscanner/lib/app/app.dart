import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/tappable.dart';
import '../ui/theme.dart';
import '../ui/tokens.dart';
import 'desktop_menu_host.dart';
import 'entry_host.dart';
import 'l10n.dart';
import 'preferences.dart';
import 'router.dart';
import 'system_surfaces_host.dart';

/// The app: theme, accent, language and routes.
class ZxScannerApp extends ConsumerWidget {
  const ZxScannerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(routerProvider);
    final ZxAccent accent = ref.watch(accentProvider);
    return MaterialApp.router(
      title: 'ZXScanner',
      debugShowCheckedModeBanner: false,
      themeMode: ref.watch(themeModeProvider),
      // `null` follows the system; a language the app lacks gives English.
      locale: ref.watch(languageProvider).locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<Object?>>[
        AppLocalizations.delegate,
        // Material, Cupertino and widgets texts from material_ui: the list
        // gen-l10n writes still names flutter_localizations' deprecated ones.
        ...GlobalMaterialLocalizations.delegates,
        // The scanner's texts need no delegate: ScannerLocalizations.of
        // takes the app's language, English for one the library lacks.
      ],
      theme: buildTheme(brightness: Brightness.light, accent: accent),
      darkTheme: buildTheme(brightness: Brightness.dark, accent: accent),
      highContrastTheme: buildTheme(
        brightness: Brightness.light,
        highContrast: true,
        accent: accent,
      ),
      highContrastDarkTheme: buildTheme(
        brightness: Brightness.dark,
        highContrast: true,
        accent: accent,
      ),
      routerConfig: router,
      builder: (BuildContext context, Widget? child) {
        // Tab keeps the control it reaches in view, both ways.
        child = FocusTraversalGroup(policy: keyboardTraversal, child: child!);
        // The menu bar item of a computer, while the app runs, the links
        // from outside, and History and My codes in the system's search
        // and widgets (Android, iOS).
        // The status bar follows the theme: dark clock and icons on light
        // pages, white on dark ones. Scan sets its own over the camera.
        final Widget app = AnnotatedRegion<SystemUiOverlayStyle>(
          value:
              (Theme.of(context).brightness == Brightness.dark
                      ? SystemUiOverlayStyle.light
                      : SystemUiOverlayStyle.dark)
                  .copyWith(statusBarColor: const Color(0x00000000)),
          child: EntryHost(
            child: DesktopMenuHost(child: SystemSurfacesHost(child: child)),
          ),
        );
        // The canvas fonts write Latin only: other scripts get the system
        // font for every style.
        if (usesLatinScript(Localizations.localeOf(context))) {
          return app;
        }
        final ThemeData theme = Theme.of(context);
        return Theme(
          data: buildTheme(
            brightness: theme.brightness,
            highContrast: ZxTheme.of(context).highContrast,
            accent: accent,
            latin: false,
          ),
          child: app,
        );
      },
    );
  }
}
