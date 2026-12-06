import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/theme.dart';
import '../ui/tokens.dart';
import 'preferences.dart';
import 'router.dart';

/// The app: theme and routes.
class ZxScannerApp extends ConsumerWidget {
  const ZxScannerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'ZXScanner',
      debugShowCheckedModeBanner: false,
      themeMode: ref.watch(themeModeProvider),
      theme: buildTheme(brightness: Brightness.light),
      darkTheme: buildTheme(brightness: Brightness.dark),
      highContrastTheme: buildTheme(
        brightness: Brightness.light,
        highContrast: true,
      ),
      highContrastDarkTheme: buildTheme(
        brightness: Brightness.dark,
        highContrast: true,
      ),
      routerConfig: router,
      builder: (BuildContext context, Widget? child) {
        // The canvas fonts write Latin only: other scripts get the system
        // font for every style.
        if (usesLatinScript(Localizations.localeOf(context))) {
          return child!;
        }
        final ThemeData theme = Theme.of(context);
        return Theme(
          data: buildTheme(
            brightness: theme.brightness,
            highContrast: ZxTheme.of(context).highContrast,
            latin: false,
          ),
          child: child!,
        );
      },
    );
  }
}
