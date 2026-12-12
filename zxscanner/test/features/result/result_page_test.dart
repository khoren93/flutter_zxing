import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/data/scanned.dart';
import 'package:zxscanner/features/result/result_view.dart';

import '../../support/app.dart';
import '../../support/fake_system_actions.dart';
import 'support.dart';

/// Keeps [barcode] in History as a scan from the camera.
Future<CodeRow> _keep(
  WidgetTester tester,
  ProviderContainer container,
  Barcode barcode, {
  String? folderId,
  String? note,
}) {
  final NewCode scanned = scannedCode(
    barcode,
    CodeOrigin.camera,
    folderId: folderId,
  )!;
  return _db(
    tester,
    () => container
        .read(historyProvider)
        .add(
          NewCode(
            origin: scanned.origin,
            format: scanned.format,
            payload: scanned.payload,
            bytes: scanned.bytes,
            kind: scanned.kind,
            title: scanned.title,
            folderId: scanned.folderId,
            note: note,
          ),
        ),
  );
}

/// Runs [work] on the database: drift needs real time, not the test's.
Future<T> _db<T>(WidgetTester tester, Future<T> Function() work) async =>
    (await tester.runAsync(work)) as T;

/// Pumps until [finder] finds something: History's streams answer in real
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

/// Opens [path] and waits for [shown].
Future<void> _open(
  WidgetTester tester,
  ProviderContainer container,
  String path,
  Finder shown,
) async {
  container.read(routerProvider).go(path);
  await _waitFor(tester, shown);
}

