// Renders the five screens of the README over sample codes, the scanner over
// a drawn camera scene, into SHOTS. Skipped unless SHOTS names a folder:
//
//   SHOTS=/tmp/shots flutter test test_screens/readme_shots_test.dart
//
// `make readme-shots` writes them into build/readme/; the site renders them
// from ZXScanner's release (.github/workflows/pages.yml).

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
// The library's test camera, as its own screenshots use it.
// ignore: implementation_imports
import 'package:flutter_zxing/src/scanning/camera/camera_source.dart';
// ignore: implementation_imports
import 'package:flutter_zxing/src/scanning/frame_geometry.dart';
// ignore: implementation_imports
import 'package:flutter_zxing/src/scanning/scanner_controller.dart'
    show ScannerControllerDebug;
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/app.dart';
import 'package:zxscanner/app/preferences.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/library.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/create/code_design.dart';
import 'package:zxscanner/features/create/create_data.dart';
import 'package:zxscanner/features/create/create_kinds.dart';
import 'package:zxscanner/platform/capabilities.dart';
import 'package:zxscanner/platform/location.dart';
import 'package:zxscanner/platform/permissions.dart';

import '../../test/scanning/fake_camera.dart';
import '../test/support/fake_capabilities.dart';
import '../test/support/fake_location.dart';
import '../test/support/fake_permissions.dart';

final String? _out = Platform.environment['SHOTS'];
const Size _phone = Size(390, 844);
const String _wifi = 'WIFI:T:WPA;S:Lumen Guest;P:espresso-2026;;';

Future<void> _loadFonts() async {
  for (final (String family, String file) in <(String, String)>[
    ('Sora', 'Sora.ttf'),
    ('Instrument Sans', 'InstrumentSans.ttf'),
    ('JetBrains Mono', 'JetBrainsMono.ttf'),
  ]) {
    final FontLoader loader = FontLoader(family)
      ..addFont(
        Future<ByteData>.value(
          ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync()),
        ),
      );
    await loader.load();
  }
}

/// History as someone's week: tickets, Wi‑Fi, a contact, products, links.
Future<(AppDatabase, String, String)> _sample() async {
  final DateTime now = DateTime.now();
  final DateTime today = DateTime(now.year, now.month, now.day);
  DateTime at = today;
  final AppDatabase db = AppDatabase(NativeDatabase.memory(), clock: () => at);
  final HistoryRepository h = HistoryRepository(db);
  Future<CodeRow> add(
    DateTime when,
    String payload,
    String title,
    String kind, {
    String format = 'qrCode',
    CodeOrigin origin = CodeOrigin.camera,
    String? note,
    String? design,
  }) {
    at = when;
    return h.add(
      NewCode(
        origin: origin,
        format: format,
        payload: payload,
        kind: kind,
        title: title,
        note: note,
        design: design,
      ),
    );
  }

  final DateTime yesterday = today.subtract(const Duration(days: 1));
  final FolderRow work = await h.addFolder('Work');
  await h.addFolder('Travel');
  await add(
    yesterday.add(const Duration(hours: 7, minutes: 55)),
    'M1OHANYAN/LILIT EABC123 EVNCDGAF 0221',
    'EVN → CDG · 0221',
    'boardingPass',
    format: 'pdf417',
  );
  final CodeRow mine = await add(
    yesterday.add(const Duration(hours: 16, minutes: 2)),
    _wifi,
    'Lumen Guest',
    'wifi',
    origin: CodeOrigin.created,
    design: const SavedDesign(
      kind: CreateKind.wifi,
      values: <String, String>{
        'ssid': 'Lumen Guest',
        'password': 'espresso-2026',
      },
      style: CodeDesign(
        color: Color(0xFF008A6E),
        gradient: (Color(0xFF008A6E), Color(0xFF2457D6)),
        modules: ModuleShape.rounded,
        eyes: FinderShape.rounded,
        logo: LogoDesign(sign: LogoSign.wifi),
        frame: FrameDesign(above: 'Free Wi‑Fi', below: 'Scan to join'),
      ),
    ).encode(),
  );
  final CodeRow lilit = await add(
    yesterday.add(const Duration(hours: 18, minutes: 30)),
    'BEGIN:VCARD\nVERSION:3.0\nFN:Lilit Ohanyan\nORG:Lagoon Studio\n'
        'TEL:+37491234567\nEMAIL:lilit@example.com\nEND:VCARD',
    'Lilit Ohanyan',
    'contact',
    note: 'Product designer · Lagoon Studio',
  );
  await add(
    today.add(const Duration(hours: 9, minutes: 12)),
    '5901234123457',
    '5901234123457',
    'product',
    format: 'ean13',
  );
  await add(
    today.add(const Duration(hours: 11, minutes: 40)),
    'BEGIN:VEVENT\nSUMMARY:Flutter meetup\nDTSTART:20261219T180000\n'
        'LOCATION:Yerevan\nEND:VEVENT',
    'Flutter meetup',
    'event',
  );
  final CodeRow studio = await add(
    today.add(const Duration(hours: 14, minutes: 5)),
    'WIFI:T:WPA;S:Studio 5G;P:secret;;',
    'Studio 5G',
    'wifi',
    note: 'Office guest network',
  );
  final CodeRow pub = await add(
    today.add(const Duration(hours: 14, minutes: 22)),
    'https://pub.dev/packages/flutter_zxing',
    'pub.dev',
    'url',
  );
  await h.edit(pub.id, favourite: true, folderId: Value<String?>(work.id));
  await h.edit(studio.id, folderId: Value<String?>(work.id));
  final TagRow office = await h.tag('office');
  await h.setTags(studio.id, <String>{office.id});
  await h.setTags(lilit.id, <String>{office.id});
  await LibraryRepository(db).addMyCode(mine.id);
  return (db, studio.id, mine.id);
}

