import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/routes.dart';
import 'data/settings.dart';
import 'features/settings/lock.dart';
import 'features/settings/privacy.dart';
import 'features/settings/sync.dart';
import 'platform/entry_links.dart';
import 'platform/switcher_cover.dart';
import 'platform/sync/token_vault.dart';
import 'platform/system_actions.dart';

/// [arguments] may hold a link to open (`zxscanner://…`) on Windows and
/// Linux.
Future<void> main(List<String> arguments) async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicenses);
  final ProviderContainer container = ProviderContainer(
    overrides: <Override>[launchArgumentsProvider.overrideWithValue(arguments)],
  );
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
  // Codes older than History keeps go once the app is up; not in a
  // scanner another app started, which may run beside the app itself.
  if (PlatformDispatcher.instance.defaultRouteName != callerScanPath) {
    unawaited(
      container.read(privacyProvider.notifier).sweep().catchError((_) => 0),
    );
    // The app switcher shows the app covered while History is locked.
    container.listen<bool>(
      hideInSwitcherProvider,
      (bool? was, bool hide) =>
          unawaited(container.read(switcherCoverProvider).set(hide: hide)),
      fireImmediately: true,
    );
    // A Google sign-in that an older version kept in the settings table
    // moves to the system's secret store and leaves the database.
    unawaited(container.read(googleTokenVaultProvider).migrate());
    // Sync, when the user turned it on, without asking to sign in.
    unawaited(container.read(syncProvider.notifier).syncOnLaunch());
    // And when the app comes back or is left, so another device in use
    // sees the changes made here. Lives as long as the app.
    AppLifecycleListener(
      onResume: () =>
          unawaited(container.read(syncProvider.notifier).syncQuietly()),
      onHide: () =>
          unawaited(container.read(syncProvider.notifier).syncQuietly()),
    );
  }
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
