import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'data/settings.dart';
import 'features/settings/privacy.dart';
import 'platform/system_actions.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicenses);
  final ProviderContainer container = ProviderContainer();
  try {
    // The settings come before the first frame, so the theme, the language
    // and onboarding are right from the start. A database that cannot open
    // leaves the defaults rather than a blank window.
    // What the system can do (join Wi‑Fi, add an eSIM) is asked at the
    // same time, so the result page offers only what works.
    await Future.wait(<Future<void>>[
      container
          .read(settingsStoreProvider)
          .load()
          .timeout(const Duration(seconds: 5)),
      container
          .read(systemActionsProvider)
          .prepare()
          .timeout(const Duration(seconds: 3)),
    ]);
  } on Object catch (e, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: e, stack: stack, library: 'zxscanner'),
    );
  }
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const ZxScannerApp(),
    ),
  );
  // Codes older than History keeps go once the app is up.
  unawaited(
    container.read(privacyProvider.notifier).sweep().catchError((_) => 0),
  );
}

/// The SIL Open Font License of the bundled fonts, for the licence page.
Stream<LicenseEntry> _fontLicenses() async* {
  for (final (String family, String file) in <(String, String)>[
    ('Sora', 'OFL-Sora.txt'),
    ('Instrument Sans', 'OFL-InstrumentSans.txt'),
    ('JetBrains Mono', 'OFL-JetBrainsMono.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks(<String>[
      family,
    ], await rootBundle.loadString('assets/fonts/$file'));
  }
}