/// A camera scene: a dim room with warm light, and a card with a code.
Widget _scene(Rect paper, double degrees, Widget code) => Stack(
  fit: StackFit.expand,
  children: <Widget>[
    const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFF4A4D52),
            Color(0xFF2C2F35),
            Color(0xFF1D1F24),
          ],
        ),
      ),
    ),
    for (final (Alignment at, Color color) in const <(Alignment, Color)>[
      (Alignment(-0.64, -0.56), Color(0x8CD6AA78)),
      (Alignment(0.7, -0.76), Color(0x73789AAA)),
      (Alignment(0.4, 0.9), Color(0xB35A463C)),
    ])
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: at,
            radius: 0.7,
            colors: <Color>[color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    Positioned.fromRect(
      rect: paper,
      child: Transform.rotate(
        angle: degrees * math.pi / 180,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Color(0xFFF7F5F0),
            borderRadius: BorderRadius.all(Radius.circular(8)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Color(0x59000000),
                blurRadius: 40,
                offset: Offset(0, 18),
              ),
            ],
          ),
          child: Center(child: code),
        ),
      ),
    ),
  ],
);

/// The corners of a [code]-sized symbol in the middle of [paper], turned
/// like the paper.
BarcodePosition _corners(Rect paper, Size code, double degrees) {
  final Offset c = paper.center;
  final double a = degrees * math.pi / 180;
  Offset at(double x, double y) =>
      c +
      Offset(
        x * math.cos(a) - y * math.sin(a),
        x * math.sin(a) + y * math.cos(a),
      );
  final double w = code.width / 2;
  final double h = code.height / 2;
  return BarcodePosition(
    topLeft: at(-w, -h),
    topRight: at(w, -h),
    bottomRight: at(w, h),
    bottomLeft: at(-w, h),
  );
}

