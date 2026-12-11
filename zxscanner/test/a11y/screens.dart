import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/history/history_page.dart';
import 'package:zxscanner/features/history/history_state.dart';
import 'package:zxscanner/features/import/import_models.dart';
import 'package:zxscanner/features/import/import_session.dart';
import 'package:zxscanner/features/import/import_start.dart';
import 'package:zxscanner/features/scan/camera_hold.dart';

import '../support/app.dart';
import '../support/codes.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_import.dart';

/// One screen of the audit: how to reach it from a fresh app.
@immutable
final class AuditScreen {
  const AuditScreen(
    this.name,
    this.open, {
    this.onboarded = true,
    this.camera = false,
  });

  final String name;

  /// Fills History and goes to the screen.
  final Future<void> Function(WidgetTester tester, ProviderContainer app) open;

  /// False for the first-run pages.
  final bool onboarded;

  /// The Scan section starts on the (fake) camera.
  final bool camera;
}

/// Lets the database answer, then the frames settle.
Future<void> settle(WidgetTester tester) async {
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Closes the app so drift's stream timers and snack bars run out.
Future<void> endApp(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpWidget(const SizedBox());
  await settle(tester);
}

/// Runs [work] on the database: drift needs real time, not the test's.
Future<T> db<T>(WidgetTester tester, Future<T> Function() work) async =>
    (await tester.runAsync(work)) as T;

/// Opens the app for [screen] in a window of [size], [dark] or light.
Future<ProviderContainer> openScreen(
  WidgetTester tester,
  AuditScreen screen, {
  required Size size,
  bool dark = false,
}) async {
  // The system's brightness: choosing the theme in the app would write to
  // the database in the test's fake time.
  tester.platformDispatcher.platformBrightnessTestValue = dark
      ? Brightness.dark
      : Brightness.light;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  final ProviderContainer app = await pumpApp(
    tester,
    size: size,
    onboarded: screen.onboarded,
    capabilities: FakeCapabilities(startsOnCamera: screen.camera),
    readers: FakeCodeReaders(
      images: <String, List<Barcode>>{
        'label.png': <Barcode>[qr('https://pub.dev'), qr('LOT-42')],
        'blank.png': <Barcode>[],
      },
    ),
  );
  await screen.open(tester, app);
  await settle(tester);
  return app;
}

NewCode _code(
  String payload, {
  required String kind,
  String format = 'qrCode',
  String? title,
  String? folderId,
}) => NewCode(
  origin: CodeOrigin.camera,
  format: format,
  payload: payload,
  kind: kind,
  title: title ?? payload,
  folderId: folderId,
);

/// A code of each kind the result page shows differently.
final Map<String, NewCode> resultSamples = <String, NewCode>{
  'link': _code('https://example.com/menu', kind: 'url', title: 'example.com'),
  'wifi': _code(
    'WIFI:S:Studio 5G;T:WPA;P:secret123;;',
    kind: 'wifi',
    title: 'Studio 5G',
  ),
  'contact': _code(
    'BEGIN:VCARD\nVERSION:3.0\nFN:Ann Lee\nORG:Lumen\n'
    'TEL:+15551234567\nEMAIL:ann@example.com\nEND:VCARD',
    kind: 'contact',
    title: 'Ann Lee',
  ),
  'product': _code(
    '4006381333931',
    kind: 'product',
    format: 'ean13',
    title: '4006381333931',
  ),
  'text': _code('Hello from the label printer', kind: 'text'),
};

Future<void> _go(ProviderContainer app, String path) async =>
    app.read(routerProvider).go(path);

/// Codes of three kinds, two in a saved batch: History shows it as one
/// row.
Future<String> _fill(WidgetTester tester, ProviderContainer app) =>
    db(tester, () async {
      final HistoryRepository h = app.read(historyProvider);
      final FolderRow folder = await h.addFolder('Groceries', batch: true);
      await h.add(resultSamples['link']!);
      await h.add(resultSamples['wifi']!);
      await h.add(_code('LOT-42', kind: 'text', folderId: folder.id));
      await h.add(_code('LOT-43', kind: 'text', folderId: folder.id));
      return folder.id;
    });

/// The screens every audit goes through.
final List<AuditScreen> auditScreens = <AuditScreen>[
  AuditScreen(
    'scan (camera)',
    (WidgetTester _, ProviderContainer _) async {},
    camera: true,
  ),
  AuditScreen('scan (camera held)', (
    WidgetTester tester,
    ProviderContainer app,
  ) async {
    app.read(cameraHeldProvider.notifier).hold();
    await tester.pumpAndSettle();
  }, camera: true),
  AuditScreen('scan (files)', (WidgetTester _, ProviderContainer _) async {}),
  for (final MapEntry<String, NewCode> sample in resultSamples.entries)
    AuditScreen('result: ${sample.key}', (
      WidgetTester tester,
      ProviderContainer app,
    ) async {
      final CodeRow row = await db(
        tester,
        () => app.read(historyProvider).add(sample.value),
      );
      await _go(app, resultPath(row.id));
    }),
  AuditScreen(
    'history (empty)',
    (WidgetTester _, ProviderContainer app) =>
        _go(app, AppSection.history.path),
  ),
  AuditScreen('history', (WidgetTester tester, ProviderContainer app) async {
    await _fill(tester, app);
    await _go(app, AppSection.history.path);
  }),
  AuditScreen('history: folders', (
    WidgetTester tester,
    ProviderContainer app,
  ) async {
    await _fill(tester, app);
    await _go(app, historyFoldersPath);
  }),
  AuditScreen('history: a folder', (
    WidgetTester tester,
    ProviderContainer app,
  ) async {
    final String folder = await _fill(tester, app);
    app
        .read(historyQueryProvider.notifier)
        .update((HistoryQuery q) => q.copyWith(folderId: () => folder));
    await _go(app, AppSection.history.path);
  }),
  AuditScreen('batch', (WidgetTester tester, ProviderContainer app) async {
    final String folder = await _fill(tester, app);
    await _go(app, batchPath(folder));
  }),
  AuditScreen(
    'create',
    (WidgetTester _, ProviderContainer app) => _go(app, AppSection.create.path),
  ),
  AuditScreen(
    'create: kinds',
    (WidgetTester _, ProviderContainer app) => _go(app, createKindsPath),
  ),
  AuditScreen(
    'create: wifi form',
    (WidgetTester _, ProviderContainer app) => _go(app, createFormPath('wifi')),
  ),
  AuditScreen(
    'create: contact form',
    (WidgetTester _, ProviderContainer app) =>
        _go(app, createFormPath('contact')),
  ),
  AuditScreen(
    'settings',
    (WidgetTester _, ProviderContainer app) => _go(app, settingsPath),
  ),
  AuditScreen(
    'settings: formats',
    (WidgetTester _, ProviderContainer app) => _go(app, settingsFormatsPath),
  ),
  AuditScreen(
    'settings: online',
    (WidgetTester _, ProviderContainer app) => _go(app, settingsOnlinePath),
  ),
  AuditScreen(
    'settings: privacy',
    (WidgetTester _, ProviderContainer app) => _go(app, settingsPrivacyPath),
  ),
  AuditScreen(
    'settings: about',
    (WidgetTester _, ProviderContainer app) => _go(app, settingsAboutPath),
  ),
  AuditScreen(
    'settings: what is new',
    (WidgetTester _, ProviderContainer app) => _go(app, settingsWhatsNewPath),
  ),
  AuditScreen('import', (WidgetTester tester, ProviderContainer app) async {
    await _go(app, AppSection.scan.path);
    await tester.pump();
    final BuildContext context = tester.element(find.byType(Navigator).first);
    final ImportLabels labels = importLabels(context);
    await tester.runAsync(
      () => app.read(importSessionProvider.notifier).start(<ImportFile>[
        fakeFile('label.png'),
        fakeFile('blank.png'),
      ], labels),
    );
    await _go(app, importPath);
  }),
  AuditScreen(
    'history: import',
    (WidgetTester _, ProviderContainer app) =>
        _go(app, historyTransferPath(import: true)),
  ),
  AuditScreen('history: export', (
    WidgetTester tester,
    ProviderContainer app,
  ) async {
    await _fill(tester, app);
    await _go(app, historyTransferPath());
  }),
  AuditScreen('history: filters sheet', (
    WidgetTester tester,
    ProviderContainer app,
  ) async {
    await _fill(tester, app);
    await _go(app, AppSection.history.path);
    await settle(tester);
    // A desktop shows the filters beside the table.
    if (find.byType(FiltersButton).evaluate().isNotEmpty) {
      await tester.tap(find.byType(FiltersButton));
    }
  }),
  AuditScreen('result: more sheet', (
    WidgetTester tester,
    ProviderContainer app,
  ) async {
    final CodeRow row = await db(
      tester,
      () => app.read(historyProvider).add(resultSamples['link']!),
    );
    await _go(app, resultPath(row.id));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('More'));
  }),
  AuditScreen(
    'onboarding',
    (WidgetTester _, ProviderContainer _) async {},
    onboarded: false,
  ),
];
