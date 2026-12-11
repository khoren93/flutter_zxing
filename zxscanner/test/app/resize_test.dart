import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';

import '../support/app.dart';

/// Split View, Stage Manager, a folding phone and a desktop window all
/// move the app across the side bar width: what is open and typed stays.
void main() {
  testWidgets('crossing the side bar width keeps the page and the text', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester);
    container.read(routerProvider).go(createFormPath('text'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'kept on resize');
    await tester.pumpAndSettle();

    for (final Size size in <Size>[
      desktopSize,
      const Size(700, 900),
      const Size(1024, 1366),
      phoneSize,
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(
        container.read(routerProvider).state.uri.path,
        startsWith(createFormPath('text').split('?').first),
        reason: '$size',
      );
      expect(
        find.text('kept on resize', skipOffstage: false),
        findsWidgets,
        reason: '$size',
      );
    }
  });

  testWidgets('History keeps its search across the side bar width', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(
      tester,
      size: desktopSize,
    );
    container.read(routerProvider).go(AppSection.history.path);
    await tester.pumpAndSettle();
    final Finder search = find.byType(EditableText);
    await tester.enterText(search.first, 'wifi');
    await tester.pumpAndSettle();
    tester.view.physicalSize = phoneSize;
    await tester.pumpAndSettle();
    expect(
      container.read(routerProvider).state.uri.path,
      AppSection.history.path,
    );
    expect(find.text('wifi', skipOffstage: false), findsWidgets);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  });
}
