import 'dart:ui' show SemanticsRole, Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/ui/dropdown.dart';

import '../support/ui.dart';

const List<ZxDropdownItem<String>> _items = <ZxDropdownItem<String>>[
  ZxDropdownItem<String>('png', 'PNG'),
  ZxDropdownItem<String>('svg', 'SVG'),
  ZxDropdownItem<String>('pdf', 'PDF'),
  ZxDropdownItem<String>('eps', 'EPS'),
];

/// A dropdown that keeps its value.
class _Host extends StatefulWidget {
  const _Host({this.onChanged});

  final ValueChanged<String>? onChanged;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  String value = 'png';

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 300,
    child: ZxDropdown<String>(
      semanticLabel: 'Format',
      value: value,
      items: _items,
      onChanged: (String v) {
        setState(() => value = v);
        widget.onChanged?.call(v);
      },
    ),
  );
}

Finder get _combo => find.bySemanticsLabel('Format');

/// Whether the list of choices is open.
bool _open(WidgetTester tester) => find
    .descendant(
      of: find.byType(CompositedTransformFollower),
      matching: find.text('EPS'),
    )
    .evaluate()
    .isNotEmpty;

/// The choice [label] in the open list.
Finder _choice(String label) => find.descendant(
  of: find.byType(CompositedTransformFollower),
  matching: find.text(label),
);

