import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/features/result/batch_page.dart';
import 'package:zxscanner/features/result/result_card.dart';
import 'package:zxscanner/features/result/result_code.dart';

CodeRow _row({
  String id = 'a',
  String format = 'qrCode',
  String payload = '',
  String kind = 'text',
  Uint8List? bytes,
}) => CodeRow(
  id: id,
  createdAt: DateTime.utc(2026, 12, 11),
  updatedAt: DateTime.utc(2026, 12, 11),
  origin: CodeOrigin.camera,
  format: format,
  payload: payload,
  bytes: bytes,
  kind: kind,
  title: '',
  favourite: false,
);

ResultPlatform _on(TargetPlatform platform, {bool web = false}) =>
    ResultPlatform(
      platform: platform,
      isWeb: web,
      canShare: true,
      canJoinWifi: false,
    );

void main() {
  group('field formatting', () {
    test('groups long numbers in fours', () {
      expect(
        groupedInFours('DE71 1102 2033 0123456789'),
        'DE71 1102 2033 0123 4567 89',
      );
      expect(groupedInFours('abc'), 'abc');
      expect(groupedInFours(''), '');
    });

    test('writes bytes as hex and cuts long ones', () {
      expect(hexBytes(<int>[0, 15, 255]), '00 0F FF');
      expect(hexBytes(<int>[1, 2, 3, 4], max: 2), '01 02 …');
      expect(hexBytes(<int>[1, 2], max: 2), '01 02');
    });

    test('writes a point with its hemispheres', () {
      expect(coordinates(40.1772, 44.5035), '40.1772° N, 44.5035° E');
      expect(coordinates(-33.8688, -151.2093), '33.8688° S, 151.2093° W');
    });

    test('checks GTIN check digits', () {
      expect(gtinCheckDigitValid('4006381333931'), isTrue);
      expect(gtinCheckDigitValid('4006381333932'), isFalse);
      expect(gtinCheckDigitValid('09506000134352'), isTrue);
      expect(gtinCheckDigitValid('96385074'), isTrue);
      expect(gtinCheckDigitValid('12ab'), isFalse);
    });
  });

  group('links out', () {
    test('a search goes to a private search engine', () {
      final Uri uri = searchUri('LX 423');
      expect(uri.host, 'duckduckgo.com');
      expect(uri.queryParameters['q'], 'LX 423');
    });

    test('a place opens in the maps of each system', () {
      const GeoContent geo = GeoContent(latitude: 40.1772, longitude: 44.5035);
      expect(mapsUri(geo, _on(TargetPlatform.iOS)).host, 'maps.apple.com');
      expect(mapsUri(geo, _on(TargetPlatform.android)).scheme, 'geo');
      expect(
        mapsUri(geo, _on(TargetPlatform.windows)).host,
        'www.openstreetmap.org',
      );
      // A browser on an iPhone has no system maps to hand it to.
      expect(
        mapsUri(geo, _on(TargetPlatform.iOS, web: true)).host,
        'www.openstreetmap.org',
      );
    });

    test('directions lead to the place in the maps of each system', () {
      const GeoContent geo = GeoContent(latitude: 40.1772, longitude: 44.5035);
      final Uri apple = directionsUri(geo, _on(TargetPlatform.macOS));
      expect(apple.host, 'maps.apple.com');
      expect(apple.queryParameters['daddr'], '40.1772,44.5035');
      final Uri android = directionsUri(geo, _on(TargetPlatform.android));
      expect(android.path, '/maps/dir/');
      expect(android.queryParameters['destination'], '40.1772,44.5035');
      final Uri other = directionsUri(geo, _on(TargetPlatform.linux));
      expect(other.host, 'www.openstreetmap.org');
      expect(other.queryParameters['to'], '40.1772,44.5035');
    });
  });

  group('codes from History', () {
    test('are read again from their text', () {
      final ResultCode code = ResultCode.stored(
        _row(payload: 'WIFI:S:Home;T:WPA;P:secret;;', kind: 'wifi'),
      );
      expect(code.barcode.format, BarcodeFormat.qrCode);
      expect(code.content, isA<WifiContent>());
      expect(code.otpWithoutSecret, isFalse);
    });

    test('GS1 is read from its human readable text', () {
      final ResultCode code = ResultCode.stored(
        _row(
          format: 'dataMatrix',
          payload: '(01)09506000134352(10)ABC',
          kind: 'gs1',
        ),
      );
      expect(code.content, isA<Gs1Content>());
    });

    test('binary data keeps its bytes', () {
      final ResultCode code = ResultCode.stored(
        _row(kind: 'binary', bytes: Uint8List.fromList(<int>[0, 0x9F, 0xFF])),
      );
      expect(code.content, isA<BinaryContent>());
      expect(code.barcode.bytes, <int>[0, 0x9F, 0xFF]);
    });

    test('a product keeps its format', () {
      final ResultCode code = ResultCode.stored(
        _row(format: 'ean13', payload: '4006381333931', kind: 'product'),
      );
      expect(code.barcode.format, BarcodeFormat.ean13);
      expect(code.content, isA<ProductContent>());
    });

    test('a one-time password is kept without its secret', () {
      final ResultCode code = ResultCode.stored(_row(kind: 'otp'));
      expect(code.otpWithoutSecret, isTrue);
    });

    test('an unknown format stays unknown', () {
      expect(barcodeOfRow(_row(format: 'gone')).format, BarcodeFormat.unknown);
    });
  });

  group('batches', () {
    test('count repeats and keep the order of the newest scan', () {
      final List<BatchItem> items = batchItems(<CodeRow>[
        _row(id: '4', payload: 'B'),
        _row(id: '3', payload: 'A'),
        _row(id: '2', payload: 'B'),
        _row(id: '1', payload: 'C'),
      ]);
      expect(
        <String>[for (final BatchItem i in items) i.row.id],
        <String>['4', '3', '1'],
      );
      expect(<int>[for (final BatchItem i in items) i.count], <int>[2, 1, 1]);
      expect(batchText(items), 'B\nA\nC');
    });

    test('the same text in two formats is two codes', () {
      final List<BatchItem> items = batchItems(<CodeRow>[
        _row(id: '2', payload: '123', format: 'code128'),
        _row(id: '1', payload: '123'),
      ]);
      expect(items, hasLength(2));
    });

    test('codes without text stay apart and are not copied', () {
      final List<BatchItem> items = batchItems(<CodeRow>[
        _row(id: '2', kind: 'otp'),
        _row(id: '1', kind: 'otp'),
      ]);
      expect(items, hasLength(2));
      expect(batchText(items), isEmpty);
    });
  });
}
