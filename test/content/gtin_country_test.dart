// The country of a GTIN's GS1 prefix: the same as zxing-cpp's
// GTIN::LookupCountryIdentifier for every case of its own tests, from the
// same table, and a GTIN-8 inside a GTIN-14 too.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:flutter_zxing/src/content/gtin_table.g.dart';

const String _engine = 'third_party/zxing-cpp';

BarcodeContent _read(String text, BarcodeFormat format) => Barcode(
  format: format,
  text: text,
  bytes: Uint8List.fromList(utf8.encode(text)),
  position: const BarcodePosition(
    topLeft: Offset.zero,
    topRight: Offset.zero,
    bottomRight: Offset.zero,
    bottomLeft: Offset.zero,
  ),
).content;

String? _country(String text, BarcodeFormat format) =>
    (_read(text, format) as ProductContent).country;

void main() {
  test("the table is zxing-cpp's (make sources)", () {
    final String source = File('$_engine/core/src/GTIN.cpp').readAsStringSync();
    final String table = source
        .substring(source.indexOf('COUNTRIES[] = {'))
        .split('};')
        .first
        .split('\n')
        .where((String line) => !line.trimLeft().startsWith('//'))
        .join('\n');
    expect(<(int, int, String)>[
      for (final RegExpMatch m in RegExp(
        r'\{\s*(\d+),\s*(\d+),\s*"([A-Z]{2})"\s*\}',
      ).allMatches(table))
        (int.parse(m[1]!), int.parse(m[2]!), m[3]!),
    ], gtinCountries);
  });

  test("every case of zxing-cpp's GTINTest", () {
    final String source = File(
      '$_engine/test/unit/GTINTest.cpp',
    ).readAsStringSync();
    final RegExp lookup = RegExp(
      r'^\s*EXPECT_(?:EQ|TRUE)\(LookupCountryIdentifier\("([\d ]+)"'
      r'(?:, (format|BarcodeFormat::\w+))?\)(?:, "([A-Z]{2})"\)|\.empty\(\)\))',
      multiLine: true,
    );
    final List<RegExpMatch> cases = lookup.allMatches(source).toList();
    expect(cases.length, greaterThan(150));
    final List<String> notUpcE = <String>[];
    for (final RegExpMatch m in cases) {
      final String text = m[1]!;
      final String number = text.split(' ').first;
      // The EAN-8 test names its format once, as `format`.
      final bool ean8 =
          m[2] == 'BarcodeFormat::EAN8' ||
          (m[2] == 'format' &&
              source.lastIndexOf('TEST(', m.start) ==
                  source.indexOf('TEST(GTINTest, CountryIdentifierEAN8)'));
      final String? expected = m[3];
      final String? actual;
      switch (number.length) {
        case 14:
          actual = Gs1Content(<String, String>{'01': number}).country;
        case 13:
          actual = _country(text, BarcodeFormat.ean13);
        case 12:
          actual = _country(text, BarcodeFormat.upcA);
        case 8 when ean8:
          actual = _country(text, BarcodeFormat.ean8);
        case 8:
          // zxing-cpp also looks up 8 digits that no UPC-E holds (number
          // system 2 to 9): they are no product here.
          if (_read(text, BarcodeFormat.upcE) is! ProductContent) {
            notUpcE.add(number);
            continue;
          }
          actual = _country(text, BarcodeFormat.upcE);
        default:
          fail('$text: unexpected length');
      }
      expect(actual, expected, reason: text);
    }
    expect(
      notUpcE.every((String n) => !n.startsWith('0') && !n.startsWith('1')),
      isTrue,
    );
  });

  group('products', () {
    test('the country of the prefix', () {
      expect(_country('5901234123457', BarcodeFormat.ean13), 'PL');
      expect(_country('4850001234569', BarcodeFormat.ean13), 'AM');
      expect(_country('4600682000017', BarcodeFormat.ean13), 'RU');
      expect(_country('036000291452', BarcodeFormat.upcA), 'US');
      expect(_country('01234565', BarcodeFormat.upcE), 'US');
      expect(_country('59001270', BarcodeFormat.ean8), 'PL');
      expect(_country('5901234123457 12', BarcodeFormat.ean13), 'PL');
    });

    test('no country', () {
      // Store and variable weight codes.
      expect(_country('2001234567893', BarcodeFormat.ean13), isNull);
      expect(_country('0212345678904', BarcodeFormat.ean13), isNull);
      expect(_country('20123451', BarcodeFormat.ean8), isNull);
      // Books and periodicals.
      final ProductContent book =
          _read('9780306406157', BarcodeFormat.ean13) as ProductContent;
      expect(book.isbn13, isNotNull);
      expect(book.country, isNull);
      expect(_country('9791234567896', BarcodeFormat.ean13), isNull);
      expect(_country('9770317847001', BarcodeFormat.ean13), isNull);
      // Refunds and coupons.
      expect(_country('9801234567897', BarcodeFormat.ean13), isNull);
      expect(_country('9811234567896', BarcodeFormat.ean13), isNull);
      expect(_country('9912345678901', BarcodeFormat.ean13), isNull);
      // Unassigned.
      expect(_country('1401234567898', BarcodeFormat.ean13), isNull);
    });

    test('by hand, from the GTIN', () {
      expect(
        const ProductContent(
          gtin: '05901234123457',
          number: '5901234123457',
          raw: '5901234123457',
        ).country,
        'PL',
      );
      expect(
        const ProductContent(gtin: '', number: '', raw: '').country,
        isNull,
      );
    });
  });

  group('GS1', () {
    test('the country of the GTIN (AI 01)', () {
      expect(_gs1('010590123412345717261231').country, 'PL');
      // A carton of the same item: the indicator digit in front.
      expect(_gs1('0115901234123454').country, 'PL');
      expect(_gs1('00159012341234567896').country, isNull);
    });

    test('a GTIN-8 inside a GTIN-14 is an EAN-8', () {
      expect(_gs1('0100000059001270').country, 'PL');
      expect(_gs1('0110000059001277').country, 'PL');
      expect(_gs1('0100000020123451').country, isNull);
    });
  });
}

/// GS1 data as the engine gives its bytes: element strings, `|` for the
/// GS separator.
Gs1Content _gs1(String raw) =>
    Barcode(
          format: BarcodeFormat.dataMatrix,
          text: '',
          bytes: latin1.encode(raw.replaceAll('|', '\x1D')),
          position: const BarcodePosition(
            topLeft: Offset.zero,
            topRight: Offset.zero,
            bottomRight: Offset.zero,
            bottomLeft: Offset.zero,
          ),
          contentType: BarcodeContentType.gs1,
        ).content
        as Gs1Content;
