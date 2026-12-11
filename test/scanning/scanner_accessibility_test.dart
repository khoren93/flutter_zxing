// Accessibility of the scanner templates: labels, spoken guidance, the
// focus after a find, text capped over the camera, high contrast and
// reduce motion.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:flutter_zxing/src/scanning/camera/camera_source.dart';
import 'package:flutter_zxing/src/scanning/frame_geometry.dart';
import 'package:flutter_zxing/src/scanning/l10n/scanner_localizations.dart'
    show lookupScannerLocalizations;
import 'package:flutter_zxing/src/scanning/scanner_controller.dart'
    show ScannerControllerDebug;
import 'package:flutter_zxing/src/scanning/ui/guidance.dart';
import 'package:flutter_zxing/src/scanning/ui/large_content.dart';
import 'package:flutter_zxing/src/scanning/ui/pressable.dart';
import 'package:flutter_zxing/src/scanning/ui/window_overlay.dart'
    show BracketsPainter;

import 'fake_camera.dart';

const Size _phone = Size(390, 844);
const Rect _a = Rect.fromLTWH(200, 400, 300, 300);

PixelBuffer _pixels() {
  final Uint8List b = Uint8List(720 * 1280);
  for (int i = 0; i < b.length; i++) {
    b[i] = (i ~/ 7).isEven ? 30 : 220;
  }
  return PixelBuffer(b, width: 720, height: 1280);
}

Future<void> _settle(WidgetTester t, [int n = 10]) async {
  for (int i = 0; i < n; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// The messages to the platform's accessibility: announcements and focus
/// moves, as maps.
List<Map<Object?, Object?>> _listenToAccessibility(WidgetTester t) {
  final List<Map<Object?, Object?>> events = <Map<Object?, Object?>>[];
  t.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
    SystemChannels.accessibility,
    (Object? message) async {
      events.add(message! as Map<Object?, Object?>);
      return null;
    },
  );
  addTearDown(
    () =>
        t.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
          SystemChannels.accessibility,
          null,
        ),
  );
  return events;
}

List<String> _spoken(List<Map<Object?, Object?>> events) => <String>[
  for (final Map<Object?, Object?> e in events)
    if (e['type'] == 'announce')
      (e['data']! as Map<Object?, Object?>)['message']! as String,
];

