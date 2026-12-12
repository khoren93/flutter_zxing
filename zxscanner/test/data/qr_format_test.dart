import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/content.dart';
import 'package:zxscanner/data/code_picture.dart';
import 'package:zxscanner/data/qr_format.dart';

import '../features/result/support.dart' show code;

/// A version 3 QR code of `https://www.ysu.am/en/conference/AIConf26` with
/// error correction M, as another maker drew it: mask 5.
const List<String> _mask5 = <String>[
  '#######...#...#..##...#######',
  '#.....#.#.#.###.###.#.#.....#',
  '#.###.#.#...#.#....##.#.###.#',
  '#.###.#.#...##..##.##.#.###.#',
  '#.###.#...#.##.#####..#.###.#',
  '#.....#..##.###.##....#.....#',
  '#######.#.#.#.#.#.#.#.#######',
  '........#..##......##........',
  '#.....#.#######..#.#.##..###.',
  '#####...##.#..#..###.#.##.##.',
  '..#..##..#########..###......',
  '###......##.#.....#.##.#.#...',
  '#.#####.#.###.###..##.##....#',
  '###....#.#....#.#.#####.#..##',
  '.##...#.###..#.###..##.#.##..',
  '##.#...#...#..##..##.#.##.#.#',
  '.###.##.##...#...#.#...#.##..',
  '##.......##.#.##..##.####.###',
  '##...##....#...#.#.#..#..#..#',
  '#..#.#..#####...#...##.##....',
  '#.###.##..#.#..#.#.######.###',
  '........#....###....#...##...',
  '#######....#.########.#.###..',
  '#.....#..#####.#..###...#..#.',
  '#.###.#....#.#.##..#######.#.',
  '#.###.#...##...##.##...#.##.#',
  '#.###.#..#.##..#.....#######.',
  '#.....#..#.#..##.....#.#.##.#',
  '#######.#.....#..#.#.######..',
];

/// The same text, level and version as the library draws it: mask 1.
const List<String> _mask1 = <String>[
  '#######.#.#...#..##...#######',
  '#.....#...#..##.##..#.#.....#',
  '#.###.#.#.####..##....#.###.#',
  '#.###.#...#..##..###..#.###.#',
  '#.###.#....##.##..#.#.#.###.#',
  '#.....#.###..##.###...#.....#',
  '#######.#.#.#.#.#.#.#.#######',
  '...........#......###........',
  '#.#...##.#..#...#...#..#..#.#',
  '.#.#.....####...##.#####...##',
  '.#..#.####..#..#...#.#.#.##.#',
  '.##......##.........##.###...',
  '#.#####.#.###.###..##.##....#',
  '.##....#.#..#.#.#..####....##',
  '....####.#.#..##...#.##.....#',
  '.####..##.###..##..#####.....',
  '...##.##.###..#.#...#.#.....#',
  '.#.......##...##...#.###..###',
  '##...##....#...#.#.#..#..#..#',
  '...#.#..####....#.#.##.#.....',
  '##.#.##.#..######...######.#.',
  '........#.#.##.##.#.#...###.#',
  '#######.#.#....#..#.#.#.#...#',
  '#.....#..###.#.#...##...#..#.',
  '#.###.#....#.#.##..#######.#.',
  '#.###.#...###..##..#...####.#',
  '#.###.#.###.######.###..#..##',
  '#.....#..####..##.#.######...',
  '#######.#.##.#..#...##..#...#',
];

Uint8List _modules(List<String> rows) => Uint8List.fromList(<int>[
  for (final String row in rows)
    ...row.split('').map((String m) => m == '#' ? 1 : 0),
]);

void main() {
  test('reads the mask of a QR code from its modules', () {
    expect(qrMask(29, 29, _modules(_mask5)), 5);
    expect(qrMask(29, 29, _modules(_mask1)), 1);
  });

  test('one copy of the format information is enough', () {
    final Uint8List m = _modules(_mask5);
    // Breaks the copy around the top-left finder.
    for (int col = 0; col <= 5; col++) {
      m[8 * 29 + col] ^= 1;
    }
    expect(qrMask(29, 29, m), 5);
  });

  test('none for what is not a QR code', () {
    expect(qrMask(29, 30, Uint8List(29 * 30)), isNull);
    expect(qrMask(20, 20, Uint8List(400)), isNull);
  });

  test('from the modules History kept', () {
    final Uint8List kept = ModulePicture(29, 29, _modules(_mask5)).bytes;
    final Barcode qr = code('x');
    expect(qrMaskOf(qr, kept), 5);
    expect(qrMaskOf(code('x', format: BarcodeFormat.dataMatrix), kept), isNull);
    expect(qrMaskOf(qr, null), isNull);
  });
}
