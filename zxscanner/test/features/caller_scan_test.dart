import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/platform/scan_caller.dart';

import '../support/app.dart';
import '../support/codes.dart';
import '../support/fake_scan_caller.dart';
import '../support/fake_scanners.dart';

/// Opens the scanner another app asked for.
Future<ProviderContainer> openForCaller(
  WidgetTester tester, {
  required FakeScanCaller caller,
  FakeScanners? scanners,
  bool onboarded = true,
}) async {
  final ProviderContainer container = await pumpApp(
    tester,
    caller: caller,
    scanners: scanners,
    onboarded: onboarded,
  );
  container.read(routerProvider).go(callerScanPath);
  await tester.pumpAndSettle();
  return container;
}

Future<List<CodeRow>> savedCodes(
  WidgetTester tester,
  ProviderContainer container,
) async {
  final AppDatabase db = container.read(databaseProvider);
  return await tester.runAsync(() => db.select(db.codes).get()) ?? <CodeRow>[];
}

Barcode ean13(String digits) => Barcode(
  format: BarcodeFormat.ean13,
  text: digits,
  bytes: Uint8List.fromList(digits.codeUnits),
  position: const BarcodePosition(
    topLeft: Offset.zero,
    topRight: Offset(10, 0),
    bottomRight: Offset(10, 10),
    bottomLeft: Offset(0, 10),
  ),
  rotation: -90,
);

