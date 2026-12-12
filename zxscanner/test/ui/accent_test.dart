import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/ui/dropdown.dart';
import 'package:zxscanner/ui/fields.dart';
import 'package:zxscanner/ui/theme.dart';
import 'package:zxscanner/ui/tokens.dart';

import '../support/ui.dart';

void main() {
  for (final Brightness brightness in Brightness.values) {
    testWidgets('a field being edited has a ring of the accent, '
        '${brightness.name}', (WidgetTester tester) async {
      for (final ZxAccent accent in ZxAccent.values) {
        // A new box each time: the ring animates between colours.
        await tester.pumpWidget(const SizedBox());
        await pumpUi(
          tester,
          const FieldBox(active: true, child: Text('value')),
          brightness: brightness,
          accent: accent,
        );
        final ShapeDecoration box =
            tester
                    .widget<AnimatedContainer>(find.byType(AnimatedContainer))
                    .decoration!
                as ShapeDecoration;
        expect(
          (box.shape as RoundedRectangleBorder).side.color,
          accent.fill,
          reason: accent.name,
        );
      }
    });
  }

  testWidgets('the dark list of a dropdown over the camera keeps the accent', (
    WidgetTester tester,
  ) async {
    for (final ZxAccent accent in ZxAccent.values) {
      await pumpUi(
        tester,
        SizedBox(
          width: 300,
          child: ZxDropdown<String>(
            semanticLabel: 'Format',
            value: 'png',
            overCamera: true,
            items: const <ZxDropdownItem<String>>[
              ZxDropdownItem<String>('png', 'PNG'),
              ZxDropdownItem<String>('svg', 'SVG'),
            ],
            onChanged: (String _) {},
          ),
        ),
        accent: accent,
      );
      await tester.tap(find.bySemanticsLabel('Format'));
      await tester.pumpAndSettle();
      final BuildContext list = tester.element(
        find.descendant(
          of: find.byType(CompositedTransformFollower),
          matching: find.text('SVG'),
        ),
      );
      expect(Theme.of(list).brightness, Brightness.dark);
      expect(ZxTheme.of(list).accent, accent, reason: accent.name);
      // Closes the list before the next accent.
      await tester.pumpWidget(const SizedBox());
    }
  });
}
