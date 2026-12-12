import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/create/style_editor.dart';

import '../support/app.dart';
import '../support/fake_capabilities.dart';

/// A window: its size and the insets of the notch and the home indicator.
typedef Screen = ({String name, Size size, FakeViewPadding padding});

/// An iPhone 16 Pro in landscape: the Dynamic Island on one side, the same
/// inset kept on the other, the home indicator at the bottom.
const Screen iphoneLandscape = (
  name: 'iPhone landscape',
  size: Size(874, 402),
  padding: FakeViewPadding(left: 62, right: 62, bottom: 21),
);

/// A Pixel 4a in landscape: the camera cut-out on the left.
const Screen pixelLandscape = (
  name: 'Pixel landscape',
  size: Size(851, 393),
  padding: FakeViewPadding(left: 24),
);

/// Chrome's iPhone 15 Pro in landscape: narrower than the side bar width.
const Screen smallLandscape = (
  name: 'small landscape',
  size: Size(734, 343),
  padding: FakeViewPadding.zero,
);

const Screen desktop = (
  name: 'desktop',
  size: desktopSize,
  padding: FakeViewPadding.zero,
);

/// A desktop window too narrow for the side bar's names.
const Screen desktopSmall = (
  name: 'small desktop',
  size: Size(900, 700),
  padding: FakeViewPadding.zero,
);

const List<Screen> landscapes = <Screen>[
  iphoneLandscape,
  pixelLandscape,
  smallLandscape,
];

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

Future<ProviderContainer> _pump(WidgetTester tester, Screen screen) {
  tester.view
    ..padding = screen.padding
    ..viewPadding = screen.padding;
  return pumpApp(
    tester,
    size: screen.size,
    capabilities: FakeCapabilities(startsOnCamera: false),
  );
}

Future<void> _go(
  WidgetTester tester,
  ProviderContainer container,
  String path,
) async {
  container.read(routerProvider).go(path);
  await _settle(tester);
  expect(tester.takeException(), isNull, reason: path);
}

/// Whether [finder] is on screen, above the bottom inset, where a tap
/// reaches it.
void expectReachable(WidgetTester tester, Finder finder, Screen screen) {
  expect(finder, findsOneWidget);
  final Rect rect = tester.getRect(finder);
  final Rect view = Rect.fromLTRB(
    screen.padding.left,
    screen.padding.top,
    screen.size.width - screen.padding.right,
    screen.size.height - screen.padding.bottom,
  );
  expect(
    view.contains(rect.topLeft) && view.contains(rect.bottomRight),
    isTrue,
    reason: '$rect in $view',
  );
  expect(finder.hitTestable(), findsOneWidget);
}

