import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:zxscanner/platform/code_maker.dart';

import 'codes.dart';

/// [CodeMaker] without the engine: every code is a blank 21 × 21 matrix,
/// and a "picture" is the payload's text, read back as it was written
/// unless [unreadable].
class FakeCodeMaker implements CodeMaker {
  /// The specs encoded, in order.
  final List<CodeSpec> encoded = <CodeSpec>[];

  /// Payloads the writer refuses, as a format that cannot hold them.
  final Set<String> refused = <String>{};

  /// Pictures read back as nothing.
  bool unreadable = false;

  @override
  Future<BarcodeSymbol> encode(CodeSpec spec, BarcodeStyle style) async {
    encoded.add(spec);
    if (refused.contains(spec.payload)) {
      throw const BarcodeWriteException('Data too long');
    }
    return BarcodeSymbol(
      format: spec.format,
      width: 21,
      height: 21,
      modules: Uint8List(21 * 21),
      quietZone: 1,
      text: spec.payload,
    );
  }

  @override
  Future<Uint8List> png(
    BarcodeSymbol symbol,
    BarcodeStyle style,
    int size,
  ) async => Uint8List.fromList(utf8.encode(symbol.text ?? ''));

  @override
  Future<String> svg(BarcodeSymbol symbol, BarcodeStyle style) async =>
      '<svg>${symbol.text}</svg>';

  @override
  Future<Uint8List> pdf(
    BarcodeSymbol symbol,
    BarcodeStyle style, {
    double? width,
    PaperSize? paper,
  }) async => Uint8List.fromList(utf8.encode('%PDF ${symbol.text}'));

  @override
  Future<Barcode?> read(Uint8List png) async =>
      unreadable ? null : qr(utf8.decode(png));
}
