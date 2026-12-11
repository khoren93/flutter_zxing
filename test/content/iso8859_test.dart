import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/src/content/iso8859.dart';

void main() {
  final List<int> upper = <int>[for (int b = 0xA0; b <= 0xFF; b++) b];

  test('every part maps each byte to one character', () {
    for (final int part in <int>[2, 4, 5, 7, 10, 15]) {
      final String text = decodeIso8859(upper, part)!;
      expect(text.runes.length, 96, reason: 'ISO 8859-$part');
      expect(text[0], ' ', reason: 'ISO 8859-$part');
    }
  });

  test('ASCII and the C1 controls are their own code points', () {
    final List<int> lower = <int>[for (int b = 0; b < 0xA0; b++) b];
    for (final int part in <int>[2, 4, 5, 7, 10, 15]) {
      expect(decodeIso8859(lower, part), String.fromCharCodes(lower));
    }
  });

  test('characters that tell the parts apart', () {
    String at(int byte, int part) => decodeIso8859(<int>[byte], part)!;
    expect(at(0xA3, 2), 'Ł');
    expect(at(0xFF, 2), '˙');
    expect(at(0xA2, 4), 'ĸ');
    expect(at(0xBD, 4), 'Ŋ');
    expect(at(0xB0, 5), 'А');
    expect(at(0xF0, 5), '№');
    expect(at(0xA4, 7), '€');
    expect(at(0xC1, 7), 'Α');
    expect(at(0xAF, 10), 'Ŋ');
    expect(at(0xFF, 10), 'ĸ');
    expect(at(0xA4, 15), '€');
    expect(at(0xBE, 15), 'Ÿ');
  });

  test('bytes ISO 8859-7 leaves undefined become U+FFFD', () {
    expect(decodeIso8859(<int>[0xAE, 0xD2, 0xFF], 7), '���');
  });

  test('other parts are not decoded', () {
    expect(decodeIso8859(<int>[0x41], 1), isNull);
    expect(decodeIso8859(<int>[0x41], 3), isNull);
  });
}
