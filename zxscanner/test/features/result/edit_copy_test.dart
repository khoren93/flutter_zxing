import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/data/scanned.dart';
import 'package:zxscanner/features/create/create_draft.dart';
import 'package:zxscanner/features/create/create_form_page.dart';
import 'package:zxscanner/features/create/create_kinds.dart';
import 'package:zxscanner/features/result/batch_page.dart';
import 'package:zxscanner/features/result/result_view.dart';

import '../../support/app.dart';
import '../create/style_test.dart' show endApp;
import 'support.dart';

/// Keeps [barcode] in History as a scan from the camera.
Future<CodeRow> _keep(
  WidgetTester tester,
  ProviderContainer c,
  Barcode barcode, {
  String? folderId,
}) async {
  final NewCode scanned = scannedCode(barcode, CodeOrigin.camera)!;
  return (await tester.runAsync(
    () => c
        .read(historyProvider)
        .add(
          NewCode(
            origin: scanned.origin,
            format: scanned.format,
            payload: scanned.payload,
            bytes: scanned.bytes,
            kind: scanned.kind,
            title: scanned.title,
            folderId: folderId,
          ),
        ),
  ))!;
}

/// Pumps until [finder] finds something: the database answers in real
/// time.
Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  await tester.runAsync(() async {
    for (int i = 0; i < 300 && finder.evaluate().isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await tester.pump();
    }
  });
  await tester.pumpAndSettle();
}

/// Lets the database answer a few times.
Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

final Finder _editCopy = find.bySemanticsLabel(
  'Edit a copy',
  skipOffstage: false,
);

/// Opens the result page of [barcode] kept in History, taps Edit a copy
/// and returns the form's draft once the copy is in it.
Future<CreateDraft> _copy(
  WidgetTester tester,
  Barcode barcode, {
  Size size = phoneSize,
}) async {
  final ProviderContainer c = await pumpApp(tester, size: size);
  final CodeRow row = await _keep(tester, c, barcode);
  c.read(routerProvider).go(resultPath(row.id, fromHistory: true));
  await _waitFor(tester, _editCopy);
  await tester.ensureVisible(_editCopy);
  await tester.pumpAndSettle();
  await tester.tap(_editCopy);
  await _waitFor(tester, find.byType(CreateFormPage));
  await _settle(tester);
  return tester.state<CreateFormPageState>(find.byType(CreateFormPage)).draft;
}