void main() {
  testWidgets('a tap opens the list, a tap on a choice picks it', (
    WidgetTester tester,
  ) async {
    String? picked;
    await pumpUi(tester, _Host(onChanged: (String v) => picked = v));

    expect(_open(tester), isFalse);
    await tester.tap(_combo);
    await tester.pumpAndSettle();
    expect(_open(tester), isTrue);

    await tester.tap(_choice('PDF'));
    await tester.pumpAndSettle();
    expect(picked, 'pdf');
    expect(_open(tester), isFalse);
    expect(find.text('PDF'), findsOneWidget, reason: 'shown on the button');
  });

  testWidgets('a tap outside closes it without a change', (
    WidgetTester tester,
  ) async {
    String? picked;
    await pumpUi(tester, _Host(onChanged: (String v) => picked = v));
    await tester.tap(_combo);
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(380, 800));
    await tester.pumpAndSettle();
    expect(_open(tester), isFalse);
    expect(picked, isNull);
  });

  testWidgets('works from the keyboard', (WidgetTester tester) async {
    String? picked;
    await pumpUi(tester, _Host(onChanged: (String v) => picked = v));

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(_open(tester), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(picked, 'pdf');
    expect(_open(tester), isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(_open(tester), isTrue, reason: 'Space opens it');
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(picked, 'eps');

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_open(tester), isFalse, reason: 'Escape closes it');
    expect(picked, 'eps');
  });

  testWidgets('typing jumps to a choice', (WidgetTester tester) async {
    String? picked;
    await pumpUi(tester, _Host(onChanged: (String v) => picked = v));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.pumpAndSettle();
    expect(picked, 'svg', reason: 'closed: picks at once');
  });

  testWidgets('screen readers hear a button with its value and state', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpUi(tester, const _Host());

    SemanticsNode node = tester.getSemantics(_combo);
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.value, 'PNG');
    expect(node.flagsCollection.isExpanded, Tristate.isFalse);

    await tester.tap(_combo);
    await tester.pumpAndSettle();
    node = tester.getSemantics(_combo);
    expect(node.flagsCollection.isExpanded, Tristate.isTrue);
    final SemanticsNode chosen = tester.getSemantics(
      find.bySemanticsLabel('PNG').last,
    );
    expect(chosen.role, SemanticsRole.listItem);
    expect(chosen.flagsCollection.isSelected, Tristate.isTrue);
    handle.dispose();
  });

  testWidgets('opens upwards near the bottom of the screen', (
    WidgetTester tester,
  ) async {
    await pumpUi(tester, const _Host(), alignment: Alignment.bottomCenter);
    await tester.tap(_combo);
    await tester.pumpAndSettle();

    final Rect button = tester.getRect(find.byType(ZxDropdown<String>));
    final Rect eps = tester.getRect(_choice('EPS'));
    expect(eps.bottom, lessThan(button.top));
  });

  testWidgets('is not clipped by a dialog', (WidgetTester tester) async {
    String? picked;
    await pumpUi(
      tester,
      Builder(
        builder: (BuildContext context) => TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (BuildContext context) => Dialog(
              child: SizedBox(
                key: const Key('dialog-body'),
                width: 300,
                height: 80,
                child: Center(
                  child: _Host(onChanged: (String v) => picked = v),
                ),
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(_combo);
    await tester.pumpAndSettle();

    final Rect dialog = tester.getRect(find.byKey(const Key('dialog-body')));
    final Rect eps = tester.getRect(_choice('EPS'));
    expect(
      eps.top,
      greaterThan(dialog.bottom),
      reason: 'drawn past the dialog',
    );
    await tester.tap(_choice('EPS'));
    await tester.pumpAndSettle();
    expect(picked, 'eps');
  });

  testWidgets('a disabled choice is greyed out: taps, arrows and typing '
      'pass over it', (WidgetTester tester) async {
    String? picked;
    String value = 'png';
    await pumpUi(
      tester,
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) => SizedBox(
          width: 300,
          child: ZxDropdown<String>(
            semanticLabel: 'Format',
            value: value,
            items: const <ZxDropdownItem<String>>[
              ZxDropdownItem<String>('png', 'PNG'),
              ZxDropdownItem<String>(
                'svg',
                'SVG',
                detail: 'Not here',
                enabled: false,
              ),
              ZxDropdownItem<String>('pdf', 'PDF'),
              ZxDropdownItem<String>('eps', 'EPS'),
            ],
            onChanged: (String v) => setState(() {
              value = v;
              picked = v;
            }),
          ),
        ),
      ),
    );
    await tester.tap(_combo);
    await tester.pumpAndSettle();
    await tester.tap(_choice('SVG'));
    await tester.pumpAndSettle();
    expect(picked, isNull);
    expect(_open(tester), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(picked, 'pdf', reason: 'the arrow passed over SVG');

    await tester.tap(_combo);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(picked, 'pdf', reason: 'typing does not land on SVG');
  });

  testWidgets('menuWidth widens the open list, within the screen', (
    WidgetTester tester,
  ) async {
    await pumpUi(
      tester,
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 80,
          child: ZxDropdown<String>(
            semanticLabel: 'Format',
            value: 'png',
            items: _items,
            menuWidth: 320,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.tap(_combo);
    await tester.pumpAndSettle();
    final double width = tester
        .getSize(
          find
              .descendant(
                of: find.byType(CompositedTransformFollower),
                matching: find.byType(ConstrainedBox),
              )
              .first,
        )
        .width;
    expect(width, 320);
  });

  testWidgets('a searchable list: typing on the button starts the search, '
      'the arrows and Return work from it, the button shows the short '
      'label', (WidgetTester tester) async {
    String value = 'am';
    String? picked;
    await pumpUi(
      tester,
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) => SizedBox(
          width: 300,
          child: ZxDropdown<String>(
            semanticLabel: 'Country',
            value: value,
            search: const ZxDropdownSearch(
              hint: 'Search',
              clearLabel: 'Clear',
              noMatches: 'None',
            ),
            items: const <ZxDropdownItem<String>>[
              ZxDropdownItem<String>('am', 'Armenia', short: 'AM +374'),
              ZxDropdownItem<String>('at', 'Austria', short: 'AT +43'),
              ZxDropdownItem<String>(
                'de',
                'Germany',
                short: 'DE +49',
                keywords: 'Deutschland',
              ),
            ],
            onChanged: (String v) => setState(() {
              value = v;
              picked = v;
            }),
          ),
        ),
      ),
    );
    expect(find.text('AM +374'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pumpAndSettle();
    final Finder search = find.descendant(
      of: find.byKey(const ValueKey<String>('zx-dropdown-search')),
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(search).controller.text, 'a');
    expect(tester.widget<EditableText>(search).focusNode.hasFocus, isTrue);

    await tester.enterText(search, 'deutsch');
    await tester.pumpAndSettle();
    expect(find.text('Armenia'), findsNothing);
    expect(find.text('Germany'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(picked, 'de');
    expect(find.text('DE +49'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Country'));
    await tester.pumpAndSettle();
    await tester.enterText(search, 'a');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(picked, 'at');

    await tester.tap(find.bySemanticsLabel('Country'));
    await tester.pumpAndSettle();
    await tester.enterText(search, 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('None'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('None'), findsNothing);
    expect(picked, 'at');
  });
}
