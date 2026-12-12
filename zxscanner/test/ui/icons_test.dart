import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/ui/icons.dart';

void main() {
  testWidgets('every icon draws with the library parser', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Wrap(
          children: <Widget>[
            for (final ScannerIconData icon in ZxIcons.all.values)
              ScannerIcon(icon),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(ZxIcons.all, hasLength(102));
  });
}
