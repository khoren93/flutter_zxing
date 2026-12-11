import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/import/import_models.dart';
import 'package:zxscanner/features/import/import_session.dart';

import '../support/app.dart';
import '../support/codes.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_import.dart';

void main() {
  Future<ProviderContainer> desktop(
    WidgetTester tester,
    FakeScreenArea area, {
    bool screen = true,
  }) => pumpApp(
    tester,
    size: desktopSize,
    capabilities: FakeCapabilities(
      startsOnCamera: false,
      canScanScreenArea: screen,
    ),
    screenArea: area,
    readers: FakeCodeReaders(
      images: <String, List<Barcode>>{
        'area': <Barcode>[qr('https://pub.dev')],
      },
    ),
  );

  Future<void> untilRead(WidgetTester tester, ProviderContainer c) =>
      tester.runAsync(() async {
        while (c.read(importSessionProvider).phase != ImportPhase.done) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });

  testWidgets('Screen area reads the selected area into History', (
    WidgetTester tester,
  ) async {
    final FakeScreenArea area = FakeScreenArea(
      next: Uint8List.fromList(utf8.encode('area')),
    );
    final ProviderContainer c = await desktop(tester, area);
    await tester.tap(find.text('Screen area'));
    await tester.pump();
    await untilRead(tester, c);
    await tester.pumpAndSettle();
    expect(area.picks, 1);
    expect(c.read(routerProvider).state.uri.path, importPath);
    expect(find.text('pub.dev'), findsOneWidget);
    final List<CodeRow> rows =
        await tester.runAsync(
          () => c
              .read(databaseProvider)
              .select(c.read(databaseProvider).codes)
              .get(),
        ) ??
        <CodeRow>[];
    expect(rows.single.origin, CodeOrigin.screen);
  });

  testWidgets('the shortcut selects an area too; cancelling does nothing', (
    WidgetTester tester,
  ) async {
    final FakeScreenArea area = FakeScreenArea();
    final ProviderContainer c = await desktop(tester, area);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(area.picks, 1);
    expect(c.read(routerProvider).state.uri.path, AppSection.scan.path);
  });

  testWidgets('without a screenshot tool the app says what to install', (
    WidgetTester tester,
  ) async {
    await desktop(tester, FakeScreenArea(available: false));
    await tester.tap(find.text('Screen area'));
    await tester.pumpAndSettle();
    expect(find.textContaining('install a screenshot tool'), findsOneWidget);
  });

  testWidgets('no button where the system cannot select an area', (
    WidgetTester tester,
  ) async {
    await desktop(tester, FakeScreenArea(), screen: false);
    expect(find.text('Screen area'), findsNothing);
  });
}
