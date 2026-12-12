import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/scan/check_in.dart';
import 'package:zxscanner/features/scan/check_in_sheet.dart';
import 'package:zxscanner/features/scan/scan_behaviour.dart';
import 'package:zxscanner/features/scan/scan_mode.dart';

import '../support/app.dart';
import '../support/codes.dart';
import '../support/fake_scanners.dart';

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

String _path(ProviderContainer c) => c.read(routerProvider).state.uri.path;

/// Scans [text] in single mode as the scanner does: the check saves it,
/// then its sheet shows. The id of its History entry.
Future<String> _scan(
  WidgetTester tester,
  ProviderContainer c,
  FakeScanners scanners,
  String text,
) async {
  final AppDatabase db = c.read(databaseProvider);
  final String id = (await tester.runAsync(() async {
    await scanners.template!.check!(qr(text));
    while (true) {
      final List<CodeRow> rows = await db.select(db.codes).get();
      if (rows.isNotEmpty) {
        return rows.single.id;
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }))!;
  scanners.result.value = qr(text);
  await tester.pump();
  return id;
}

/// Goes back from the page over the scanner.
Future<void> _back(WidgetTester tester, ProviderContainer c) async {
  c.read(routerProvider).pop();
  await _settle(tester);
}

void main() {
  testWidgets('Open shows the page of the code just saved; back, the scanner '
      'scans again', (WidgetTester tester) async {
    final FakeScanners scanners = FakeScanners();
    final ProviderContainer c = await pumpApp(tester, scanners: scanners);
    final String id = await _scan(tester, c, scanners, 'LOT-42');

    final Finder sheet = find.byType(BarcodeResultSheet);
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('Scan again')),
      findsNothing,
      reason: 'the close button scans again',
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Copy')),
      findsOneWidget,
    );

    await tester.tap(find.descendant(of: sheet, matching: find.text('Open')));
    await _settle(tester);
    expect(_path(c), resultPath(id));
    expect(scanners.scannedAgain, 0, reason: 'paused while the page shows');

    await _back(tester, c);
    expect(_path(c), isNot(resultPath(id)));
    expect(scanners.scannedAgain, 1);
    expect(scanners.result.value, isNull);
    await _end(tester);
  });

  testWidgets('a tap on the code opens its page too, and says so to screen '
      'readers', (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final FakeScanners scanners = FakeScanners();
    final ProviderContainer c = await pumpApp(tester, scanners: scanners);
    final String id = await _scan(tester, c, scanners, 'LOT-42');

    expect(
      tester.getSemantics(find.bySemanticsLabel("Open the code's page")),
      isSemantics(isButton: true, hasTapAction: true),
    );
    await tester.tap(
      find
          .descendant(
            of: find.byType(BarcodeResultSheet),
            matching: find.text('LOT-42'),
          )
          .first,
    );
    await _settle(tester);
    expect(_path(c), resultPath(id));

    await _back(tester, c);
    expect(scanners.scannedAgain, 1);
    semantics.dispose();
    await _end(tester);
  });

  testWidgets('the close button scans again and opens nothing', (
    WidgetTester tester,
  ) async {
    final FakeScanners scanners = FakeScanners();
    final ProviderContainer c = await pumpApp(tester, scanners: scanners);
    await _scan(tester, c, scanners, 'LOT-42');
    final String before = _path(c);

    await tester.tap(find.bySemanticsLabel('Scan again'));
    await _settle(tester);
    expect(scanners.scannedAgain, 1);
    expect(find.byType(BarcodeResultSheet), findsNothing);
    expect(_path(c), before);
    await _end(tester);
  });

  group("with Open the code's page", () {
    Future<ProviderContainer> pump(
      WidgetTester tester,
      FakeScanners scanners,
    ) async {
      final ProviderContainer c = await pumpApp(tester, scanners: scanners);
      c
          .read(scanBehaviourProvider.notifier)
          .update(
            (ScanBehaviour b) => b.copyWith(afterScan: AfterScan.openPage),
          );
      await _settle(tester);
      return c;
    }

    testWidgets('a scan opens the page of the code saved, with no sheet; '
        'back, the scanner scans again', (WidgetTester tester) async {
      final FakeScanners scanners = FakeScanners();
      final ProviderContainer c = await pump(tester, scanners);
      final String id = await _scan(tester, c, scanners, 'LOT-42');
      expect(find.byType(BarcodeResultSheet), findsNothing);

      await _settle(tester);
      expect(_path(c), resultPath(id));
      expect(scanners.scannedAgain, 0, reason: 'paused while the page shows');

      await _back(tester, c);
      expect(_path(c), isNot(resultPath(id)));
      expect(scanners.scannedAgain, 1);
      expect(scanners.result.value, isNull);
      expect(find.byType(BarcodeResultSheet), findsNothing);
      await _end(tester);
    });

    testWidgets('a code History does not keep shows its sheet', (
      WidgetTester tester,
    ) async {
      final FakeScanners scanners = FakeScanners();
      final ProviderContainer c = await pump(tester, scanners);
      final String before = _path(c);
      final Barcode license = Barcode(
        format: BarcodeFormat.pdf417,
        bytes: Uint8List(0),
        position: qr('').position,
        text:
            '@\n\x1e\rANSI 636014080102DL00410288ZC03290015DLDAQD1234562\n'
            'DCSPUBLIC\nDDEN\nDACJOHN\nDDFN\nDADQUINCY\nDDGN\nDCAC\n'
            'DCBNONE\nDCDNONE\nDBD08312013\nDBB08311977\nDBA08312020\n'
            'DBC1\nDAU069 IN\nDAG123 MAIN STREET\nDAIANYTOWN\nDAJCA\n'
            'DAK902230000  \nDCGUSA\r',
      );
      await tester.runAsync(() async => scanners.template!.check!(license));
      scanners.result.value = license;
      await _settle(tester);

      expect(find.byType(BarcodeResultSheet), findsOneWidget);
      expect(_path(c), before);
      await _end(tester);
    });
  });

  testWidgets('check-in keeps its own answer with Next', (
    WidgetTester tester,
  ) async {
    final FakeScanners scanners = FakeScanners();
    final ProviderContainer c = await pumpApp(tester, scanners: scanners);
    final String list = (await tester.runAsync(() async {
      final HistoryRepository history = c.read(historyProvider);
      final String id = (await history.addFolder('Guests')).id;
      await history.add(
        NewCode(
          origin: CodeOrigin.camera,
          format: 'qrCode',
          payload: 'TKT-0042',
          title: 'Anna Petrosyan',
          folderId: id,
        ),
      );
      return id;
    }))!;
    c.read(checkInListProvider.notifier).choose(list);
    c.read(scanModeProvider.notifier).choose(ScanMode.checkIn);
    await _settle(tester);

    final ScanVerdict verdict = (await tester.runAsync<ScanVerdict?>(
      () async => scanners.template!.check!(qr('TKT-0042')),
    ))!;
    expect(verdict.data, isA<CheckInShown>());
    scanners
      ..verdict = verdict
      ..result.value = qr('TKT-0042');
    await tester.pump();

    expect(find.byType(CheckInSheet), findsOneWidget);
    expect(find.byType(BarcodeResultSheet), findsNothing);
    expect(find.text('Open'), findsNothing);
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(scanners.scannedAgain, 1);
    await _end(tester);
  });
}
