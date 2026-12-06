import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/ui/theme.dart';

/// Pumps [child] on a page of the app's theme.
Future<void> pumpUi(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.light,
  bool highContrast = false,
  Size size = const Size(390, 844),
  Alignment alignment = Alignment.topCenter,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(brightness: brightness, highContrast: highContrast),
      home: Scaffold(
        body: Align(
          alignment: alignment,
          child: Padding(padding: const EdgeInsets.all(20), child: child),
        ),
      ),
    ),
  );
}
