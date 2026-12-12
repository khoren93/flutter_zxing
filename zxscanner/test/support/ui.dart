import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/l10n/app_localizations.dart';
import 'package:zxscanner/ui/theme.dart';
import 'package:zxscanner/ui/tokens.dart';

/// Pumps [child] on a page of the app's theme.
Future<void> pumpUi(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.light,
  bool highContrast = false,
  ZxAccent accent = ZxAccent.mint,
  Size size = const Size(390, 844),
  Alignment alignment = Alignment.topCenter,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(
        brightness: brightness,
        highContrast: highContrast,
        accent: accent,
      ),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<Object?>>[
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: Align(
          alignment: alignment,
          child: Padding(padding: const EdgeInsets.all(20), child: child),
        ),
      ),
    ),
  );
}
