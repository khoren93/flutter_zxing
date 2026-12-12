import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/shell.dart';
import 'package:zxscanner/data/code_picture.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/scan/scan_behaviour.dart';
import 'package:zxscanner/features/scan/scan_mode.dart';
import 'package:zxscanner/features/settings/privacy.dart';
import 'package:zxscanner/platform/location.dart';
import 'package:zxscanner/platform/scan_sounds.dart';
import 'package:zxscanner/platform/system_actions.dart';
import 'package:zxscanner/ui/controls.dart';
import 'package:zxscanner/ui/dropdown.dart';

import '../data/support.dart';
import '../support/app.dart';
import '../support/codes.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_location.dart';
import '../support/fake_scanners.dart';
import '../support/fake_system_actions.dart';

const String _otp =
    'otpauth://totp/GitHub:anna?secret=JBSWY3DPEHPK3PXP&issuer=GitHub';

/// The switch of the row [label].
Finder _switch(String label) => find.byWidgetPredicate(
  (Widget w) => w is ZxSwitch && w.semanticLabel == label,
);

/// Picks [label] in the dropdown of type [T] of Settings.
Future<void> _pick<T>(WidgetTester tester, String label) async {
  await tester.tap(find.byType(ZxDropdown<T>));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(CompositedTransformFollower),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('a code taken', () {
    late AppDatabase db;
    late FakeSystemActions system;
    late FakeLocation location;
    late ProviderContainer container;

    setUp(() {
      db = testDatabase();
      system = FakeSystemActions();
      location = FakeLocation(const Place(40.18, 44.51));
      container = ProviderContainer.test(
        overrides: <Override>[
          databaseProvider.overrideWithValue(db),
          systemActionsProvider.overrideWithValue(system),
          locationProvider.overrideWithValue(location),
        ],
      );
    });

    tearDown(() => db.close());

    Future<List<String>> saved() async => <String>[
      for (final CodeRow c in await db.select(db.codes).get()) c.kind,
    ];

    Future<void> take(String text) =>
        container.read(scanActionsProvider).taken(qr(text), CodeOrigin.camera);

    test('is saved to History, and by default nothing else', () async {
      await take('https://pub.dev');
      expect(await saved(), <String>['url']);
      expect(system.copied, isEmpty);
      expect(system.opened, isEmpty);
    });

    test('is copied and its web link opened when the settings say', () async {
      container
          .read(scanBehaviourProvider.notifier)
          .update(
            (ScanBehaviour b) =>
                b.copyWith(copy: true, afterScan: AfterScan.openLinks),
          );
      await take('https://pub.dev');
      await take('LOT-42');
      await take('ftp://example.com/file');
      expect(system.copied, <String>[
        'https://pub.dev',
        'LOT-42',
        'ftp://example.com/file',
      ]);
      expect(system.opened, <Uri>[Uri.parse('https://pub.dev')]);
      expect(await saved(), hasLength(3));
    });

    test('holding a secret is saved but never copied', () async {
      container
          .read(scanBehaviourProvider.notifier)
          .update((ScanBehaviour b) => b.copyWith(copy: true));
      await take(_otp);
      expect(await saved(), <String>['otp']);
      expect(system.copied, isEmpty);
    });

    test('gets its place only when Place is on', () async {
      await take('first');
      expect(location.asked, 0);
      container.read(privacyProvider.notifier).setPlace(true);
      await take('second');
      final List<CodeRow> rows = await db.select(db.codes).get();
      expect(
        rows.map((CodeRow c) => (c.latitude, c.longitude)),
        <(double?, double?)>[(null, null), (40.18, 44.51)],
      );
    });

    test('is in History before its place comes', () async {
      container.read(privacyProvider.notifier).setPlace(true);
      location.delay = const Duration(milliseconds: 300);
      final Future<void> taking = take('slow');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final CodeRow before = (await db.select(db.codes).get()).single;
      expect((before.latitude, before.longitude), (null, null));
      await taking;
      final CodeRow after = (await db.select(db.codes).get()).single;
      expect((after.latitude, after.longitude), (40.18, 44.51));
    });

    test('never asks for the location; once refused, Place goes off', () async {
      container.read(privacyProvider.notifier).setPlace(true);
      location.allowed = LocationAccess.deniedForever;
      final List<LocationAccess> heard = <LocationAccess>[];
      await container
          .read(scanActionsProvider)
          .taken(qr('refused'), CodeOrigin.camera, onPlaceOff: heard.add);
      expect(heard, <LocationAccess>[LocationAccess.deniedForever]);
      expect(container.read(privacyProvider).place, isFalse);
      expect(location.questions, 0);
      expect(location.asked, 0);
      final CodeRow row = (await db.select(db.codes).get()).single;
      expect(row.latitude, isNull);
    });

    test('with location services off keeps no place and Place on', () async {
      container.read(privacyProvider.notifier).setPlace(true);
      location.allowed = LocationAccess.serviceOff;
      final List<LocationAccess> heard = <LocationAccess>[];
      await container
          .read(scanActionsProvider)
          .taken(qr('indoors'), CodeOrigin.camera, onPlaceOff: heard.add);
      expect(heard, isEmpty);
      expect(container.read(privacyProvider).place, isTrue);
      expect(location.asked, 0);
      expect((await db.select(db.codes).get()).single.latitude, isNull);
    });

    test('a place that does not come leaves the code without one', () async {
      container.read(privacyProvider.notifier).setPlace(true);
      location.place = null;
      await take('nowhere');
      expect(location.asked, 1);
      expect((await db.select(db.codes).get()).single.latitude, isNull);
    });

    test('a batch gets one place for all its codes', () async {
      container.read(privacyProvider.notifier).setPlace(true);
      final List<CodeRow> rows = await container.read(historyProvider).addAll(
        <NewCode>[
          for (final String p in <String>['a', 'b', 'c'])
            NewCode(origin: CodeOrigin.camera, format: 'qrCode', payload: p),
        ],
      );
      await container.read(scanActionsProvider).place(<String>[
        for (final CodeRow r in rows) r.id,
      ]);
      expect(location.asked, 1);
      expect(<(double?, double?)>[
        for (final CodeRow c in await db.select(db.codes).get())
          (c.latitude, c.longitude),
      ], List<(double?, double?)>.filled(3, (40.18, 44.51)));
    });
  });

  group('the picture of a code taken', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() {
      db = testDatabase();
      container = ProviderContainer.test(
        overrides: <Override>[
          databaseProvider.overrideWithValue(db),
          systemActionsProvider.overrideWithValue(FakeSystemActions()),
          locationProvider.overrideWithValue(FakeLocation()),
        ],
      );
    });

    tearDown(() => db.close());

    /// A QR code with the modules the reader sampled.
    Barcode sampled(String text) {
      final Barcode b = qr(text);
      return Barcode(
        format: b.format,
        text: b.text,
        bytes: b.bytes,
        position: b.position,
        symbol: BarcodeSymbol(
          format: BarcodeFormat.qrCode,
          width: 21,
          height: 21,
          modules: Uint8List.fromList(<int>[
            for (int i = 0; i < 21 * 21; i++)
              if (i.isEven) 1 else 0,
          ]),
        ),
      );
    }

    Future<List<Uint8List?>> pictures() async => <Uint8List?>[
      for (final CodeRow c in await db.select(db.codes).get()) c.picture,
    ];

    test('is kept while Pictures of the codes is on', () async {
      await container
          .read(scanActionsProvider)
          .taken(sampled('https://pub.dev'), CodeOrigin.camera);
      final Uint8List picture = (await pictures()).single!;
      expect(keptSymbol(picture, BarcodeFormat.qrCode)?.width, 21);
    });

    test('a product barcode keeps none: it is drawn again exactly', () async {
      final Barcode ean = Barcode(
        format: BarcodeFormat.ean13,
        text: '5901234123457',
        bytes: Uint8List.fromList('5901234123457'.codeUnits),
        position: qr('x').position,
      );
      bool asked = false;
      await container
          .read(scanActionsProvider)
          .taken(
            ean,
            CodeOrigin.camera,
            cutOut: () async {
              asked = true;
              return null;
            },
          );
      expect(await pictures(), <Uint8List?>[null]);
      expect(asked, isFalse);
    });

    test('turned off, nothing new is kept and the old ones go', () async {
      final ScanActions actions = container.read(scanActionsProvider);
      await actions.taken(sampled('first'), CodeOrigin.camera);
      await container.read(privacyProvider.notifier).setImages(false);
      expect(await pictures(), <Uint8List?>[null]);
      bool asked = false;
      await actions.taken(
        sampled('second'),
        CodeOrigin.camera,
        cutOut: () async {
          asked = true;
          return null;
        },
      );
      expect(await pictures(), <Uint8List?>[null, null]);
      expect(asked, isFalse);
    });
  });

  group('feedback', () {
    const ScannerTemplate template = ScannerTemplate.minimal();

    /// The haptics asked of the system while [body] runs.
    List<String> haptics(void Function() body) {
      final List<String> asked = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (
            MethodCall call,
          ) async {
            if (call.method.startsWith('HapticFeedback')) {
              asked.add('${call.arguments}');
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );
      body();
      return asked;
    }

    test('is the app’s own: the chosen sound for a code, a buzz for a '
        'refusal', () {
      TestWidgetsFlutterBinding.ensureInitialized();
      final FakeSystemActions system = FakeSystemActions();
      final ScannerTemplate t = withFeedback(
        template,
        const ScanBehaviour(tone: ScanSound.chirp),
        FakeCapabilities(),
        system,
      );
      expect(t.haptics, isFalse);
      expect(t.sound, isFalse);
      final List<String> asked = haptics(() {
        t.onFeedback!(ScanFeedback.found);
        t.onFeedback!(ScanFeedback.accepted);
        t.onFeedback!(ScanFeedback.rejected);
        t.onFeedback!(ScanFeedback.warned);
      });
      expect(system.sounds, <ScanSound>[
        ScanSound.chirp,
        ScanSound.chirp,
        ScanSound.buzz,
        ScanSound.buzz,
      ]);
      expect(asked, <String>[
        'HapticFeedbackType.mediumImpact',
        'HapticFeedbackType.mediumImpact',
        'null',
        'HapticFeedbackType.heavyImpact',
      ]);
    });

    test('plays nothing with Sound off, and no haptic where the device '
        'cannot vibrate or Vibration is off', () {
      TestWidgetsFlutterBinding.ensureInitialized();
      final FakeSystemActions system = FakeSystemActions();
      final List<String> asked = haptics(() {
        withFeedback(
          template,
          const ScanBehaviour(sound: false),
          FakeCapabilities(),
          system,
        ).onFeedback!(ScanFeedback.found);
        withFeedback(
          template,
          const ScanBehaviour(),
          FakeCapabilities(canVibrate: false),
          system,
        ).onFeedback!(ScanFeedback.found);
        withFeedback(
          template,
          const ScanBehaviour(vibration: false),
          FakeCapabilities(),
          system,
        ).onFeedback!(ScanFeedback.found);
      });
      expect(system.sounds, <ScanSound>[ScanSound.classic, ScanSound.classic]);
      expect(asked, hasLength(1));
    });
  });

  group('camera', () {
    testWidgets('single mode saves each code; a batch waits for Done', (
      WidgetTester tester,
    ) async {
      final FakeScanners scanners = FakeScanners();
      final ProviderContainer container = await pumpApp(
        tester,
        scanners: scanners,
      );
      final AppDatabase db = container.read(databaseProvider);
      expect(await scanners.template!.check!(qr('LOT-42')), isNull);
      await tester.runAsync(() async {
        while ((await db.select(db.codes).get()).isEmpty) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });

      container.read(scanModeProvider.notifier).choose(ScanMode.batch);
      await tester.pumpAndSettle();
      expect(scanners.template!.check, isNull);
    });

    testWidgets('the same code is skipped for the gap of the settings', (
      WidgetTester tester,
    ) async {
      final FakeScanners scanners = FakeScanners();
      final ProviderContainer container = await pumpApp(
        tester,
        scanners: scanners,
      );
      expect(scanners.controller!.repeatAfter, const Duration(seconds: 10));
      container
          .read(scanBehaviourProvider.notifier)
          .update(
            (ScanBehaviour b) =>
                b.copyWith(repeatGap: const Duration(minutes: 1)),
          );
      await tester.pumpAndSettle();
      expect(scanners.controller!.repeatAfter, const Duration(minutes: 1));
    });
  });

  group('settings', () {
    Future<ProviderContainer> openSettings(
      WidgetTester tester, {
      FakeCapabilities? capabilities,
    }) async {
      final ProviderContainer container = await pumpApp(
        tester,
        capabilities: capabilities,
      );
      await tester.tap(find.byType(SettingsButton));
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('Scanning changes what a scan does', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await openSettings(tester);
      expect(find.text('SCANNING'), findsOneWidget);
      expect(find.text('Show a card'), findsOneWidget);

      await tester.tap(find.byType(ZxDropdown<AfterScan>));
      await tester.pumpAndSettle();
      final Finder menu = find.byType(CompositedTransformFollower);
      for (final String option in <String>[
        'Show a card',
        "Open the code's page",
        'Open web links at once',
      ]) {
        expect(
          find.descendant(of: menu, matching: find.text(option)),
          findsOneWidget,
        );
      }
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      expect(find.text('Skip for 10 s'), findsOneWidget);

      await tester.tap(_switch('Sound'));
      await tester.tap(_switch('Copy each code'));
      await tester.pumpAndSettle();
      await _pick<AfterScan>(tester, 'Open web links at once');
      await _pick<Duration>(tester, 'Skip for 1 min');

      final ScanBehaviour b = container.read(scanBehaviourProvider);
      expect(b.sound, isFalse);
      expect(b.copy, isTrue);
      expect(b.vibration, isTrue);
      expect(b.afterScan, AfterScan.openLinks);
      expect(b.repeatGap, const Duration(minutes: 1));
      expect(find.text('Skip for 1 min'), findsOneWidget);
    });

    testWidgets('the sound is chosen under Sound, kept, and heard when '
        'picked', (WidgetTester tester) async {
      final FakeSystemActions system = FakeSystemActions();
      final ProviderContainer container = await pumpApp(tester, system: system);
      await tester.tap(find.byType(SettingsButton));
      await tester.pumpAndSettle();
      expect(find.text('Beep'), findsOneWidget);
      expect(find.text('Classic scanner'), findsOneWidget);

      await _pick<ScanSound>(tester, 'Rising chirp');
      expect(system.sounds, <ScanSound>[ScanSound.chirp]);
      expect(container.read(scanBehaviourProvider).tone, ScanSound.chirp);
      expect(find.text('Rising chirp'), findsOneWidget);

      await tester.tap(_switch('Sound'));
      await tester.pumpAndSettle();
      expect(find.text('Beep'), findsNothing);
      expect(find.byType(ZxDropdown<ScanSound>), findsNothing);
      expect(container.read(scanBehaviourProvider).tone, ScanSound.chirp);
    });

    testWidgets('Vibration is off where the device cannot vibrate', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await openSettings(
        tester,
        capabilities: FakeCapabilities(canVibrate: false),
      );
      expect(find.text('This device does not vibrate'), findsOneWidget);
      await tester.tap(_switch('Vibration'));
      await tester.pumpAndSettle();
      expect(container.read(scanBehaviourProvider).vibration, isTrue);
    });
  });
}
