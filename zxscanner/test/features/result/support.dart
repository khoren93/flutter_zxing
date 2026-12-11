import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/l10n.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/result/result_code.dart';
import 'package:zxscanner/features/result/result_view.dart';
import 'package:zxscanner/platform/capabilities.dart';
import 'package:zxscanner/platform/system_actions.dart';
import 'package:zxscanner/ui/buttons.dart';
import 'package:zxscanner/ui/theme.dart';

import '../../data/support.dart';
import '../../support/fake_capabilities.dart';
import '../../support/fake_system_actions.dart';

/// A barcode of [text] as the engine reports it.
Barcode code(
  String text, {
  BarcodeFormat format = BarcodeFormat.qrCode,
  BarcodeContentType type = BarcodeContentType.text,
  List<int>? bytes,
  String? version,
  String? ecLevel,
  String aim = '',
}) => Barcode(
  format: format,
  text: text,
  bytes: Uint8List.fromList(bytes ?? utf8.encode(text)),
  contentType: type,
  version: version,
  ecLevel: ecLevel,
  symbologyIdentifier: aim,
  position: const BarcodePosition(
    topLeft: Offset.zero,
    topRight: Offset(10, 0),
    bottomRight: Offset(10, 10),
    bottomLeft: Offset(0, 10),
  ),
);

/// Pumps the result page of [result] in a window of [size] on fakes.
Future<void> pumpResult(
  WidgetTester tester,
  ResultCode result, {
  FakeSystemActions? system,
  Capabilities? capabilities,
  Size size = const Size(390, 844),
  List<Override> overrides = const <Override>[],
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final AppDatabase db = testDatabase();
  addTearDown(db.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        databaseProvider.overrideWithValue(db),
        systemActionsProvider.overrideWithValue(system ?? FakeSystemActions()),
        capabilitiesProvider.overrideWithValue(
          capabilities ?? FakeCapabilities(),
        ),
        ...overrides,
      ],
      child: MaterialApp(
        theme: buildTheme(brightness: Brightness.light),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<Object?>>[
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(body: ResultView(code: result)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The button labelled [label].
Finder button(String label) =>
    find.widgetWithText(ZxButton, label, skipOffstage: false);

/// Taps the button labelled [label], scrolled into view.
Future<void> tapButton(WidgetTester tester, String label) async {
  final Finder found = button(label).first;
  await tester.ensureVisible(found);
  await tester.pumpAndSettle();
  await tester.tap(found);
  await tester.pumpAndSettle();
}