/// Lets the database and the engine answer, then the frames settle.
Future<void> _settle(WidgetTester tester, {int rounds = 8}) async {
  for (int i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    await warmUpBarcodeEngine();
  });
  tearDown(() => ScannerControllerDebug.cameraFactory = null);

  Future<ProviderContainer> app(
    WidgetTester tester,
    AppDatabase db, {
    required ThemeMode mode,
  }) async {
    tester.view
      ..physicalSize = _phone * 2
      ..devicePixelRatio = 2
      ..padding = const FakeViewPadding(top: 94, bottom: 68)
      ..viewPadding = const FakeViewPadding(top: 94, bottom: 68);
    addTearDown(tester.view.reset);
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        databaseProvider.overrideWithValue(db),
        capabilitiesProvider.overrideWithValue(FakeCapabilities()),
        locationProvider.overrideWithValue(
          FakeLocation()..allowed = LocationAccess.denied,
        ),
        permissionsProvider.overrideWithValue(FakePermissions()),
      ],
    );
    addTearDown(container.dispose);
    container.read(themeModeProvider.notifier).choose(mode);
    container.read(languageProvider.notifier).choose(AppLanguage.en);
    container.read(onboardedProvider.notifier).finish();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ZxScannerApp(),
      ),
    );
    return container;
  }

  Future<void> save(WidgetTester tester, String name) => expectLater(
    find.byType(ZxScannerApp),
    matchesGoldenFile(Uri.file('$_out/$name.png')),
  );

  Future<void> shot(
    WidgetTester tester,
    String name,
    String location, {
    ThemeMode mode = ThemeMode.light,
  }) async {
    final (AppDatabase db, String _, String _) = (await tester.runAsync(
      _sample,
    ))!;
    addTearDown(db.close);
    final ProviderContainer c = await app(tester, db, mode: mode);
    c.read(routerProvider).go(location);
    await _settle(tester);
    await save(tester, name);
    await tester.pumpWidget(const SizedBox());
    await _settle(tester, rounds: 2);
  }

  testWidgets('scan', (WidgetTester tester) async {
    const Rect paper = Rect.fromLTWH(104, 158, 182, 182);
    const double degrees = 6;
    final FakeCamera camera = FakeCamera(
      transform: const FrameTransform(_phone),
      capabilities: const CameraCapabilities(
        hasTorch: true,
        maxZoom: 6,
        hasOtherFacing: true,
      ),
      preview: SizedBox.fromSize(
        size: _phone,
        child: _scene(
          paper,
          degrees,
          const BarcodeView(_wifi, width: 150, height: 150),
        ),
      ),
    );
    ScannerControllerDebug.cameraFactory = () => camera;
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await app(tester, db, mode: ThemeMode.dark);
    await _settle(tester);
    camera.push(<Barcode>[
      Barcode(
        format: BarcodeFormat.qrCode,
        text: _wifi,
        bytes: Uint8List.fromList(utf8.encode(_wifi)),
        position: _corners(paper, const Size(122, 122), degrees),
        symbologyIdentifier: ']Q1',
      ),
    ]);
    await _settle(tester);
    await save(tester, 'scan');
    await tester.pumpWidget(const SizedBox());
    await _settle(tester, rounds: 2);
  }, skip: _out == null);

  testWidgets('result', (WidgetTester tester) async {
    final (AppDatabase db, String studio, String _) = (await tester.runAsync(
      _sample,
    ))!;
    addTearDown(db.close);
    final ProviderContainer c = await app(tester, db, mode: ThemeMode.light);
    c.read(routerProvider).go(resultPath(studio, fromHistory: true));
    await _settle(tester);
    await save(tester, 'result');
    await tester.pumpWidget(const SizedBox());
    await _settle(tester, rounds: 2);
  }, skip: _out == null);

  testWidgets('history', (WidgetTester tester) async {
    await shot(tester, 'history', AppSection.history.path);
  }, skip: _out == null);

  testWidgets('create', (WidgetTester tester) async {
    await shot(tester, 'create', AppSection.create.path);
  }, skip: _out == null);

  testWidgets('my code', (WidgetTester tester) async {
    final (AppDatabase db, String _, String mine) = (await tester.runAsync(
      _sample,
    ))!;
    addTearDown(db.close);
    final ProviderContainer c = await app(tester, db, mode: ThemeMode.dark);
    c.read(routerProvider).go(myCodePath(mine));
    await _settle(tester);
    await save(tester, 'my-code');
    await tester.pumpWidget(const SizedBox());
    await _settle(tester, rounds: 2);
  }, skip: _out == null);
}
