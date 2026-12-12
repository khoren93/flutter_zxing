// The demo's style editor.
// material.dart is deprecated since Flutter 3.47 in favour of package:material_ui,
// which needs Flutter 3.47; the example still supports Flutter 3.41.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:flutter_zxing_example/demo/style_editor.dart';
import 'package:flutter_zxing_example/demo/tokens.dart';

void main() {
  testWidgets('a space typed in the text above the code stays', (
    WidgetTester tester,
  ) async {
    BarcodeStyle style = BarcodeStyle.classic;
    await tester.pumpWidget(
      MaterialApp(
        theme: demoTheme(Brightness.light),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) =>
                SingleChildScrollView(
                  child: TextAndCard(
                    style: style,
                    onChanged: (BarcodeStyle s) => setState(() => style = s),
                  ),
                ),
          ),
        ),
      ),
    );
    final Finder above = find.widgetWithText(TextField, 'Above');
    await tester.enterText(above, 'Free ');
    await tester.pump();
    // The style has the text trimmed; the field keeps what was typed.
    expect(style.title?.text, 'Free');
    expect(tester.widget<TextField>(above).controller!.text, 'Free ');
  });
}
