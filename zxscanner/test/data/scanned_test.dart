import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/content.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/scanned.dart';

Barcode code(
  String text, {
  BarcodeFormat format = BarcodeFormat.qrCode,
  BarcodeContentType type = BarcodeContentType.text,
  Uint8List? bytes,
}) => Barcode(
  format: format,
  text: text,
  bytes: bytes ?? Uint8List.fromList(text.codeUnits),
  contentType: type,
  position: const BarcodePosition(
    topLeft: Offset.zero,
    topRight: Offset(1, 0),
    bottomRight: Offset(1, 1),
    bottomLeft: Offset(0, 1),
  ),
);

void main() {
  test('a link is filed by its host', () {
    final NewCode entry = scannedCode(
      code('https://www.pub.dev/packages/flutter_zxing'),
      CodeOrigin.camera,
      folderId: 'f',
    )!;
    expect(entry.origin, CodeOrigin.camera);
    expect(entry.format, 'qrCode');
    expect(entry.payload, 'https://www.pub.dev/packages/flutter_zxing');
    expect(entry.kind, 'url');
    expect(entry.title, 'pub.dev');
    expect(entry.folderId, 'f');
    expect(entry.bytes, isNull);
  });

  test('a network, a product and plain text', () {
    final NewCode wifi = scannedCode(
      code('WIFI:T:WPA;S:Studio 5G;P:secret;;'),
      CodeOrigin.camera,
    )!;
    expect((wifi.kind, wifi.title), ('wifi', 'Studio 5G'));

    final NewCode product = scannedCode(
      code('5901234123457', format: BarcodeFormat.ean13),
      CodeOrigin.image,
    )!;
    expect((product.kind, product.title), ('product', '5901234123457'));

    final NewCode text = scannedCode(
      code('  LOT 42\nline two'),
      CodeOrigin.camera,
    )!;
    expect((text.kind, text.title), ('text', 'LOT 42'));
    expect(text.payload, '  LOT 42\nline two');
  });

  test('a one-time password keeps only who it is for', () {
    final NewCode otp = scannedCode(
      code('otpauth://totp/GitHub:anna?secret=JBSWY3DPEHPK3PXP&issuer=GitHub'),
      CodeOrigin.camera,
    )!;
    expect(otp.kind, 'otp');
    expect(otp.title, 'GitHub');
    expect(otp.payload, isEmpty);
  });

  test('binary codes keep their bytes', () {
    final NewCode binary = scannedCode(
      code(
        '',
        type: BarcodeContentType.binary,
        bytes: Uint8List.fromList(<int>[0, 159, 255]),
      ),
      CodeOrigin.camera,
    )!;
    expect(binary.kind, 'binary');
    expect(binary.bytes, <int>[0, 159, 255]);
  });

  test('a long title is cut by characters', () {
    final String title = codeTitle(code('👍' * 200));
    expect(title.runes.length, 120);
    expect(title, endsWith('…'));
  });

  group('a link', () {
    String title(String url) => codeTitle(code(url));

    test('to a website shows its host', () {
      expect(title('https://www.pub.dev/packages/flutter_zxing'), 'pub.dev');
    });

    test('to a service shows the user name, number or id', () {
      expect(title('https://t.me/durov'), 't.me/durov');
      expect(
        title('https://www.instagram.com/flutter.dev/'),
        'instagram.com/flutter.dev',
      );
      expect(title('https://wa.me/37491234567?text=Hi'), 'wa.me/37491234567');
      expect(title('https://x.com/FlutterDev'), 'x.com/FlutterDev');
      expect(
        title('https://www.youtube.com/@flutterdev'),
        'youtube.com/@flutterdev',
      );
      expect(
        title('https://signal.me/#p/+37491234567'),
        'signal.me/#p/+37491234567',
      );
      expect(
        title(
          'https://play.google.com/store/apps/details?id=dev.khoren.zxscanner',
        ),
        'play.google.com/dev.khoren.zxscanner',
      );
      expect(title('https://maps.apple.com/?q=Yerevan'), 'maps.apple.com');
    });

    test('kept as its host alone is shown with the user name', () {
      CodeRow row(String payload, String title, {String kind = 'url'}) =>
          CodeRow(
            id: 'a',
            createdAt: DateTime.utc(2026, 12, 12),
            updatedAt: DateTime.utc(2026, 12, 12),
            origin: CodeOrigin.created,
            format: 'qrCode',
            payload: payload,
            kind: kind,
            title: title,
            favourite: false,
          );
      expect(rowTitle(row('https://t.me/durov', 't.me')), 't.me/durov');
      expect(rowTitle(row('https://t.me/durov', 'Pavel')), 'Pavel');
      expect(rowTitle(row('https://pub.dev/x', 'pub.dev')), 'pub.dev');
      expect(rowTitle(row('t.me', 't.me', kind: 'text')), 't.me');
    });
  });
}
