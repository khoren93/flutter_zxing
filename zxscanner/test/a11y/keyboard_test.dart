import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/features/history/history_sheets.dart';
import 'package:zxscanner/ui/tappable.dart';

import 'screens.dart';

const Size desktop = Size(1280, 800);

AuditScreen screenNamed(String name) =>
    auditScreens.firstWhere((AuditScreen s) => s.name == name);

/// The control the keyboard is on.
Tappable? focused() => FocusManager.instance.primaryFocus?.context
    ?.findAncestorWidgetOfExactType<Tappable>();

/// Its label, or for a row its first text.
String? focusedLabel() {
  final Tappable? control = focused();
  if (control == null) {
    return FocusManager.instance.primaryFocus?.debugLabel;
  }
  final Iterable<Element> texts = find
      .descendant(
        of: find.byWidget(control, skipOffstage: false),
        matching: find.byType(Text, skipOffstage: false),
      )
      .evaluate();
  return control.semanticLabel ??
      control.tooltip ??
      (texts.isEmpty ? null : (texts.first.widget as Text).data);
}

/// Presses Tab until the control labelled [label] has the focus.
Future<void> tabTo(WidgetTester tester, Pattern label) async {
  final List<String?> seen = <String?>[];
  for (int i = 0; i < 80; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final String? now = focusedLabel();
    if (now != null && label.allMatches(now).isNotEmpty) {
      return;
    }
    seen.add(now);
  }
  fail('Tab never reached $label, only: $seen');
}

/// Tab twice round the page: the labels of the stops, each checked to be
/// a named control on screen.
Future<List<String?>> tabRound(WidgetTester tester) async {
  final Rect screen = Offset.zero & desktop;
  final List<FocusNode> nodes = <FocusNode>[];
  final List<String?> labels = <String?>[];
  int rounds = 0;
  for (int i = 0; i < 200 && rounds < 2; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final FocusNode node = FocusManager.instance.primaryFocus!;
    final RenderBox box = node.context!.findRenderObject()! as RenderBox;
    final Rect at = box.localToGlobal(Offset.zero) & box.size;
    // A stop that is no control, such as a page's own node for shortcuts.
    expect(
      focusedLabel(),
      isNotNull,
      reason: 'A Tab stop at $at is no control',
    );
    expect(
      screen.intersect(at).height,
      greaterThan(at.height / 2),
      reason: '"${focusedLabel()}" has the focus at $at, off screen',
    );
    if (nodes.isNotEmpty && node == nodes.first) {
      rounds++;
    }
    if (rounds == 0) {
      nodes.add(node);
      labels.add(focusedLabel());
    }
  }
  return labels;
}

/// The keyboard on a desktop: Tab reaches every control, in view and with
/// a ring; Return and Space use the control; Escape closes sheets; focus
/// goes into a sheet and comes back.
void main() {
  testWidgets('Tab reaches every control of Settings, in view, with a ring', (
    WidgetTester tester,
  ) async {
    await openScreen(tester, screenNamed('settings'), size: desktop);
    final List<String?> labels = await tabRound(tester);
    expect(
      labels,
      containsAll(<String>[
        'Sound',
        'Vibration',
        'After a scan',
        'Codes to read',
        'Language',
        'Dark',
        'Privacy and lock',
      ]),
    );
    await tabTo(tester, 'Sound');
    await tester.pump();
    // The one focused control draws the ring.
    expect(
      find.byWidgetPredicate(
        (Widget w) =>
            w is CustomPaint && w.foregroundPainter is FocusRingPainter,
      ),
      findsOneWidget,
    );
    await endApp(tester);
  });

  testWidgets('Tab reaches the side bar and History, in view', (
    WidgetTester tester,
  ) async {
    await openScreen(tester, screenNamed('history'), size: desktop);
    final List<String?> labels = await tabRound(tester);
    expect(
      labels,
      containsAll(<String>[
        'Scan',
        'History',
        'Create',
        'Settings',
        'Filters',
        'Import',
      ]),
    );
    expect(
      // The batch of LOT-42 and LOT-43 is one row.
      labels.where((String? l) => l?.startsWith('Groceries, Batch') ?? false),
      hasLength(1),
    );
    await endApp(tester);
  });

  testWidgets('Space and Return switch a toggle', (WidgetTester tester) async {
    await openScreen(tester, screenNamed('settings'), size: desktop);
    await tabTo(tester, 'Sound');
    final bool? before = focused()!.toggled;
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await settle(tester);
    expect(focused()!.toggled, isNot(before));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(tester);
    expect(focused()!.toggled, before);
    await endApp(tester);
  });

  testWidgets('a sheet takes the focus, Escape closes it, focus comes back', (
    WidgetTester tester,
  ) async {
    await openScreen(tester, screenNamed('result: link'), size: desktop);
    // Return presses the focused button, not the page's main action.
    await tabTo(tester, 'More');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(tester);
    expect(find.byType(HistorySheet), findsOneWidget);

    // The next Tab stays in the sheet: the page under it is out of reach.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(HistorySheet),
        matching: find.byWidget(focused()!),
      ),
      findsOneWidget,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    expect(find.byType(HistorySheet), findsNothing);
    expect(focusedLabel(), 'More');
    await endApp(tester);
  });
}