void main() {
  testWidgets('Edit a copy of a Wi‑Fi network', (WidgetTester tester) async {
    final CreateDraft draft = await _copy(
      tester,
      code('WIFI:S:Studio 5G;T:WPA;P:lagoon-guest-24;H:true;;'),
    );
    expect(draft.kind, CreateKind.wifi);
    expect(draft.value('ssid'), 'Studio 5G');
    expect(draft.value('password'), 'lagoon-guest-24');
    expect(draft.value('security'), 'wpa');
    expect(draft.value('hidden'), 'true');
    expect(draft.format, BarcodeFormat.qrCode);
    // The field shows it too.
    expect(find.text('Studio 5G'), findsWidgets);
    await endApp(tester);
  });

  testWidgets('Edit a copy of a link', (WidgetTester tester) async {
    final CreateDraft draft = await _copy(
      tester,
      code('https://example.com/menu', format: BarcodeFormat.dataMatrix),
    );
    expect(draft.kind, CreateKind.link);
    expect(draft.value('linkTo'), 'website');
    expect(draft.value('url'), 'https://example.com/menu');
    expect(draft.format, BarcodeFormat.dataMatrix);
    await endApp(tester);
  });

  testWidgets('Edit a copy of a contact', (WidgetTester tester) async {
    final CreateDraft draft = await _copy(
      tester,
      code(
        'BEGIN:VCARD\nVERSION:3.0\nFN:Lilit Ohanyan\nORG:Lagoon Studio\n'
        'TEL:+37491234567\nEMAIL:lilit@example.com\nEND:VCARD',
      ),
    );
    expect(draft.kind, CreateKind.contact);
    expect(draft.value('name'), 'Lilit Ohanyan');
    expect(draft.value('organization'), 'Lagoon Studio');
    expect(draft.value('phones'), '91 234567');
    expect(draft.value('phonesCountry'), 'AM');
    expect(draft.value('emails'), 'lilit@example.com');
    expect(draft.value('cardFormat'), 'vcard');
    await endApp(tester);
  });

  testWidgets('Edit a copy of a product keeps EAN-13', (
    WidgetTester tester,
  ) async {
    final CreateDraft draft = await _copy(
      tester,
      code('4006381333931', format: BarcodeFormat.ean13),
    );
    expect(draft.kind, CreateKind.product);
    expect(draft.value('number'), '4006381333931');
    expect(draft.format, BarcodeFormat.ean13);
    await endApp(tester);
  });

  testWidgets('Edit a copy of a SEPA payment', (WidgetTester tester) async {
    final CreateDraft draft = await _copy(
      tester,
      code(
        'BCD\n002\n1\nSCT\nBHBLDEHHXXX\nRadio Lumen e.V.\n'
        'DE89370400440532013000\nEUR25.00\n\n\nMembership 2027',
      ),
    );
    expect(draft.kind, CreateKind.sepa);
    expect(draft.value('name'), 'Radio Lumen e.V.');
    expect(draft.value('iban'), 'DE89370400440532013000');
    expect(draft.value('bic'), 'BHBLDEHHXXX');
    expect(draft.value('amount'), '25.00');
    expect(draft.value('message'), 'Membership 2027');
    expect(draft.format, BarcodeFormat.qrCode);
    await endApp(tester);
  });

  testWidgets('Edit a copy of what Create cannot make is its text', (
    WidgetTester tester,
  ) async {
    const String pass =
        'M1DESMARAIS/LUC       EABC123 YULFRAAC 0834 326J001A0025 100';
    final CreateDraft draft = await _copy(
      tester,
      code(pass, format: BarcodeFormat.aztec),
      size: desktopSize,
    );
    expect(draft.kind, CreateKind.text);
    expect(draft.value('text'), pass);
    expect(draft.format, BarcodeFormat.aztec);
    await endApp(tester);
  });

  testWidgets('from a result opened over History, the form opens over it '
      'and Create keeps working', (WidgetTester tester) async {
    final ProviderContainer c = await pumpApp(tester);
    final CodeRow row = await _keep(tester, c, code('Hello'));
    c.read(routerProvider).go(AppSection.history.path);
    await tester.pumpAndSettle();
    unawaited(
      c.read(routerProvider).push(resultPath(row.id, fromHistory: true)),
    );
    await _waitFor(tester, _editCopy);
    await tester.ensureVisible(_editCopy);
    await tester.pumpAndSettle();
    await tester.tap(_editCopy);
    await _waitFor(tester, find.byType(CreateFormPage));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(
      tester
          .state<CreateFormPageState>(find.byType(CreateFormPage))
          .draft
          .value('text'),
      'Hello',
    );
    // Over the code's page, in the same tab: Back goes back to it.
    expect(c.read(routerProvider).state.uri.path, '/copy/text');
    c.read(routerProvider).pop();
    await _settle(tester);
    expect(find.byType(CreateFormPage), findsNothing);
    expect(find.byType(ResultView), findsOneWidget);
    expect(c.read(routerProvider).state.uri.path, '/result/${row.id}');
    // Away and back: Create still opens its form.
    c.read(routerProvider).go(AppSection.scan.path);
    await _settle(tester);
    c.read(routerProvider).go(createFormPath(CreateKind.wifi.name));
    await _waitFor(tester, find.byType(CreateFormPage));
    expect(tester.takeException(), isNull);
    expect(
      tester.state<CreateFormPageState>(find.byType(CreateFormPage)).draft.kind,
      CreateKind.wifi,
    );
    await endApp(tester);
  });

  testWidgets('More formats… of a copy over History opens over it', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(
      tester,
      size: const Size(390, 1400),
    );
    final CodeRow row = await _keep(tester, c, code('Hello'));
    final GoRouter router = c.read(routerProvider)..go(AppSection.history.path);
    await tester.pumpAndSettle();
    unawaited(router.push(resultPath(row.id, fromHistory: true)));
    await _waitFor(tester, _editCopy);
    await tester.ensureVisible(_editCopy);
    await tester.pumpAndSettle();
    await tester.tap(_editCopy);
    await _waitFor(tester, find.byType(CreateFormPage));
    await _settle(tester);
    final Finder menu = find.bySemanticsLabel('Format');
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    final Finder more = find.bySemanticsLabel('More formats…');
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more, warnIfMissed: false);
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(router.state.uri.path, '/copy/anyFormat');
    final CreateFormPageState form = tester.state<CreateFormPageState>(
      find.byType(CreateFormPage),
    );
    expect(form.draft.kind, CreateKind.anyFormat);
    expect(form.draft.value('data'), 'Hello');
    router.pop();
    await _settle(tester);
    expect(router.state.uri.path, '/copy/text');
    await endApp(tester);
  });

  testWidgets('the copy is a new code; the scanned one stays', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    final CodeRow row = await _keep(tester, c, code('Hello'));
    c.read(routerProvider).go(resultPath(row.id));
    await _waitFor(tester, _editCopy);
    await tester.tap(_editCopy);
    await _waitFor(tester, find.byType(CreateFormPage));
    await _settle(tester);
    expect(
      tester.state<CreateFormPageState>(find.byType(CreateFormPage)).editing,
      isFalse,
    );

    await tester.tap(find.bySemanticsLabel('Save to My codes'));
    await _settle(tester);
    final List<CodeRow> rows = (await tester.runAsync(() {
      final AppDatabase db = c.read(databaseProvider);
      return db.select(db.codes).get();
    }))!;
    expect(rows, hasLength(2));
    final CodeRow kept = rows.singleWhere((CodeRow r) => r.id == row.id);
    expect(kept.origin, CodeOrigin.camera);
    expect(kept.payload, 'Hello');
    expect(kept.updatedAt, row.updatedAt);
    expect(
      rows.singleWhere((CodeRow r) => r.id != row.id).origin,
      CodeOrigin.created,
    );
    await endApp(tester);
  });

  group('Share', () {
    Finder shareChip() => find.descendant(
      of: find.byType(ResultView),
      matching: find.byWidgetPredicate(
        (Widget w) => w is ResultChip && w.label == 'Share',
        description: 'the Share chip',
      ),
      skipOffstage: false,
    );

    for (final (String name, Size size) in <(String, Size)>[
      ('a phone', phoneSize),
      ('a computer, in two columns', desktopSize),
      ('a phone on its side', const Size(844, 390)),
    ]) {
      testWidgets('is only at the top of the page on $name', (
        WidgetTester tester,
      ) async {
        final ProviderContainer c = await pumpApp(tester, size: size);
        for (final String text in <String>[
          'https://example.com/menu',
          'WIFI:S:Studio 5G;T:WPA;P:lagoon-guest-24;;',
          'Hello',
        ]) {
          final CodeRow row = await _keep(tester, c, code(text));
          c.read(routerProvider).go(resultPath(row.id, fromHistory: true));
          await _waitFor(tester, _editCopy);
          expect(find.bySemanticsLabel('Share'), findsOneWidget, reason: text);
          expect(shareChip(), findsNothing, reason: text);
        }
        await endApp(tester);
      });
    }

    testWidgets('stays on a batch, which has none at the top', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await pumpApp(tester);
      final FolderRow folder = (await tester.runAsync(
        () => c.read(historyProvider).addFolder('Shelf A', batch: true),
      ))!;
      await _keep(tester, c, code('A-1'), folderId: folder.id);
      unawaited(c.read(routerProvider).push(batchPath(folder.id)));
      await _settle(tester);
      expect(find.byType(BatchPage), findsOneWidget);
      // The chip is the only Share.
      expect(find.bySemanticsLabel('Share'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (Widget w) => w is ResultChip && w.label == 'Share',
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      await endApp(tester);
    });
  });
}
