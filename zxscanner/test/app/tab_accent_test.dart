import 'dart:ui' show SemanticsRole;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/preferences.dart';
import 'package:zxscanner/ui/tappable.dart';
import 'package:zxscanner/ui/tokens.dart';

import '../support/app.dart';

const List<String> _sections = <String>['Scan', 'History', 'Create'];

/// The current item of the tab bar (role tab) or of the side bar.
Finder _current({required bool tabs}) => find.byWidgetPredicate(
  (Widget w) =>
      w is Tappable &&
      w.selected == true &&
      (tabs ? w.role == SemanticsRole.tab : w.role == null),
);

/// The colour of the current item's label.
Color? _ink(WidgetTester tester, {required bool tabs}) => tester
    .widget<Text>(
      find.descendant(
        of: _current(tabs: tabs),
        matching: find.byType(Text),
      ),
    )
    .style
    ?.color;

/// The fill behind the current item's label.
Color? _fill(WidgetTester tester, {required bool tabs}) =>
    (tester
                .widget<AnimatedContainer>(
                  find.descendant(
                    of: _current(tabs: tabs),
                    matching: find.byType(AnimatedContainer),
                  ),
                )
                .decoration
            as ShapeDecoration?)
        ?.color;

/// Closes the app so drift's stream timers run out.
Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _choose(
  WidgetTester tester,
  ProviderContainer container,
  ThemeMode mode,
  ZxAccent accent,
) async {
  container.read(themeModeProvider.notifier).choose(mode);
  container.read(accentProvider.notifier).choose(accent);
  await tester.pumpAndSettle();
}

void main() {
  for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    final bool dark = mode == ThemeMode.dark;
    testWidgets('phone, ${mode.name}: the current tab takes the accent on '
        'every tab', (WidgetTester tester) async {
      final ProviderContainer container = await pumpApp(tester);
      for (final ZxAccent accent in ZxAccent.values) {
        await _choose(tester, container, mode, accent);
        for (final String label in _sections) {
          await tester.tap(find.bySemanticsLabel(label).first);
          await tester.pumpAndSettle();
          // Scan is dark glass over the camera in both themes: the
          // accent as on the dark theme.
          final bool onDark = dark || label == 'Scan';
          final String why = '${accent.name} on $label';
          expect(
            _ink(tester, tabs: true),
            onDark ? accent.inkDark : accent.inkLight,
            reason: why,
          );
          expect(
            _fill(tester, tabs: true)?.withAlpha(255),
            accent.fill,
            reason: why,
          );
        }
      }
      await _end(tester);
    });

    testWidgets('side bar, ${mode.name}: the current section takes the '
        'accent on every section', (WidgetTester tester) async {
      // A tablet: the side bar beside the camera.
      final ProviderContainer container = await pumpApp(
        tester,
        size: desktopSize,
      );
      for (final ZxAccent accent in ZxAccent.values) {
        await _choose(tester, container, mode, accent);
        for (final String label in _sections) {
          await tester.tap(find.bySemanticsLabel(label).first);
          await tester.pumpAndSettle();
          expect(
            _ink(tester, tabs: false),
            dark ? accent.inkDark : accent.inkLight,
            reason: '${accent.name} on $label',
          );
        }
      }
      await _end(tester);
    });
  }
}
