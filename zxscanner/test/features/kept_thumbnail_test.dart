import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:zxscanner/data/code_picture.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/features/create/code_design.dart';
import 'package:zxscanner/features/create/logo_image.dart';
import 'package:zxscanner/features/history/history_row.dart';

/// A row of History as the list reads it.
CodeRow _row(String format, String payload, {Uint8List? picture}) => CodeRow(
  id: 'c',
  createdAt: DateTime.utc(2026, 12, 11),
  updatedAt: DateTime.utc(2026, 12, 11),
  origin: CodeOrigin.camera,
  format: format,
  payload: payload,
  kind: 'text',
  title: payload,
  favourite: false,
  picture: picture,
);

/// Grey RGBA pixels of a few bars.
Uint8List _bars(int width, int height) {
  final Uint8List rgba = Uint8List(width * height * 4);
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      final int i = (y * width + x) * 4;
      final int v = (x ~/ 6).isEven ? 30 : 230;
      rgba[i] = rgba[i + 1] = rgba[i + 2] = v;
      rgba[i + 3] = 255;
    }
  }
  return rgba;
}

Future<void> _show(WidgetTester tester, CodeRow row) => tester.pumpWidget(
  Directionality(
    textDirection: TextDirection.ltr,
    child: Center(child: CodeThumbnail(row, size: 56)),
  ),
);

void main() {
  testWidgets('a kept matrix code is drawn from its modules', (
    WidgetTester tester,
  ) async {
    final Uint8List modules = Uint8List.fromList(<int>[
      for (int i = 0; i < 21 * 21; i++)
        if ((i * 7) % 3 == 0) 1 else 0,
    ]);
    await _show(
      tester,
      _row(
        'qrCode',
        'https://pub.dev',
        picture: ModulePicture(21, 21, modules).bytes,
      ),
    );
    final BarcodeView view = tester.widget(find.byType(BarcodeView));
    expect(view.symbol?.modules, modules);
  });

  testWidgets('a kept cut-out shows as scanned', (WidgetTester tester) async {
    final Uint8List picture = CutOutPicture(grayPng(_bars(120, 40), 120, 40))
        .bytes;
    await _show(tester, _row('code128', 'LOT-42', picture: picture));
    expect(find.byType(RawImage), findsNothing, reason: 'decoding');
    await tester.runAsync(() async {
      for (int i = 0; i < 100; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
        if (find.byType(RawImage).evaluate().isNotEmpty) {
          break;
        }
      }
    });
    final RawImage image = tester.widget(find.byType(RawImage));
    expect((image.image?.width, image.image?.height), (120, 40));

    // Shown again at once, as History scrolls back.
    await _show(tester, _row('code128', 'LOT-42'));
    await _show(tester, _row('code128', 'LOT-42', picture: picture));
    expect(find.byType(RawImage), findsOneWidget);
  });

  testWidgets('without a picture, the code is drawn as before', (
    WidgetTester tester,
  ) async {
    await _show(tester, _row('code128', 'LOT-42'));
    expect(find.byType(RawImage), findsNothing);
    expect(find.byType(BarcodeView), findsNothing);
    await _show(tester, _row('ean13', '5901234123457'));
    expect(find.byType(BarcodeView), findsOneWidget);
  });

  testWidgets('a made code is drawn in its style, without its frame', (
    WidgetTester tester,
  ) async {
    final CodeRow row = _row('qrCode', 'Hello').copyWith(
      origin: CodeOrigin.created,
      design: const Value<String?>(
        '{"style":{"color":"#ff6d28d9","background":"#fff6f1e7",'
        '"modules":"circle","logo":{"sign":"wifi","round":true},'
        '"frame":{"below":"@lilit","shadow":true}}}',
      ),
    );
    await _show(tester, row);
    final BarcodeStyle style = tester
        .widget<BarcodeView>(find.byType(BarcodeView))
        .style;
    expect(style.color, const Color(0xFF6D28D9));
    expect(style.backgroundColor, const Color(0xFFF6F1E7));
    expect(style.moduleShape, ModuleShape.circle);
    // The sign's plate follows the code's colour.
    expect(
      style.logo!.image,
      const SignLogoImage(LogoSign.wifi, round: true, color: Color(0xFF6D28D9)),
    );
    expect(style.card, isNull);
    expect(style.caption, isNull);
  });
}