void main() {
  for (final Screen screen in landscapes) {
    group(screen.name, () {
      testWidgets('has the rail of icons beside the notch, no tab bar', (
        WidgetTester tester,
      ) async {
        final ProviderContainer container = await _pump(tester, screen);

        final Finder rail = find.byKey(const ValueKey<String>('side-rail'));
        expect(rail, findsOneWidget);
        expect(find.byKey(const ValueKey<String>('side-bar')), findsNothing);
        expect(find.text('ZXScanner'), findsNothing, reason: 'icons only');
        // The rail takes the left inset; its icons sit clear of it.
        expect(tester.getRect(rail).left, 0);
        for (final String label in <String>[
          'Scan',
          'History',
          'Create',
          'Settings',
        ]) {
          final Finder item = find.descendant(
            of: rail,
            matching: find.bySemanticsLabel(label),
          );
          expectReachable(tester, item, screen);
          expect(
            tester.getRect(item).left,
            greaterThanOrEqualTo(screen.padding.left),
            reason: label,
          );
        }

        await tester.tap(find.bySemanticsLabel('Create'));
        await _settle(tester);
        expect(
          container.read(routerProvider).state.uri.path,
          AppSection.create.path,
        );
        await tester.tap(find.bySemanticsLabel('Settings'));
        await _settle(tester);
        expect(container.read(routerProvider).state.uri.path, settingsPath);
        await _end(tester);
      });

      testWidgets('Create shows the settings beside the code, Export in '
          'reach', (WidgetTester tester) async {
        final ProviderContainer container = await _pump(tester, screen);
        for (final String kind in <String>['text', 'wifi', 'link']) {
          await _go(tester, container, createFormPath(kind));
          final Finder settings = find.byKey(
            const ValueKey<String>('create-settings'),
          );
          final Finder code = find.byKey(const ValueKey<String>('create-code'));
          expect(settings, findsOneWidget, reason: kind);
          expect(code, findsOneWidget, reason: kind);
          // Side by side, the code's column the whole height.
          expect(
            tester.getRect(settings).right,
            lessThanOrEqualTo(tester.getRect(code).left),
          );
          expect(
            tester.getRect(code).height,
            greaterThan(screen.size.height * 0.8),
          );
          expectReachable(tester, find.bySemanticsLabel('Export'), screen);
          expectReachable(
            tester,
            // "Save" in a narrow code column.
            find.bySemanticsLabel(RegExp(r'^Save( to My codes)?$')),
            screen,
          );
          // The style is under the fields, in the same scrolling column.
          // (Its top: the style is taller than this window.)
          final Finder presets = find.byKey(
            const ValueKey<String>('create-presets'),
          );
          await tester.scrollUntilVisible(
            presets,
            200,
            scrollable: find
                .descendant(of: settings, matching: find.byType(Scrollable))
                .first,
          );
          await tester.ensureVisible(presets);
          await tester.pumpAndSettle();
          expect(
            find.descendant(of: settings, matching: find.byType(StyleControls)),
            findsOneWidget,
          );
          expect(presets.hitTestable(), findsOneWidget);
          // Export stays where it was.
          expectReachable(tester, find.bySemanticsLabel('Export'), screen);
        }
        await _end(tester);
      });

      testWidgets('the main pages fit', (WidgetTester tester) async {
        final ProviderContainer container = await _pump(tester, screen);
        late final CodeRow row;
        late final FolderRow batch;
        await tester.runAsync(() async {
          final HistoryRepository h = container.read(historyProvider);
          row = await h.add(
            const NewCode(
              origin: CodeOrigin.camera,
              format: 'qrCode',
              payload: 'https://pub.dev',
              kind: 'url',
              title: 'pub.dev',
            ),
          );
          batch = await h.addFolder('Shelf A', batch: true);
          await h.addAll(<NewCode>[
            for (final String text in <String>['A-1', 'B-2'])
              NewCode(
                origin: CodeOrigin.camera,
                format: 'code128',
                payload: text,
                title: text,
                folderId: batch.id,
              ),
          ]);
        });
        for (final String path in <String>[
          AppSection.scan.path,
          AppSection.history.path,
          historyFoldersPath,
          AppSection.create.path,
          createKindsPath,
          settingsPath,
          resultPath(row.id),
          batchPath(batch.id),
        ]) {
          await _go(tester, container, path);
        }
        // A result keeps a readable width in the middle.
        await _go(tester, container, resultPath(row.id));
        expect(
          tester.getRect(find.text('pub.dev').first).left,
          greaterThan(screen.padding.left + 16),
        );
        await _end(tester);
      });
    });
  }

  group('desktop', () {
    testWidgets('a large window has the side bar, a smaller one the rail', (
      WidgetTester tester,
    ) async {
      await _pump(tester, desktop);
      expect(find.byKey(const ValueKey<String>('side-bar')), findsOneWidget);
      expect(find.text('ZXScanner'), findsOneWidget);

      tester.view.physicalSize = desktopSmall.size;
      await _settle(tester);
      expect(find.byKey(const ValueKey<String>('side-rail')), findsOneWidget);
      expect(find.text('ZXScanner'), findsNothing);

      // A short window wider than tall, too.
      tester.view.physicalSize = const Size(760, 560);
      await _settle(tester);
      expect(find.byKey(const ValueKey<String>('side-rail')), findsOneWidget);

      // A tablet held upright keeps the tab bar.
      tester.view.physicalSize = const Size(820, 1180);
      await _settle(tester);
      expect(find.byKey(const ValueKey<String>('side-rail')), findsNothing);
      expect(find.byKey(const ValueKey<String>('side-bar')), findsNothing);
      await _end(tester);
    });

    for (final Screen screen in <Screen>[
      desktop,
      desktopSmall,
      (
        name: 'short desktop',
        size: const Size(760, 560),
        padding: FakeViewPadding.zero,
      ),
    ]) {
      testWidgets('${screen.name}: Create and the main pages fit', (
        WidgetTester tester,
      ) async {
        final ProviderContainer container = await _pump(tester, screen);
        await _go(tester, container, createFormPath('wifi'));
        expect(
          find.byKey(const ValueKey<String>('create-settings')),
          findsOneWidget,
        );
        expect(find.byType(StyleControls), findsOneWidget);
        expectReachable(tester, find.bySemanticsLabel('Export'), screen);
        for (final String path in <String>[
          AppSection.scan.path,
          AppSection.history.path,
          AppSection.create.path,
          createKindsPath,
          settingsPath,
        ]) {
          await _go(tester, container, path);
        }
        await _end(tester);
      });
    }
  });
}
