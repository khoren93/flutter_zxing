import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/ui/controls.dart';
import 'package:zxscanner/ui/tappable.dart';
import 'package:zxscanner/ui/theme.dart';

import '../support/ui.dart';

class _SwitchHost extends StatefulWidget {
  const _SwitchHost();

  @override
  State<_SwitchHost> createState() => _SwitchHostState();
}

class _SwitchHostState extends State<_SwitchHost> {
  bool on = false;

  @override
  Widget build(BuildContext context) => ZxSwitch(
    value: on,
    semanticLabel: 'Check links',
    onChanged: (bool v) => setState(() => on = v),
  );
}

void main() {
  testWidgets('the switch turns on by tap and by Space', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpUi(tester, const _SwitchHost());
    final Finder sw = find.bySemanticsLabel('Check links');
    expect(tester.getSemantics(sw).flagsCollection.isToggled, Tristate.isFalse);

    await tester.tap(sw);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(sw).flagsCollection.isToggled, Tristate.isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(sw).flagsCollection.isToggled, Tristate.isFalse);
    handle.dispose();
  });

  testWidgets('the focus ring shows only with the keyboard', (
    WidgetTester tester,
  ) async {
    await pumpUi(tester, const _SwitchHost());
    bool ring() => find
        .byWidgetPredicate(
          (Widget w) =>
              w is CustomPaint && w.foregroundPainter is FocusRingPainter,
        )
        .evaluate()
        .isNotEmpty;

    await tester.tap(find.byType(ZxSwitch));
    await tester.pumpAndSettle();
    expect(ring(), isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(ring(), isTrue);
  });

  testWidgets('a segment is chosen by tap', (WidgetTester tester) async {
    String value = 'all';
    await pumpUi(
      tester,
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) =>
            ZxSegmented<String>(
              segments: const <ZxSegment<String>>[
                ZxSegment<String>('all', 'All'),
                ZxSegment<String>('made', 'Created'),
              ],
              value: value,
              onChanged: (String v) => setState(() => value = v),
            ),
      ),
    );
    await tester.tap(find.text('Created'));
    await tester.pumpAndSettle();
    expect(value, 'made');
  });

  testWidgets('Increase Contrast widens the focus ring', (
    WidgetTester tester,
  ) async {
    await pumpUi(tester, const _SwitchHost(), highContrast: true);
    final BuildContext context = tester.element(find.byType(ZxSwitch));
    expect(ZxTheme.of(context).highContrast, isTrue);
    expect(ZxTheme.of(context).focusWidth, 3);
  });
}
