import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/history/history_page.dart';
import 'package:zxscanner/features/history/note_sheet.dart';

import '../support/app.dart';
import '../support/fake_capabilities.dart';

/// The keyboard of an iPhone in logical pixels.
const double keyboard = 336;

/// An iPhone window at three physical pixels to a logical one.
void iPhone(WidgetTester tester) {
  tester.view
    ..physicalSize = phoneSize * 3
    ..devicePixelRatio = 3;
}

/// Focuses [field] and raises the keyboard under it.
Future<void> typeIn(WidgetTester tester, Finder field) async {
  await tester.showKeyboard(field);
  await tester.pump();
  tester.view.viewInsets = const FakeViewPadding(bottom: keyboard * 3);
  addTearDown(tester.view.resetViewInsets);
  await tester.pumpAndSettle();
}

/// The focused [field] is wholly on screen above the keyboard.
void expectAboveKeyboard(WidgetTester tester, Finder field) {
  expect(tester.takeException(), isNull, reason: 'no overflow');
  final Rect box = tester.getRect(field);
  expect(box.top, greaterThanOrEqualTo(0), reason: '$box');
  expect(
    box.bottom,
    lessThanOrEqualTo(phoneSize.height - keyboard),
    reason: '$box',
  );
}

Finder editable(String kind, String id) => find.descendant(
  of: find.byKey(ValueKey<String>('create-$kind-$id')),
  matching: find.byType(EditableText),
);

/// Lets the database answer, then the frames settle.
Future<void> settle(WidgetTester tester) async {
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  testWidgets('a Create form keeps the typed field above the keyboard', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    iPhone(tester);
    c.read(routerProvider).go(createFormPath('wifi'));
    await tester.pumpAndSettle();

    final Finder password = editable('wifi', 'password');
    await typeIn(tester, password);
    expectAboveKeyboard(tester, password);
    await tester.enterText(password, 'lagoon-guest-24');
    await tester.pumpAndSettle();
    expectAboveKeyboard(tester, password);
    // The footer's buttons stay on the screen too, over the keyboard.
    expectAboveKeyboard(tester, find.bySemanticsLabel('Export').first);
  });

  testWidgets("the keyboard's key goes to the next field and closes on the "
      'last, which keeps its focus away', (WidgetTester tester) async {
    final ProviderContainer c = await pumpApp(tester);
    iPhone(tester);
    c.read(routerProvider).go(createFormPath('wifi'));
    await tester.pumpAndSettle();
    TextInputAction action(String id) =>
        tester.widget<EditableText>(editable('wifi', id)).textInputAction!;
    expect(action('ssid'), TextInputAction.next);
    expect(action('password'), TextInputAction.done);

    // A form of one field: Done closes the keyboard, and it stays closed.
    c.read(routerProvider).go(createFormPath('text'));
    await tester.pumpAndSettle();
    final Finder text = editable('text', 'text');
    expect(action2(tester, text), TextInputAction.done);
    await typeIn(tester, text);
    await tester.enterText(text, 'Hello');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(text).focusNode.hasFocus, isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<EditableText>(text).focusNode.hasFocus, isFalse);
  });

  testWidgets('a phone in landscape keeps the form and the typed field '
      'above the keyboard', (WidgetTester tester) async {
    // An iPhone 16 Pro on its side: its keyboard takes about half.
    const Size landscape = Size(874, 402);
    const double low = 200;
    // pumpApp draws a logical pixel to a physical one.
    tester.view
      ..padding = const FakeViewPadding(left: 62, right: 62)
      ..viewPadding = const FakeViewPadding(left: 62, right: 62);
    addTearDown(tester.view.reset);
    final ProviderContainer c = await pumpApp(tester, size: landscape);
    c.read(routerProvider).go(createFormPath('wifi'));
    await tester.pumpAndSettle();

    final Finder name = editable('wifi', 'ssid');
    await tester.showKeyboard(name);
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: low);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'no overflow');
    final Rect box = tester.getRect(name);
    expect(box.top, greaterThanOrEqualTo(0), reason: '$box');
    expect(box.bottom, lessThanOrEqualTo(landscape.height - low));
    expect(box.height, greaterThan(16), reason: 'not squeezed: $box');
  });

  testWidgets('the last field of a long Create form scrolls into view', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    iPhone(tester);
    c.read(routerProvider).go(createFormPath('contact'));
    await tester.pumpAndSettle();

    // The address sits low on the page, where the keyboard comes up.
    final Finder address = editable('contact', 'addresses');
    await tester.scrollUntilVisible(
      address,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(address), alignment: 1);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(address).bottom,
      greaterThan(phoneSize.height - keyboard),
      reason: 'the keyboard would cover it',
    );
    await typeIn(tester, address);
    expectAboveKeyboard(tester, address);
  });

  testWidgets('the History search stays above the keyboard', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(
      tester,
      capabilities: FakeCapabilities(startsOnCamera: false),
    );
    iPhone(tester);
    c.read(routerProvider).go(AppSection.history.path);
    await settle(tester);

    final Finder search = find
        .descendant(
          of: find.byType(HistoryPage),
          matching: find.byType(EditableText),
        )
        .first;
    await typeIn(tester, search);
    expectAboveKeyboard(tester, search);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('the note sheet keeps the note above the keyboard', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(
      tester,
      capabilities: FakeCapabilities(startsOnCamera: false),
    );
    iPhone(tester);
    final HistoryRepository h = c.read(historyProvider);
    final String id = (await tester.runAsync(
      () => h.add(
        const NewCode(
          origin: CodeOrigin.camera,
          format: 'qrCode',
          payload: 'a',
          title: 'a',
        ),
      ),
    ))!.id;
    c.read(routerProvider).go(AppSection.history.path);
    await settle(tester);
    showCodeNoteSheet(tester.element(find.byType(HistoryPage)), id).ignore();
    await settle(tester);

    final Finder note = find
        .descendant(
          of: find.byType(CodeNoteSheet),
          matching: find.byType(EditableText),
        )
        .first;
    await typeIn(tester, note);
    await settle(tester);
    expectAboveKeyboard(tester, note);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });
}

TextInputAction action2(WidgetTester tester, Finder f) =>
    tester.widget<EditableText>(f).textInputAction!;