void main() {
  late FakeCamera camera;
  late ScannerController c;

  setUp(() {
    camera = FakeCamera(transform: const FrameTransform(Size(720, 1280)));
    ScannerControllerDebug.cameraFactory = () => camera;
    c = ScannerController(
      scanWindow: const ScanWindow.full(),
      maxBarcodes: null,
    );
  });
  tearDown(() => ScannerControllerDebug.cameraFactory = null);

  Future<void> open(
    WidgetTester t,
    ScannerTemplate template, {
    bool screenReader = false,
    bool highContrast = false,
    bool still = false,
    double textScale = 1,
  }) async {
    t.view
      ..physicalSize = _phone
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: _phone,
          accessibleNavigation: screenReader,
          highContrast: highContrast,
          disableAnimations: still,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: BarcodeScanner(controller: c, template: template),
        ),
      ),
    );
    await t.pump();
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async => c.dispose());
  }

  Future<void> code(
    WidgetTester t, [
    List<(String, Rect)> codes = const <(String, Rect)>[('A', _a)],
  ]) async {
    camera.push(
      <Barcode>[
        for (final (String text, Rect r) in codes) fakeBarcode(text, r),
      ],
      null,
      false,
      _pixels(),
    );
    await t.pump();
    await t.pump();
  }

  group('labels', () {
    testWidgets('the settings button is named Settings', (
      WidgetTester t,
    ) async {
      final SemanticsHandle semantics = t.ensureSemantics();
      int taps = 0;
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: ScannerSettingsButton(onPressed: () => taps++)),
        ),
      );
      expect(
        t.getSemantics(find.byType(ScannerSettingsButton)),
        matchesSemantics(
          label: 'Settings',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      await t.tap(find.byType(ScannerSettingsButton));
      expect(taps, 1);
      semantics.dispose();
    });

    testWidgets('a thumbnail is read only with a semantic label', (
      WidgetTester t,
    ) async {
      final SemanticsHandle semantics = t.ensureSemantics();
      final Barcode barcode = fakeBarcode('A', _a);
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: <Widget>[
              BarcodeThumbnail(barcode),
              BarcodeThumbnail(barcode, semanticLabel: 'QR code, A'),
            ],
          ),
        ),
      );
      expect(find.bySemanticsLabel('QR code, A'), findsOneWidget);
      expect(
        t.getSemantics(find.bySemanticsLabel('QR code, A')),
        matchesSemantics(label: 'QR code, A', isImage: true),
      );
      semantics.dispose();
    });

    testWidgets('the viewfinder is named and says the hint', (
      WidgetTester t,
    ) async {
      final SemanticsHandle semantics = t.ensureSemantics();
      await open(t, const ScannerTemplate.minimal());
      final Finder viewfinder = find.bySemanticsLabel('Viewfinder');
      expect(viewfinder, findsOneWidget);
      expect(
        t.getSemantics(viewfinder),
        isSemantics(
          label: 'Viewfinder',
          value: 'Point the camera at a code',
          isFocusable: true,
        ),
      );
      await close(t);
      semantics.dispose();
    });

    testWidgets('the viewfinder shows a focus ring for the keyboard', (
      WidgetTester t,
    ) async {
      await open(t, const ScannerTemplate.minimal());
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      // The viewfinder's ring is the one around no control.
      bool viewfinderFocused() => t
          .widgetList<FocusRing>(find.byType(FocusRing))
          .any((FocusRing r) => r.focused && r.child is SizedBox);
      expect(viewfinderFocused(), isFalse);
      // Focused from the keyboard.
      Focus.of(
        find
            .byWidgetPredicate(
              (Widget w) => w is FocusRing && w.child is SizedBox,
            )
            .evaluate()
            .single,
      ).requestFocus();
      await t.pump();
      expect(viewfinderFocused(), isTrue);
      await close(t);
    });
  });

  group('spoken guidance', () {
    testWidgets('says each guidance once, at most every 2 s', (
      WidgetTester t,
    ) async {
      final List<String> said = <String>[];
      final GuidanceAnnouncer announcer = GuidanceAnnouncer(said.add);
      announcer.update('Point at a code');
      expect(said, <String>['Point at a code']);
      announcer
        ..update('Move left')
        ..update('Move up');
      await t.pump(const Duration(milliseconds: 1999));
      expect(said, <String>['Point at a code']);
      // Only the latest of those that came too soon.
      await t.pump(const Duration(milliseconds: 1));
      expect(said, <String>['Point at a code', 'Move up']);
      // The same again is not said again.
      await t.pump(const Duration(seconds: 3));
      announcer.update('Move up');
      expect(said, <String>['Point at a code', 'Move up']);
      // After a pause (a result), it is.
      announcer
        ..update(null)
        ..update('Move up');
      expect(said, <String>['Point at a code', 'Move up', 'Move up']);
      // A guidance that comes back before it was said is dropped.
      announcer
        ..update('Move left')
        ..update('Move up');
      await t.pump(const Duration(seconds: 3));
      expect(said, <String>['Point at a code', 'Move up', 'Move up']);
      announcer.dispose();
    });

    test('the direction to move the camera', () {
      const Rect window = Rect.fromLTWH(60, 180, 270, 270);
      expect(guideDirection(window.deflate(40), window), isNull);
      expect(
        guideDirection(const Rect.fromLTWH(40, 160, 120, 120), window),
        'upLeft',
      );
      expect(
        guideDirection(const Rect.fromLTWH(220, 330, 120, 120), window),
        'downRight',
      );
      expect(
        guideDirection(const Rect.fromLTWH(135, 160, 120, 120), window),
        'up',
      );
      // In a mirrored preview only up and down are told.
      expect(
        guideDirection(
          const Rect.fromLTWH(40, 160, 120, 120),
          window,
          mirrored: true,
        ),
        'up',
      );
      expect(guideCloser(const Rect.fromLTWH(180, 300, 40, 40), window), true);
      expect(guideCloser(window.deflate(40), window), isFalse);
    });

    testWidgets('a screen reader hears the hint, then the codes in view', (
      WidgetTester t,
    ) async {
      final List<Map<Object?, Object?>> events = _listenToAccessibility(t);
      await open(t, const ScannerTemplate.pick(), screenReader: true);
      await t.pump();
      expect(_spoken(events), <String>['Tap a code']);
      await code(t, <(String, Rect)>[
        ('A', _a),
        ('B', _a.shift(const Offset(0, 400))),
      ]);
      await t.pump();
      // Within 2 s of the hint: it waits.
      expect(_spoken(events), <String>['Tap a code']);
      await t.pump(const Duration(seconds: 2));
      expect(_spoken(events), <String>['Tap a code', '2 codes. Tap a code']);
      await close(t);
    });

    testWidgets('a code being checked: hold still', (WidgetTester t) async {
      final List<Map<Object?, Object?>> events = _listenToAccessibility(t);
      final Completer<ScanVerdict?> verdict = Completer<ScanVerdict?>();
      await open(
        t,
        ScannerTemplate.minimal(check: (_) => verdict.future),
        screenReader: true,
      );
      await t.pump(const Duration(seconds: 2));
      await code(t);
      await t.pump(const Duration(seconds: 2));
      expect(_spoken(events), <String>[
        'Point the camera at a code',
        'Hold still',
      ]);
      verdict.complete(const ScanVerdict.reject());
      await _settle(t, 4);
      await close(t);
    });

    testWidgets('nothing is said without a screen reader', (
      WidgetTester t,
    ) async {
      final List<Map<Object?, Object?>> events = _listenToAccessibility(t);
      await open(t, const ScannerTemplate.pick());
      await code(t, <(String, Rect)>[
        ('A', _a),
        ('B', _a.shift(const Offset(0, 400))),
      ]);
      await t.pump(const Duration(seconds: 3));
      expect(_spoken(events), isEmpty);
      await close(t);
    });
  });

  group('after a find', () {
    for (final bool still in <bool>[false, true]) {
      testWidgets('focus moves to the title, which says Code found'
          '${still ? ' (reduce motion)' : ''}', (WidgetTester t) async {
        final SemanticsHandle semantics = t.ensureSemantics();
        final List<Map<Object?, Object?>> events = _listenToAccessibility(t);
        await open(
          t,
          const ScannerTemplate.minimal(),
          screenReader: true,
          still: still,
        );
        await code(t);
        await _settle(t, 8);
        final Finder title = find.bySemanticsLabel(
          RegExp(r'^Code found: Text, A$'),
        );
        expect(title, findsOneWidget);
        expect(
          t.getSemantics(title).getSemanticsData().flagsCollection.isHeader,
          isTrue,
        );
        final List<Object?> focused = <Object?>[
          for (final Map<Object?, Object?> e in events)
            if (e['type'] == 'focus') e['nodeId'],
        ];
        expect(focused, <Object?>[t.getSemantics(title).id]);
        // The sheet is not also a live region: said once.
        expect(_spoken(events), isNot(contains(startsWith('Text'))));
        await close(t);
        semantics.dispose();
      });
    }

    testWidgets('without a screen reader the focus stays', (
      WidgetTester t,
    ) async {
      final SemanticsHandle semantics = t.ensureSemantics();
      final List<Map<Object?, Object?>> events = _listenToAccessibility(t);
      await open(t, const ScannerTemplate.minimal());
      await code(t);
      await _settle(t, 8);
      expect(find.byType(BarcodeResultSheet), findsOneWidget);
      expect(
        events.where((Map<Object?, Object?> e) => e['type'] == 'focus'),
        isEmpty,
      );
      await close(t);
      semantics.dispose();
    });

    testWidgets("a sheet of the template's own is announced", (
      WidgetTester t,
    ) async {
      final List<Map<Object?, Object?>> events = _listenToAccessibility(t);
      await open(
        t,
        ScannerTemplate.minimal(
          resultBuilder: (BuildContext context, ScannerResult result) =>
              const SizedBox(height: 100),
        ),
        screenReader: true,
      );
      await code(t);
      await _settle(t, 8);
      expect(_spoken(events), contains('Code found: Text'));
      await close(t);
    });
  });

  group('text over the camera', () {
    testWidgets('the lens buttons stop at 135 %, the hint grows on', (
      WidgetTester t,
    ) async {
      camera.capabilities = const CameraCapabilities(maxZoom: 10);
      await open(
        t,
        const ScannerTemplate(zoomButtons: true, hint: 'Find a code'),
        textScale: 2,
      );
      await t.pump();
      double scaleOf(Finder f) =>
          MediaQuery.textScalerOf(t.element(f)).scale(100) / 100;
      expect(find.text('1×'), findsOneWidget);
      expect(scaleOf(find.text('1×')), closeTo(controlTextScale, 0.001));
      expect(scaleOf(find.text('Find a code')), 2);
      await close(t);
    });

    Future<void> button(WidgetTester t, double scale) async {
      await t.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Overlay(
              initialEntries: <OverlayEntry>[
                OverlayEntry(
                  builder: (BuildContext context) =>
                      Center(child: ScannerSettingsButton(onPressed: () {})),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final Finder large = find.byKey(const ValueKey<String>('large content'));

    testWidgets('iOS: held, a button shows its label large', (
      WidgetTester t,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await button(t, 2);
      final TestGesture hold = await t.startGesture(
        t.getCenter(find.byType(ScannerSettingsButton)),
      );
      await t.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      expect(large, findsOneWidget);
      expect(
        find.descendant(of: large, matching: find.text('Settings')),
        findsOne,
      );
      // In the middle of the screen.
      expect(t.getCenter(large), const Offset(400, 300));
      await hold.up();
      await t.pump();
      expect(large, findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('Android: a tooltip that stays a moment', (
      WidgetTester t,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await button(t, 2);
      await t.longPress(find.byType(ScannerSettingsButton));
      await t.pump();
      expect(large, findsOneWidget);
      // Above the button.
      expect(
        t.getRect(large).bottom,
        lessThan(t.getRect(find.byType(ScannerSettingsButton)).top),
      );
      await t.pump(LargeContent.tooltipLinger);
      expect(large, findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('no large view at the usual text size', (WidgetTester t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await button(t, 1.3);
      final TestGesture hold = await t.startGesture(
        t.getCenter(find.byType(ScannerSettingsButton)),
      );
      await t.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      expect(large, findsNothing);
      await hold.up();
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('high contrast', () {
    BracketsPainter brackets(WidgetTester t) => t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((CustomPaint p) => p.painter)
        .whereType<BracketsPainter>()
        .single;

    testWidgets('solid glass without blur, brackets with a dark edge', (
      WidgetTester t,
    ) async {
      await open(t, const ScannerTemplate.minimal(), highContrast: true);
      final ScannerTheme theme = ScannerTheme.of(
        t.element(find.byType(ScannerHint)),
      );
      expect(theme.resolvedHighContrast, isTrue);
      expect(theme.glassColor.a, 1);
      expect(theme.sheetColor.a, 1);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        find.descendant(
          of: find.byType(ScannerHint),
          matching: find.byWidgetPredicate(
            (Widget w) =>
                w is DecoratedBox &&
                w.decoration is ShapeDecoration &&
                (w.decoration as ShapeDecoration).color == theme.glassColor,
          ),
        ),
        findsOneWidget,
      );
      expect(brackets(t).edgeColor, isNotNull);
      await close(t);
    });

    testWidgets('glass as usual without it', (WidgetTester t) async {
      await open(t, const ScannerTemplate.minimal());
      final ScannerTheme theme = ScannerTheme.of(
        t.element(find.byType(ScannerHint)),
      );
      expect(theme.resolvedHighContrast, isFalse);
      expect(theme.glassColor.a, lessThan(1));
      expect(brackets(t).edgeColor, isNull);
      await close(t);
    });

    test('a theme can ask for it, or keep it off', () {
      const ScannerTheme on = ScannerTheme(highContrast: true);
      expect(on.resolvedBlur, isFalse);
      expect(on.resolvedScrimBlur, isFalse);
      expect(on.focusWidth, 3);
      expect(const ScannerTheme().focusWidth, 2);
      expect(
        const ScannerTheme(highContrast: false).merge(on).highContrast,
        isTrue,
      );
      expect(on.copyWith(highContrast: false).resolvedHighContrast, isFalse);
      // An opaque brand color stays.
      expect(
        const ScannerTheme(
          highContrast: true,
          glass: Color(0xFF123456),
        ).glassColor,
        const Color(0xFF123456),
      );
    });
  });

  group('reduce motion', () {
    BracketsPainter brackets(WidgetTester t) => t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((CustomPaint p) => p.painter)
        .whereType<BracketsPainter>()
        .single;

    for (final bool still in <bool>[false, true]) {
      testWidgets(
        still
            ? 'the brackets turn to the accent where they are'
            : 'the brackets fly to the code',
        (WidgetTester t) async {
          // A check that takes its time: the code stays in view, not taken.
          final Completer<ScanVerdict?> verdict = Completer<ScanVerdict?>();
          await open(
            t,
            ScannerTemplate.minimal(check: (_) => verdict.future),
            still: still,
          );
          await code(t);
          await t.pump(const Duration(milliseconds: 400));
          final BracketsPainter painter = brackets(t);
          expect(painter.lock(), 1);
          if (still) {
            expect(painter.rect(), Offset.zero & _phone);
          } else {
            expect(painter.rect().width, lessThan(_phone.width - 50));
          }
          verdict.complete(const ScanVerdict.reject());
          await _settle(t, 4);
          await close(t);
        },
      );
    }

    testWidgets('the result sheet comes in at once', (WidgetTester t) async {
      await open(t, const ScannerTemplate.minimal(), still: true);
      await code(t);
      await _settle(t, 6);
      final Iterable<FadeTransition> fades = t.widgetList<FadeTransition>(
        find.ancestor(
          of: find.byType(BarcodeResultSheet),
          matching: find.byType(FadeTransition),
        ),
      );
      expect(fades, isNotEmpty);
      for (final FadeTransition fade in fades) {
        expect(fade.opacity.value, 1);
      }
      await close(t);
    });
  });

  testWidgets('every language has the new texts', (WidgetTester t) async {
    for (final Locale locale in ScannerLocalizations.supportedLocales) {
      final ScannerLocalizations texts = lookupScannerLocalizations(locale);
      for (final String text in <String>[
        texts.settings,
        texts.viewfinder,
        texts.guideHoldStill,
        texts.guideMove('upLeft'),
        texts.codeFound('X'),
      ]) {
        expect(text, isNotEmpty, reason: '$locale');
      }
      expect(texts.codeFound('X'), contains('X'));
      expect(texts.guideMove('upLeft'), isNot(texts.guideMove('other')));
    }
  });
}
