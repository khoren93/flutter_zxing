import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/app/shell.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/scan/scan_mode.dart';
import 'package:zxscanner/features/scan/webcam_session.dart';
import 'package:zxscanner/features/settings/privacy.dart';
import 'package:zxscanner/platform/location.dart';
import 'package:zxscanner/ui/tokens.dart';

import '../support/app.dart';
import '../support/codes.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_location.dart';
import '../support/fake_scanners.dart';

String path(ProviderContainer container) =>
    container.read(routerProvider).state.uri.path;

void main() {
  group('camera', () {
    testWidgets('is the library scanner in the app look, Settings at the top '
        'left', (WidgetTester tester) async {
      final FakeScanners scanners = FakeScanners();
      await pumpApp(tester, scanners: scanners);

      final ScannerTemplate template = scanners.template!;
      expect(template.mode, ScannerMode.single);
      expect(template.photoButton, isTrue);
      expect(template.zoomButtons, isTrue);
      expect(template.switchCameraButton, isTrue);
      expect(template.torchButton, isTrue);
      expect(template.closeButton, isFalse, reason: 'a tab, not a page');
      expect(template.theme.accent, lockColor);
      expect(template.theme.brightness, Brightness.dark);
      expect(template.theme.fontFamily, 'Instrument Sans');

      final Offset settings = tester.getTopLeft(find.byType(SettingsButton));
      expect(settings, const Offset(20, 12));
    });

    testWidgets('a denied camera opens the system settings where there are '
        'some', (WidgetTester tester) async {
      final FakeCapabilities capabilities = FakeCapabilities();
      final FakeScanners scanners = FakeScanners();
      await pumpApp(tester, capabilities: capabilities, scanners: scanners);

      scanners.template!.onOpenSettings!();
      expect(capabilities.cameraSettingsOpened, 1);
    });

    testWidgets('without a settings page, the scanner offers none', (
      WidgetTester tester,
    ) async {
      final FakeScanners scanners = FakeScanners();
      await pumpApp(
        tester,
        capabilities: FakeCapabilities(canOpenCameraSettings: false),
        scanners: scanners,
      );
      expect(scanners.template!.onOpenSettings, isNull);
    });

    testWidgets('high contrast turns the blur off', (
      WidgetTester tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(highContrast: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final FakeScanners scanners = FakeScanners();
      await pumpApp(tester, scanners: scanners);
      expect(scanners.template!.theme.blur, isFalse);
    });

    testWidgets('the controls sit above the tab bar', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      final BuildContext context = tester.element(find.text('camera preview'));
      // The tab bar: 16 from the edge, 68 high, and 12 of air.
      expect(MediaQuery.viewPaddingOf(context).bottom, 16 + 68 + 12);
    });
  });

  group('modes', () {
    testWidgets('the pill at the top switches to Batch over the same camera', (
      WidgetTester tester,
    ) async {
      final FakeScanners scanners = FakeScanners();
      await pumpApp(tester, scanners: scanners);
      expect(scanners.template!.mode, ScannerMode.single);
      final ScannerController camera = scanners.controller!;

      await tester.tap(find.bySemanticsLabel(RegExp('^Mode')));
      await tester.pumpAndSettle();
      expect(find.text('Single'), findsNWidgets(2), reason: 'pill and list');
      await tester.tap(find.text('Batch'));
      await tester.pumpAndSettle();

      expect(scanners.template!.mode, ScannerMode.collect);
      expect(scanners.template!.onDone, isNotNull);
      expect(scanners.controller, same(camera), reason: 'the camera goes on');
      expect(find.text('Batch'), findsOneWidget);
    });

    testWidgets('Done saves the batch to History as a folder, in the order '
        'read', (WidgetTester tester) async {
      final FakeScanners scanners = FakeScanners();
      final ProviderContainer container = await pumpApp(
        tester,
        scanners: scanners,
      );
      container.read(scanModeProvider.notifier).choose(ScanMode.batch);
      await tester.pumpAndSettle();

      final AppDatabase db = container.read(databaseProvider);
      await tester.runAsync(() async {
        // The list sheet gives the latest first.
        scanners.template!.onDone!(<CollectedBarcode>[
          CollectedBarcode(qr('https://pub.dev'), 1),
          CollectedBarcode(qr('LOT-42'), 3),
        ]);
        while ((await db.select(db.codes).get()).length < 2) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pump();

      final List<CodeRow> codes =
          await tester.runAsync(
            () =>
                (db.select(db.codes)
                      ..orderBy(<OrderClauseGenerator<$CodesTable>>[
                        ($CodesTable t) =>
                            OrderingTerm(expression: t.createdAt),
                      ]))
                    .get(),
          ) ??
          <CodeRow>[];
      expect(codes.map((CodeRow c) => c.payload), <String>[
        'LOT-42',
        'https://pub.dev',
      ]);
      final List<FolderRow> folders =
          await tester.runAsync(() => db.select(db.folders).get()) ??
          <FolderRow>[];
      expect(folders.single.name, startsWith('Batch, '));
      expect(
        codes.every((CodeRow c) => c.folderId == folders.single.id),
        isTrue,
      );
      // The batch opens as one result.
      expect(
        container.read(routerProvider).state.uri.path,
        batchPath(folders.single.id),
      );
      await tester.pumpWidget(const SizedBox());
      for (int i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
    });
  });

  group('the place of a scan', () {
    testWidgets('refused since, Save the place goes off and says so', (
      WidgetTester tester,
    ) async {
      final FakeScanners scanners = FakeScanners();
      final FakeLocation location = FakeLocation(const Place(40.18, 44.51))
        ..allowed = LocationAccess.deniedForever;
      final ProviderContainer container = await pumpApp(
        tester,
        scanners: scanners,
        location: location,
      );
      container.read(privacyProvider.notifier).setPlace(true);
      await tester.pumpAndSettle();

      final AppDatabase db = container.read(databaseProvider);
      await tester.runAsync(() async {
        await scanners.template!.check!(qr('LOT-42'));
        while (container.read(privacyProvider).place) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.text(
          'Save the place is off: ZXScanner may no longer use your location',
        ),
        findsOneWidget,
      );
      expect(location.questions, 0, reason: 'a scan never asks');
      final List<CodeRow> codes =
          await tester.runAsync(() => db.select(db.codes).get()) ?? <CodeRow>[];
      expect(codes.single.latitude, isNull);

      await tester.tap(find.text('Open Settings'));
      await tester.pump();
      expect(location.settingsOpened, <LocationAccess>[
        LocationAccess.deniedForever,
      ]);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpWidget(const SizedBox());
      for (int i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
    });

    testWidgets('a batch gets the place with its codes', (
      WidgetTester tester,
    ) async {
      final FakeScanners scanners = FakeScanners();
      final FakeLocation location = FakeLocation(const Place(40.18, 44.51));
      final ProviderContainer container = await pumpApp(
        tester,
        scanners: scanners,
        location: location,
      );
      container.read(privacyProvider.notifier).setPlace(true);
      container.read(scanModeProvider.notifier).choose(ScanMode.batch);
      await tester.pumpAndSettle();

      final AppDatabase db = container.read(databaseProvider);
      final List<CodeRow> codes =
          await tester.runAsync(() async {
            scanners.template!.onDone!(<CollectedBarcode>[
              CollectedBarcode(qr('https://pub.dev'), 1),
              CollectedBarcode(qr('LOT-42'), 3),
            ]);
            while (true) {
              final List<CodeRow> rows = await db.select(db.codes).get();
              if (rows.length == 2 &&
                  rows.every((CodeRow c) => c.latitude != null)) {
                return rows;
              }
              await Future<void>.delayed(const Duration(milliseconds: 10));
            }
          }) ??
          <CodeRow>[];
      expect(
        codes.map((CodeRow c) => (c.latitude, c.longitude)).toSet(),
        <(double?, double?)>{(40.18, 44.51)},
      );
      expect(location.asked, 1);
      await tester.pumpWidget(const SizedBox());
      for (int i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
    });
  });

  group('webcam', () {
    Future<ProviderContainer> openWebcam(
      WidgetTester tester, {
      FakeScanners? scanners,
      Size size = desktopSize,
    }) async {
      final ProviderContainer container = await pumpApp(
        tester,
        size: size,
        capabilities: FakeCapabilities(startsOnCamera: false),
        scanners: scanners,
      );
      await tester.tap(find.text('Scan with the webcam'));
      await tester.pumpAndSettle();
      expect(path(container), webcamPath);
      return container;
    }

    testWidgets('opens from Scan and goes back with Escape or Back', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await openWebcam(tester);
      expect(find.text('Webcam'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(path(container), AppSection.scan.path);

      await tester.tap(find.text('Scan with the webcam'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(path(container), AppSection.scan.path);
    });

    testWidgets('scans on and on; every code goes into the session', (
      WidgetTester tester,
    ) async {
      final FakeScanners scanners = FakeScanners();
      final ProviderContainer container = await openWebcam(
        tester,
        scanners: scanners,
      );
      final ScannerTemplate template = scanners.template!;
      expect(template.mode, ScannerMode.continuous);
      expect(
        find.text('Hold a code up to the camera: it shows here.'),
        findsOneWidget,
      );

      final ScanVerdict verdict = (await template.check!(
        qr('https://pub.dev'),
      ))!;
      expect(verdict.kind, ScanVerdictKind.accept);
      expect(verdict.title, 'pub.dev');
      expect(verdict.message, 'Added');
      await template.check!(qr('LOT-42'));
      await template.check!(qr('https://pub.dev'));
      await tester.pumpAndSettle();

      final List<SessionCode> session = container.read(webcamSessionProvider);
      expect(
        session.map((SessionCode c) => (c.barcode.text, c.count)),
        <(String, int)>[('https://pub.dev', 2), ('LOT-42', 1)],
      );
      expect(find.text('pub.dev'), findsOneWidget);
      expect(find.text('×2'), findsOneWidget);
      expect(find.textContaining('Link · QR Code · '), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Clear the session'));
      await tester.pumpAndSettle();
      expect(container.read(webcamSessionProvider), isEmpty);
    });

    testWidgets('the camera picker names every camera and switches', (
      WidgetTester tester,
    ) async {
      final FakeScanners scanners = FakeScanners(
        cameraList: const <ScannerCamera>[
          ScannerCamera('built-in', name: 'FaceTime HD Camera'),
          ScannerCamera('front', facing: CameraFacing.front),
          ScannerCamera('usb'),
        ],
      );
      await openWebcam(tester, scanners: scanners);

      await tester.tap(find.bySemanticsLabel(RegExp('^Camera')));
      await tester.pumpAndSettle();
      expect(find.text('FaceTime HD Camera'), findsOneWidget);
      expect(find.text('Front camera'), findsOneWidget);
      expect(find.text('Camera 3'), findsOneWidget);

      await tester.tap(find.text('Camera 3'));
      await tester.pumpAndSettle();
      expect(scanners.controller!.cameraId, 'usb');
    });

    testWidgets('the mirror switch sets the controller', (
      WidgetTester tester,
    ) async {
      final FakeScanners scanners = FakeScanners();
      await openWebcam(tester, scanners: scanners);
      expect(scanners.controller!.mirror, PreviewMirror.auto);

      await tester.tap(find.bySemanticsLabel('Mirror'));
      await tester.pumpAndSettle();
      expect(scanners.controller!.mirror, PreviewMirror.on);
    });

    testWidgets('in a narrow window the session goes under the camera', (
      WidgetTester tester,
    ) async {
      await openWebcam(tester, size: phoneSize);
      final double camera = tester.getCenter(find.text('camera preview')).dy;
      final double session = tester.getCenter(find.text('THIS SESSION')).dy;
      expect(session, greaterThan(camera));
    });
  });
}