void main() {
  testWidgets('a code from History with its note, folder and tags', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester);
    final HistoryRepository history = container.read(historyProvider);
    final FolderRow folder = await _db(
      tester,
      () => history.addFolder('Groceries'),
    );
    final CodeRow row = await _keep(
      tester,
      container,
      code('https://example.com/menu'),
      folderId: folder.id,
      note: 'Lunch place',
    );
    await _db(tester, () async {
      final TagRow tag = await history.tag('food');
      await history.setTags(row.id, <String>{tag.id});
    });

    await _open(
      tester,
      container,
      resultPath(row.id),
      find.text('food', skipOffstage: false),
    );

    expect(find.text('example.com'), findsOneWidget);
    expect(find.text('SCANNED'), findsOneWidget);
    expect(find.text('Lunch place', skipOffstage: false), findsOneWidget);
    expect(find.text('Groceries', skipOffstage: false), findsOneWidget);
    expect(find.text('food', skipOffstage: false), findsOneWidget);
    expect(find.text('Camera', skipOffstage: false), findsOneWidget);
  });

  testWidgets('the place of a scan opens in the maps', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions();
    final ProviderContainer container = await pumpApp(tester, system: system);
    final CodeRow row = await _keep(tester, container, code('LOT-42'));
    await _db(
      tester,
      () => container
          .read(historyProvider)
          .edit(
            row.id,
            latitude: const Value<double?>(40.1772),
            longitude: const Value<double?>(44.5035),
          ),
    );
    final Finder place = find.text(
      '40.1772° N, 44.5035° E',
      skipOffstage: false,
    );
    await _open(tester, container, resultPath(row.id), place);

    expect(find.text('Where it was scanned', skipOffstage: false), findsOne);
    await tester.ensureVisible(place);
    await tester.pumpAndSettle();
    await tester.tap(place);
    await tester.pumpAndSettle();
    // Android hands a geo: link to the map app; Apple Maps and
    // OpenStreetMap elsewhere (result_card_test).
    expect(system.opened.single.toString(), 'geo:40.1772,44.5035');
  });

  testWidgets('a code without a place shows none', (WidgetTester tester) async {
    final ProviderContainer container = await pumpApp(tester);
    final CodeRow row = await _keep(tester, container, code('LOT-42'));
    await _open(
      tester,
      container,
      resultPath(row.id),
      find.text('Camera', skipOffstage: false),
    );
    expect(
      find.text('Where it was scanned', skipOffstage: false),
      findsNothing,
    );
  });

  testWidgets('the star keeps the code as a favourite', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester);
    final CodeRow row = await _keep(tester, container, code('Hello'));
    await _open(
      tester,
      container,
      resultPath(row.id),
      find.bySemanticsLabel('Add to favourites'),
    );

    await tester.tap(find.bySemanticsLabel('Add to favourites'));
    await _waitFor(tester, find.bySemanticsLabel('Remove from favourites'));

    final CodeRow? after = await _db(
      tester,
      () => container.read(historyProvider).byId(row.id),
    );
    expect(after!.favourite, isTrue);
    expect(find.bySemanticsLabel('Remove from favourites'), findsOneWidget);
  });

  testWidgets('a one-time password from History has no secret to show', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester);
    final CodeRow row = await _keep(
      tester,
      container,
      code(
        'otpauth://totp/Example:ann@example.com?secret=JBSWY3DPEHPK3PXP'
        '&issuer=Example',
      ),
    );
    expect(row.payload, isEmpty);
    await _open(
      tester,
      container,
      resultPath(row.id),
      find.textContaining('never its secret'),
    );

    expect(find.textContaining('never its secret'), findsOneWidget);
    expect(find.text('Add to authenticator'), findsNothing);
    expect(find.textContaining('JBSW'), findsNothing);
  });

  testWidgets('technical details open by their route', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester);
    final CodeRow row = await _keep(tester, container, code('Hello'));
    await _open(
      tester,
      container,
      resultPath(row.id),
      find.text('Technical details'),
    );

    final Finder details = find.text('Technical details');
    await tester.ensureVisible(details);
    await tester.pumpAndSettle();
    await tester.tap(details);
    await _waitFor(tester, find.byType(ResultDetailsView));

    expect(find.byType(ResultDetailsView), findsOneWidget);
    // Kept without what the engine told, as by an older version.
    expect(
      find.textContaining('were not kept', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('Turned', skipOffstage: false), findsNothing);
  });

  testWidgets('the details of a scan from History, as right after it', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester);
    final Barcode read = Barcode(
      format: BarcodeFormat.qrCode,
      text: 'Part one',
      bytes: Uint8List.fromList('Part one'.codeUnits),
      position: const BarcodePosition(
        topLeft: Offset.zero,
        topRight: Offset(10, 0),
        bottomRight: Offset(10, 10),
        bottomLeft: Offset(0, 10),
      ),
      rotation: 90,
      isMirrored: true,
      isInverted: true,
      version: '3',
      ecLevel: 'Q',
      symbologyIdentifier: ']Q1',
      sequence: const BarcodeSequence(index: 1, size: 3),
    );
    final CodeRow row = await _db(
      tester,
      () => container
          .read(historyProvider)
          .add(scannedCode(read, CodeOrigin.camera)!),
    );
    expect(row.details, isNotNull);
    await _open(
      tester,
      container,
      resultDetailsPath(row.id),
      find.byType(ResultDetailsView),
    );

    Finder text(String t) => find.text(t, skipOffstage: false);
    expect(text('3'), findsOneWidget);
    expect(text('Q'), findsOneWidget);
    expect(text('90°'), findsOneWidget);
    expect(text('Mirrored'), findsOneWidget);
    expect(text('Yes'), findsOneWidget);
    expect(text('Inverted colours'), findsOneWidget);
    expect(text('Part 2 of 3'), findsOneWidget);
    expect(text(']Q1'), findsOneWidget);
    expect(
      find.textContaining('were not kept', skipOffstage: false),
      findsNothing,
    );
  });

  testWidgets('a deleted code says it is gone', (WidgetTester tester) async {
    final ProviderContainer container = await pumpApp(tester);
    final CodeRow row = await _keep(tester, container, code('Hello'));
    await _open(tester, container, resultPath(row.id), find.text('Hello'));
    expect(find.text('Hello'), findsWidgets);

    await _db(
      tester,
      () => container.read(historyProvider).delete(<String>[row.id]),
    );
    await _waitFor(tester, find.text('This code is no longer in History.'));
    expect(find.text('This code is no longer in History.'), findsOneWidget);
  });

  testWidgets('a batch lists its codes once, with the times scanned', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions();
    final ProviderContainer container = await pumpApp(tester, system: system);
    final FolderRow folder = await _db(
      tester,
      () => container.read(historyProvider).addFolder('Shelf 3'),
    );
    for (final String text in <String>['A-1', 'B-2', 'A-1']) {
      await _keep(tester, container, code(text), folderId: folder.id);
    }
    await _open(tester, container, batchPath(folder.id), find.text('B-2'));

    expect(find.text('Shelf 3'), findsOneWidget);
    expect(find.text('A-1'), findsOneWidget);
    expect(find.text('B-2'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text('Copy all'));
    await tester.pumpAndSettle();
    expect(
      system.copied.single.split('\n'),
      unorderedEquals(<String>['A-1', 'B-2']),
    );

    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tester.tap(find.text('B-2'));
    await _waitFor(tester, find.text('Technical details'));
    expect(find.byType(ResultView), findsOneWidget);
  });

  testWidgets('a code beside the list on a desktop window', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(
      tester,
      size: desktopSize,
    );
    final CodeRow row = await _keep(tester, container, code('Hello\nworld'));
    await _open(
      tester,
      container,
      resultPath(row.id),
      find.text('Technical details'),
    );

    final Offset copy = tester.getTopLeft(find.text('Copy').first);
    final Offset details = tester.getTopLeft(find.text('Technical details'));
    expect(details.dx, greaterThan(copy.dx + 300));
  });

  testWidgets('More deletes the code, goes back and offers Undo', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester);
    final CodeRow row = await _keep(tester, container, code('Hello'));
    unawaited(container.read(routerProvider).push(resultPath(row.id)));
    await _waitFor(tester, find.bySemanticsLabel('More'));

    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    expect(find.text('Note, folder and tags'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await _waitFor(tester, find.text('Undo'));

    expect(
      container.read(routerProvider).state.uri.path,
      isNot(resultPath(row.id)),
    );
    expect(
      await _db(tester, () => container.read(historyProvider).byId(row.id)),
      isNull,
    );
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(
      await _db(tester, () => container.read(historyProvider).byId(row.id)),
      isNotNull,
    );
    await tester.pump(const Duration(seconds: 6));
  });
}
