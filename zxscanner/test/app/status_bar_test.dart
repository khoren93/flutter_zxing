import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/preferences.dart';

import '../support/app.dart';

/// The status bar style the system is given for the top of the screen.
Brightness? _icons(WidgetTester tester) {
  final RenderView view = tester.binding.renderViews.first;
  final SystemUiOverlayStyle? style = view.debugLayer!
      .find<SystemUiOverlayStyle>(const Offset(10, 10));
  return style?.statusBarIconBrightness;
}

Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  testWidgets('light theme: white clock over the camera, dark elsewhere', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    c.read(themeModeProvider.notifier).choose(ThemeMode.light);
    await tester.pumpAndSettle();
    // Scan, over the camera: light icons (white).
    expect(_icons(tester), Brightness.light);
    await tester.tap(find.bySemanticsLabel('History').first);
    await tester.pumpAndSettle();
    expect(_icons(tester), Brightness.dark);
    await tester.tap(find.bySemanticsLabel('Scan').first);
    await tester.pumpAndSettle();
    expect(_icons(tester), Brightness.light);
    await _end(tester);
  });

  testWidgets('dark theme: white clock everywhere', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    c.read(themeModeProvider.notifier).choose(ThemeMode.dark);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Create').first);
    await tester.pumpAndSettle();
    expect(_icons(tester), Brightness.light);
    await _end(tester);
  });
}