void main() {
  group('the request', () {
    test('formats come before the mode; unknown names are left out', () {
      expect(
        ScanRequest.fromMap(const <String, Object?>{
          'formats': 'QR_CODE, ean_13,NOPE',
          'mode': 'PRODUCT_MODE',
        }).formats,
        <BarcodeFormat>{BarcodeFormat.qrCode, BarcodeFormat.ean13},
      );
      expect(
        ScanRequest.fromMap(const <String, Object?>{
          'formats': 'NOPE',
          'mode': 'QR_CODE_MODE',
        }).formats,
        <BarcodeFormat>{BarcodeFormat.qrCode},
      );
      expect(
        zxingFormats(mode: 'PRODUCT_MODE'),
        containsAll(<BarcodeFormat>[
          BarcodeFormat.upcA,
          BarcodeFormat.upcE,
          BarcodeFormat.ean8,
          BarcodeFormat.ean13,
        ]),
      );
      expect(
        zxingFormats(mode: 'ONE_D_MODE'),
        containsAll(<BarcodeFormat>[
          BarcodeFormat.ean13,
          BarcodeFormat.code128,
          BarcodeFormat.itf,
          BarcodeFormat.codabar,
        ]),
      );
      expect(zxingFormats(mode: 'NOPE'), isNull);
      expect(zxingFormats(), isNull);
    });

    test('blank and missing extras are none', () {
      final ScanRequest request = ScanRequest.fromMap(const <String, Object?>{
        'prompt': '  ',
        'caller': null,
        'saveHistory': 'yes',
      });
      expect(request.formats, isNull);
      expect(request.prompt, isNull);
      expect(request.caller, isNull);
      expect(request.save, isNull);
    });

    test('a code goes back with the names ZXing gives', () {
      expect(zxingFormatName(BarcodeFormat.qrCode), 'QR_CODE');
      expect(zxingFormatName(BarcodeFormat.ean13), 'EAN_13');
      expect(zxingFormatName(BarcodeFormat.upcA), 'UPC_A');
      expect(zxingFormatName(BarcodeFormat.code128), 'CODE_128');
      expect(zxingFormatName(BarcodeFormat.dataMatrix), 'DATA_MATRIX');
      expect(zxingFormatName(BarcodeFormat.pdf417), 'PDF_417');
      expect(zxingFormatName(BarcodeFormat.dataBarExpanded), 'RSS_EXPANDED');
      expect(zxingFormatName(BarcodeFormat.dxFilmEdge), 'DX_FILM_EDGE');

      final ScanReply reply = ScanReply.of(ean13('4006381333931'));
      expect(reply.toMap(), <String, Object?>{
        'text': '4006381333931',
        'format': 'EAN_13',
        'bytes': Uint8List.fromList('4006381333931'.codeUnits),
        'orientation': 270,
        'ecLevel': null,
      });
    });
  });

  group('the scanner for another app', () {
    testWidgets('the first code goes back, is not saved, and no more go', (
      WidgetTester tester,
    ) async {
      final FakeScanCaller caller = FakeScanCaller(
        waiting: const ScanRequest(caller: 'Notes', prompt: 'Scan the label'),
      );
      final FakeScanners scanners = FakeScanners();
      final ProviderContainer container = await openForCaller(
        tester,
        caller: caller,
        scanners: scanners,
      );
      final ScannerTemplate template = scanners.template!;
      expect(template.mode, ScannerMode.single);
      expect(template.title, 'Scan for Notes');
      expect(template.hint, 'Scan the label');
      expect(template.showResult, isFalse);
      expect(template.photoButton, isFalse);

      await tester.runAsync(() async {
        await template.check!(qr('https://pub.dev'));
        await template.check!(qr('LOT-42'));
      });
      await tester.pumpAndSettle();

      expect(
        caller.replies.map((ScanReply r) => (r.text, r.format)),
        <(String, String)>[('https://pub.dev', 'QR_CODE')],
      );
      expect(await savedCodes(tester, container), isEmpty);
      template.onClose!();
      expect(caller.cancels, 0, reason: 'already answered');
    });

    testWidgets('a code is kept in History when the app asks', (
      WidgetTester tester,
    ) async {
      final FakeScanCaller caller = FakeScanCaller(
        waiting: const ScanRequest(save: true),
      );
      final FakeScanners scanners = FakeScanners();
      final ProviderContainer container = await openForCaller(
        tester,
        caller: caller,
        scanners: scanners,
      );
      expect(scanners.template!.title, 'Scan for another app');

      await tester.runAsync(() async {
        await scanners.template!.check!(qr('LOT-42'));
      });
      await tester.pumpAndSettle();

      expect(caller.replies.single.text, 'LOT-42');
      expect(
        (await savedCodes(tester, container)).map((CodeRow c) => c.payload),
        <String>['LOT-42'],
      );
    });

    testWidgets('it reads the kinds the app asks for, else the settings', (
      WidgetTester tester,
    ) async {
      final FakeScanners scanners = FakeScanners();
      await openForCaller(
        tester,
        caller: FakeScanCaller(
          waiting: ScanRequest(formats: zxingFormats(formats: 'EAN_13')),
        ),
        scanners: scanners,
      );
      expect(scanners.controller!.formats, <BarcodeFormat>{
        BarcodeFormat.ean13,
      });
    });

    testWidgets('Close tells the app nothing was scanned', (
      WidgetTester tester,
    ) async {
      final FakeScanCaller caller = FakeScanCaller(
        waiting: const ScanRequest(),
      );
      final FakeScanners scanners = FakeScanners();
      await openForCaller(tester, caller: caller, scanners: scanners);

      scanners.template!.onClose!();
      scanners.template!.onClose!();
      expect(caller.cancels, 1);
      expect(caller.replies, isEmpty);
    });

    testWidgets('it does not wait for onboarding', (WidgetTester tester) async {
      final FakeScanners scanners = FakeScanners();
      final ProviderContainer container = await openForCaller(
        tester,
        caller: FakeScanCaller(waiting: const ScanRequest()),
        scanners: scanners,
        onboarded: false,
      );
      expect(container.read(routerProvider).state.uri.path, callerScanPath);
      expect(find.text('camera preview'), findsOneWidget);
    });

    testWidgets('with no app waiting it is the usual Scan', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await openForCaller(
        tester,
        caller: FakeScanCaller(),
      );
      expect(
        container.read(routerProvider).state.uri.path,
        AppSection.scan.path,
      );
    });
  });
}
