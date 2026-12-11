import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/check_ins.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/scan/check_in.dart';
import 'package:zxscanner/features/scan/check_in_sheet.dart';
import 'package:zxscanner/features/scan/scan_mode.dart';
import 'package:zxscanner/features/scan/scan_page.dart';

import '../support/app.dart';
import '../support/codes.dart';
import '../support/fake_scanners.dart';
import '../support/ui.dart';

/// Lets the database answer, then the frames settle.
Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Closes the app so drift's stream timers run out.
Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await _settle(tester);
}

/// A folder "Conference · day 1" with three guests; its id.
Future<String> _guests(WidgetTester tester, ProviderContainer c) async =>
    (await tester.runAsync(() async {
      final HistoryRepository history = c.read(historyProvider);
      final String id = (await history.addFolder('Conference · day 1')).id;
      for (final (String payload, String title) in <(String, String)>[
        ('TKT-0042', 'Anna Petrosyan'),
        ('TKT-0043', 'Aram Sargsyan'),
        ('TKT-0044', 'Lilit Hakobyan'),
      ]) {
        await history.add(
          NewCode(
            origin: CodeOrigin.camera,
            format: 'qrCode',
            payload: payload,
            title: title,
            folderId: id,
          ),
        );
      }
      return id;
    }))!;

void main() {
  testWidgets('at the door: let in, flagged, refused, Undo and anyway', (
    WidgetTester tester,
  ) async {
    final FakeScanners scanners = FakeScanners();
    final ProviderContainer c = await pumpApp(tester, scanners: scanners);
    final String list = await _guests(tester, c);
    c.read(checkInListProvider.notifier).choose(list);
    c.read(scanModeProvider.notifier).choose(ScanMode.checkIn);
    await _settle(tester);
    // The list over the camera.
    expect(find.text('Conference · day 1'), findsOneWidget);

    final ScannerTemplate template = scanners.template!;
    Future<ScanVerdict?> check(String text) async =>
        tester.runAsync<ScanVerdict?>(() async => template.check!(qr(text)));
    int scannedAgain = 0;
    CheckInSheet sheet(ScanVerdict verdict, String text) =>
        template.resultBuilder!(
              tester.element(find.byType(ScanPage)),
              ScannerResult(
                barcode: qr(text),
                capture: BarcodeCapture(
                  barcodes: <Barcode>[qr(text)],
                  imageSize: const Size(100, 100),
                  time: DateTime(2026),
                ),
                scanAgain: () => scannedAgain++,
                finish: ([_]) {},
                verdict: verdict,
              ),
            )!
            as CheckInSheet;

    final ScanVerdict first = (await check('TKT-0042'))!;
    expect(first.kind, ScanVerdictKind.accept);
    final CheckInShown shown = first.data! as CheckInShown;
    expect(shown.progress, (done: 1, total: 3));
    expect(shown.list, 'Conference · day 1');

    final ScanVerdict again = (await check('TKT-0042'))!;
    expect(again.kind, ScanVerdictKind.warn);
    // Admit anyway writes a second admission and scans on.
    sheet(again, 'TKT-0042').onAnyway();
    expect(scannedAgain, 1);

    final ScanVerdict outsider = (await check('TKT-7781-X'))!;
    expect(outsider.kind, ScanVerdictKind.reject);
    expect(outsider.title, 'Not on the list');
    expect(outsider.message, 'No such code in Conference · day 1');

    // Undo takes Aram's admission back.
    final ScanVerdict aram = (await check('TKT-0043'))!;
    sheet(aram, 'TKT-0043').onUndo();
    expect(scannedAgain, 2);
    final List<CheckInRow> rows = (await tester.runAsync(
      () => c.read(checkInsProvider).admissions(list),
    ))!;
    expect(rows.map((CheckInRow r) => (r.payload, r.anyway)), <(String, bool)>[
      ('TKT-0042', false),
      ('TKT-0042', true),
    ]);
    await _end(tester);
  });

  testWidgets('check-in without a list asks for one', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester, scanners: FakeScanners());
    final String list = await _guests(tester, c);
    c.read(scanModeProvider.notifier).choose(ScanMode.checkIn);
    await _settle(tester);
    await tester.tap(find.text('Conference · day 1').last);
    await _settle(tester);
    expect(c.read(checkInListProvider), list);
    expect(c.read(scanModeProvider), ScanMode.checkIn);
    await _end(tester);
  });

  testWidgets('a batch becomes the check-in list', (WidgetTester tester) async {
    final ProviderContainer c = await pumpApp(tester, scanners: FakeScanners());
    final String list = await _guests(tester, c);
    unawaited(c.read(routerProvider).push(batchPath(list)));
    await _settle(tester);
    await tester.tap(find.text('Use as a check-in list'));
    await _settle(tester);
    expect(c.read(checkInListProvider), list);
    expect(c.read(scanModeProvider), ScanMode.checkIn);
    expect(c.read(routerProvider).state.uri.path, AppSection.scan.path);
    await _end(tester);
  });

  testWidgets('the sheet says who and how far the list is', (
    WidgetTester tester,
  ) async {
    final DateTime at = DateTime.now().toUtc();
    final CodeRow anna = CodeRow(
      id: 'c1',
      createdAt: at,
      updatedAt: at,
      origin: CodeOrigin.camera,
      format: 'qrCode',
      payload: 'TKT-0042',
      kind: 'text',
      title: 'Anna Petrosyan',
      note: 'Ticket 0042 · Standard',
      favourite: false,
      folderId: 'f1',
    );
    final CheckInRow earlier = CheckInRow(
      id: 'k1',
      createdAt: at,
      updatedAt: at,
      folderId: 'f1',
      codeId: 'c1',
      payload: 'TKT-0042',
      device: 'other',
      anyway: false,
    );
    await pumpUi(
      tester,
      CheckInSheet(
        shown: (
          verdict: CheckInVerdict(
            CheckInKind.already,
            payload: 'TKT-0042',
            entry: anna,
            earlier: earlier,
          ),
          progress: (done: 37, total: 120),
          list: 'Conference · day 1',
          device: 'this',
        ),
        onNext: () {},
        onUndo: () {},
        onAnyway: () {},
      ),
    );
    expect(find.text('Checked in before'), findsOneWidget);
    expect(find.textContaining('on another device'), findsOneWidget);
    expect(find.text('Anna Petrosyan'), findsOneWidget);
    expect(find.text('Ticket 0042 · Standard'), findsOneWidget);
    expect(find.text('37 of 120 checked in'), findsOneWidget);
    expect(find.text('Admit anyway'), findsOneWidget);
  });
}
