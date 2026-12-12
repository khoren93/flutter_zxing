import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/content.dart';
import 'package:zxscanner/data/code_details.dart';
import 'package:zxscanner/data/db/tables.dart';
import 'package:zxscanner/data/scanned.dart';

const BarcodePosition _nowhere = BarcodePosition(
  topLeft: Offset.zero,
  topRight: Offset.zero,
  bottomRight: Offset.zero,
  bottomLeft: Offset.zero,
);

Barcode _plain(String text) => Barcode(
  format: BarcodeFormat.qrCode,
  text: text,
  bytes: Uint8List.fromList(utf8.encode(text)),
  position: _nowhere,
);

void main() {
  test('everything the engine told comes back', () {
    final Barcode read = Barcode(
      format: BarcodeFormat.qrCode,
      text: 'Part',
      bytes: Uint8List.fromList(utf8.encode('Part')),
      position: _nowhere,
      rotation: 270,
      isMirrored: true,
      isInverted: true,
      version: '7',
      ecLevel: 'H',
      symbologyIdentifier: ']Q2',
      sequence: const BarcodeSequence(index: 2, size: 4, id: 'set-1'),
    );
    final String details = codeDetailsOf(read);
    final Barcode back = withCodeDetails(_plain('Part'), details);
    expect(back.rotation, 270);
    expect(back.isMirrored, isTrue);
    expect(back.isInverted, isTrue);
    expect(back.version, '7');
    expect(back.ecLevel, 'H');
    expect(back.symbologyIdentifier, ']Q2');
    expect(
      back.sequence,
      const BarcodeSequence(index: 2, size: 4, id: 'set-1'),
    );
    expect(codeDetailsOf(back), details);
  });

  test('defaults are left out, the rotation always kept', () {
    expect(codeDetailsOf(_plain('a')), '{"rotation":0}');
    final Barcode back = withCodeDetails(_plain('a'), '{"rotation":0}');
    expect(
      (back.rotation, back.isMirrored, back.version, back.sequence),
      (0, false, null, null),
    );
  });

  test('none, broken or wrong values leave the barcode as it is', () {
    final Barcode plain = _plain('a');
    expect(withCodeDetails(plain, null), same(plain));
    expect(withCodeDetails(plain, 'not json'), same(plain));
    expect(withCodeDetails(plain, '[1]'), same(plain));
    final Barcode odd = withCodeDetails(
      plain,
      '{"rotation":"90","version":4,"aim":null,"sequence":{"index":1},'
      '"future":true}',
    );
    expect(
      (odd.rotation, odd.version, odd.symbologyIdentifier, odd.sequence),
      (0, null, '', null),
    );
  });

  test('a scan keeps what the engine told', () {
    final Barcode read = Barcode(
      format: BarcodeFormat.qrCode,
      text: 'Hello',
      bytes: Uint8List.fromList(utf8.encode('Hello')),
      position: _nowhere,
      version: '1',
      ecLevel: 'L',
    );
    expect(
      scannedCode(read, CodeOrigin.camera)!.details,
      '{"rotation":0,"version":"1","ecLevel":"L"}',
    );
  });
}
