// The diagnostics' dropdown: picked by tap and by the keyboard, read by
// screen readers, and not clipped by the card it sits in.
// material.dart is deprecated since Flutter 3.47 in favour of package:material_ui,
// which needs Flutter 3.47; the example still supports Flutter 3.41.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing_example/diagnostics/diag_dropdown.dart';

void main() {
  Future<List<int>> show(WidgetTester tester, {Brightness? dark}) async {
    final List<int> picked = <int>[];
    int value = 5;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: dark ?? Brightness.light),
        home: Scaffold(
          body: Center(
            // A small card that clips: the list opens above it.
            child: SizedBox(
              width: 140,
              height: 48,
              child: Card(
                clipBehavior: Clip.hardEdge,
                child: StatefulBuilder(
                  builder: (BuildContext context, StateSetter setState) =>
                      DiagDropdown<int>(
                        value: value,
                        values: const <int>[2, 5, 10, 20],
                        label: (int s) => '$s s',
                        semanticLabel: 'Seconds to keep',
                        onChanged: (int v) {
                          picked.add(v);
                          setState(() => value = v);
                        },
                      ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return picked;
  }

  testWidgets('a tap opens the list over the card, a tap picks', (
    WidgetTester tester,
  ) async {
    final List<int> picked = await show(tester);
    expect(find.text('5 s'), findsOneWidget);
    await tester.tap(find.text('5 s'));
    await tester.pumpAndSettle();
    // Every value, outside the card's 48 pixels.
    expect(find.text('20 s'), findsOneWidget);
    final Rect card = tester.getRect(find.byType(Card));
    expect(tester.getRect(find.text('20 s')).bottom, greaterThan(card.bottom));
    await tester.tap(find.text('20 s'));
    await tester.pumpAndSettle();
    expect(picked, <int>[20]);
    expect(find.text('2 s'), findsNothing);
    expect(find.text('20 s'), findsOneWidget);
  });

  testWidgets('the keyboard opens, moves and picks', (
    WidgetTester tester,
  ) async {
    final List<int> picked = await show(tester, dark: Brightness.dark);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('2 s'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(picked, hasLength(1));
    // Escape closes without a pick.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(picked, hasLength(1));
    expect(find.text('2 s'), findsNothing);
  });

  testWidgets('screen readers hear what is picked and its value', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await show(tester);
    expect(
      tester.getSemantics(find.byType(OutlinedButton)),
      matchesSemantics(
        label: 'Seconds to keep',
        value: '5 s',
        isButton: true,
        hasExpandedState: true,
        isEnabled: true,
        hasEnabledState: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    semantics.dispose();
  });
}
