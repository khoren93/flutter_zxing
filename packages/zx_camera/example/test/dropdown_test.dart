import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zx_camera_example/src/dropdown.dart';
import 'package:zx_camera_example/src/look.dart';

void main() {
  Future<List<String>> pump(
    WidgetTester tester, {
    String value = 'back',
  }) async {
    final chosen = <String>[];
    var current = value;
    await tester.pumpWidget(
      MaterialApp(
        theme: Look.theme(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Padding(
              padding: const EdgeInsets.all(20),
              // A card that clips: the list is drawn over it all the same.
              child: ClipRect(
                child: SizedBox(
                  height: 100,
                  child: Dropdown<String>(
                    label: 'Camera',
                    value: current,
                    items: const [
                      DropdownItem(
                        'back',
                        'Back Camera',
                        detail: 'back · torch',
                      ),
                      DropdownItem('front', 'Front Camera'),
                      DropdownItem('usb', 'USB camera'),
                    ],
                    onChanged: (v) => setState(() {
                      chosen.add(v);
                      current = v;
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return chosen;
  }

  testWidgets('a tap opens the list and a choice closes it', (tester) async {
    final chosen = await pump(tester);
    expect(find.text('Front Camera'), findsNothing);
    await tester.tap(find.text('Back Camera'));
    await tester.pumpAndSettle();
    expect(find.text('Front Camera'), findsOneWidget);
    expect(tester.getRect(find.text('USB camera')).top, greaterThan(120));
    await tester.tap(find.text('Front Camera'));
    await tester.pumpAndSettle();
    expect(chosen, ['front']);
    expect(find.text('USB camera'), findsNothing);
  });

  testWidgets('the keyboard opens, moves, chooses and closes', (tester) async {
    final chosen = await pump(tester);
    await tester.tap(find.text('Back Camera'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 500));
    await tester.pumpAndSettle();
    expect(find.text('Front Camera'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(find.text('Front Camera'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(chosen, ['usb']);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('Front Camera'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Front Camera'), findsNothing);
    expect(chosen, ['usb']);
  });

  testWidgets('screen readers hear a combo box with its value', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Camera')),
      isSemantics(
        label: 'Camera',
        value: 'Back Camera',
        isButton: true,
        hasExpandedState: true,
        isExpanded: false,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.text('Back Camera'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Camera')),
      isSemantics(isExpanded: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Back Camera, back · torch')),
      isSemantics(
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Front Camera')),
      isSemantics(isSelected: false),
    );
    semantics.dispose();
  });
}
