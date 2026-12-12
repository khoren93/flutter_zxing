import 'dart:convert';

import 'package:flutter_zxing/content.dart';

/// What the engine told of a code when it read it, as History keeps it in
/// `codes.details`: one JSON object, a key whose value is the default left
/// out, and readers skip keys they do not know.
///
/// ```json
/// {
///   "rotation": 90,                  // degrees, always there
///   "version": "4",                  // the symbol version
///   "ecLevel": "M",                  // the error correction level
///   "aim": "]Q1",                    // the AIM symbology identifier
///   "mirrored": true,
///   "inverted": true,                // light modules on dark
///   "sequence": {"index": 0, "size": 3, "id": "…"}  // structured append
/// }
/// ```
String codeDetailsOf(Barcode barcode) => jsonEncode(<String, Object?>{
  'rotation': barcode.rotation,
  'version': ?barcode.version,
  'ecLevel': ?barcode.ecLevel,
  if (barcode.symbologyIdentifier.isNotEmpty)
    'aim': barcode.symbologyIdentifier,
  if (barcode.isMirrored) 'mirrored': true,
  if (barcode.isInverted) 'inverted': true,
  if (barcode.sequence case final BarcodeSequence s)
    'sequence': <String, Object?>{
      'index': s.index,
      'size': s.size,
      if (s.id.isNotEmpty) 'id': s.id,
    },
});

/// [details] (`codeDetailsOf`) as a JSON object; `null` without them, or
/// for text that is not one.
Map<String, Object?>? codeDetailsJson(String? details) {
  if (details == null) {
    return null;
  }
  try {
    return switch (jsonDecode(details)) {
      final Map<String, Object?> json => json,
      _ => null,
    };
  } on FormatException {
    return null;
  }
}

/// [barcode] with the [details] History kept of it (`codeDetailsOf`);
/// [barcode] itself without them. Values of the wrong type are left out.
Barcode withCodeDetails(Barcode barcode, String? details) {
  final Map<String, Object?>? json = codeDetailsJson(details);
  if (json == null) {
    return barcode;
  }
  return Barcode(
    format: barcode.format,
    text: barcode.text,
    bytes: barcode.bytes,
    position: barcode.position,
    contentType: barcode.contentType,
    rotation: switch (json['rotation']) {
      final int r => r,
      _ => barcode.rotation,
    },
    isMirrored: json['mirrored'] == true,
    isInverted: json['inverted'] == true,
    ecLevel: _text(json['ecLevel']) ?? barcode.ecLevel,
    version: _text(json['version']) ?? barcode.version,
    symbologyIdentifier: _text(json['aim']) ?? barcode.symbologyIdentifier,
    sequence: switch (json['sequence']) {
      {'index': final int index, 'size': final int size} &&
          final Map<String, Object?> s =>
        BarcodeSequence(index: index, size: size, id: _text(s['id']) ?? ''),
      _ => barcode.sequence,
    },
    error: barcode.error,
    symbol: barcode.symbol,
  );
}

String? _text(Object? json) => json is String ? json : null;
