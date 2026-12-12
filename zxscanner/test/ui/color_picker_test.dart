import 'dart:ui' show SemanticsAction;

import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/ui/color_picker.dart';
import 'package:zxscanner/ui/slider.dart';

import '../support/ui.dart';

const ZxColorTexts _texts = ZxColorTexts(
  custom: 'Custom…',
  title: 'Custom colour',
  hue: 'Hue',
  saturation: 'Saturation',
  brightness: 'Brightness',
  hex: 'Hex code',
  hexProblem: 'Six hex digits',
  recent: 'Recent',
  before: 'Before',
  after: 'New',
  cancel: 'Cancel',
  done: 'Done',
  colour: _colour,
);

String _colour(String hex) => 'Colour $hex';

const List<Color> _palette = <Color>[
  Color(0xFF0E1218),
  Color(0xFF1F3A5F),
  Color(0xFFB91C1C),
];

class _Host extends StatefulWidget {
  const _Host({this.initial = const Color(0xFF0E1218)});

  final Color initial;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late Color value = widget.initial;
  bool clear = false;
  final List<Color> recent = <Color>[const Color(0xFF00735D)];

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      Text('value ${colorDigits(value)} ${clear ? 'clear' : ''}'),
      ZxColorPicker(
        value: value,
        label: 'Background',
        texts: _texts,
        palette: _palette,
        recent: recent,
        onRecent: (Color c) => setState(() => recent.insert(0, c)),
        extras: <ZxColorExtra>[
          ZxColorExtra(
            label: 'Transparent',
            fill: const Color(0x00000000),
            selected: clear,
            onTap: () => setState(() => clear = true),
          ),
        ],
        onChanged: (Color c) => setState(() {
          value = c;
          clear = false;
        }),
      ),
    ],
  );
}

void main() {
  test('hex digits read with or without #, short or long', () {
    expect(parseColorDigits('#1F3A5F'), const Color(0xFF1F3A5F));
    expect(parseColorDigits('1f3a5f'), const Color(0xFF1F3A5F));
    expect(parseColorDigits(' #abc '), const Color(0xFFAABBCC));
    expect(parseColorDigits('12345'), isNull);
    expect(parseColorDigits('#GG0000'), isNull);
    expect(colorDigits(const Color(0xFF00735D)), '00735D');
  });

  testWidgets('a palette swatch and an extra are picked', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpUi(tester, const _Host());
    await tester.tap(find.bySemanticsLabel('Colour B91C1C'));
    await tester.pumpAndSettle();
    expect(find.text('value B91C1C '), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Transparent'));
    await tester.pumpAndSettle();
    expect(find.text('value B91C1C clear'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a hex code typed in the picker becomes the colour', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpUi(tester, const _Host());
    await tester.tap(find.bySemanticsLabel(RegExp('^Custom…')));
    await tester.pumpAndSettle();
    expect(find.text('Custom colour'), findsOneWidget);
    expect(find.text('Recent'), findsOneWidget);

    final Finder hex = find.descendant(
      of: find.byKey(const ValueKey<String>('zx-color-hex')),
      matching: find.byType(EditableText),
    );
    await tester.enterText(hex, '12');
    await tester.pump();
    expect(find.text('Six hex digits'), findsOneWidget);
    await tester.enterText(hex, '#3366CC');
    await tester.pump();
    expect(find.text('Six hex digits'), findsNothing);
    final ColoredBox after = tester.widget<ColoredBox>(
      find.byKey(const ValueKey<String>('zx-color-after')),
    );
    expect(after.color, const Color(0xFF3366CC));
    await tester.tap(find.byKey(const ValueKey<String>('zx-color-done')));
    await tester.pumpAndSettle();
    expect(find.text('value 3366CC '), findsOneWidget);
    // Not in the palette: the custom swatch shows it, and it is recent.
    expect(find.bySemanticsLabel('Custom… Colour 3366CC'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the sliders and a recent colour set a custom colour', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpUi(tester, const _Host(initial: Color(0xFFFF0000)));
    await tester.tap(find.bySemanticsLabel(RegExp('^Custom…')));
    await tester.pumpAndSettle();
    // Brightness to the end with the keyboard: Home makes it black.
    final Finder brightness = find.byKey(
      const ValueKey<String>('zx-color-brightness'),
    );
    await tester.tap(brightness);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pump();
    expect(
      tester
          .widget<ColoredBox>(
            find.byKey(const ValueKey<String>('zx-color-after')),
          )
          .color,
      const Color(0xFF000000),
    );
    // A recent colour.
    await tester.tap(find.bySemanticsLabel('Colour 00735D'));
    await tester.pump();
    final Finder hex = find.descendant(
      of: find.byKey(const ValueKey<String>('zx-color-hex')),
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(hex).controller.text, '00735D');
    // Cancel keeps the colour.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('value FF0000 '), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the picker fits a small phone in the dark theme', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpUi(
      tester,
      const _Host(),
      brightness: Brightness.dark,
      size: const Size(320, 560),
    );
    await tester.tap(find.bySemanticsLabel(RegExp('^Custom…')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('zx-color-done')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const ValueKey<String>('zx-color-done')), findsOneWidget);
    handle.dispose();
  });

  group('ZxSlider', () {
    testWidgets('keys, taps and screen readers move it by steps', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      double value = 4;
      await pumpUi(
        tester,
        StatefulBuilder(
          builder: (BuildContext context, StateSetter set) => SizedBox(
            width: 300,
            child: ZxSlider(
              value: value,
              min: 0,
              max: 8,
              step: 1,
              mark: 4,
              semanticLabel: 'Quiet zone',
              valueLabel: (double v) => '${v.round()} modules',
              onChanged: (double v) => set(() => value = v),
            ),
          ),
        ),
      );
      final Finder slider = find.bySemanticsLabel('Quiet zone');
      final SemanticsNode node = tester.getSemantics(slider);
      expect(node.value, '4 modules');
      expect(node.increasedValue, '5 modules');

      tester.semantics.performAction(
        find.semantics.byLabel('Quiet zone'),
        SemanticsAction.increase,
      );
      await tester.pump();
      expect(value, 5);

      await tester.tap(find.byType(ZxSlider));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(value, 8);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(value, 0);

      // The start of the track.
      await tester.tapAt(
        tester.getTopRight(find.byType(ZxSlider)) + const Offset(-2, 22),
      );
      await tester.pump();
      expect(value, 8);
      handle.dispose();
    });

    testWidgets('fractions snap to the step without float noise', (
      WidgetTester tester,
    ) async {
      double value = 0.22;
      final FocusNode focus = FocusNode();
      addTearDown(focus.dispose);
      await pumpUi(
        tester,
        StatefulBuilder(
          builder: (BuildContext context, StateSetter set) => SizedBox(
            width: 300,
            child: ZxSlider(
              value: value,
              min: 0.1,
              max: 0.3,
              step: 0.01,
              semanticLabel: 'Size',
              focusNode: focus,
              onChanged: (double v) => set(() => value = v),
            ),
          ),
        ),
      );
      focus.requestFocus();
      await tester.pump();
      for (int i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
      }
      expect(value, 0.25);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pump();
      expect(value, 0.23);
    });
  });
}
