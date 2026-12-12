import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:zxscanner/platform/code_maker.dart';

import 'codes.dart';

/// [CodeMaker] without the engine: every code is a blank 21 × 21 matrix,
/// and a "picture" is the payload's text (bytes in base64 after `bytes:`),
/// read back as it was written unless [unreadable].
class FakeCodeMaker implements CodeMaker {
  /// The specs encoded, in order.
  final List<CodeSpec> encoded = <CodeSpec>[];

  /// Payloads the writer refuses, as a format that cannot hold them.
  final Set<String> refused = <String>{};

  /// Pictures read back as nothing.
  bool unreadable = false;

  /// The styles of the PNGs, SVGs and PDFs made, in order.
  final List<(String, BarcodeStyle)> drawn = <(String, BarcodeStyle)>[];

  /// The label sheets made, with their items.
  final List<(BarcodeLabelSheet, List<String>)> sheets =
      <(BarcodeLabelSheet, List<String>)>[];

  /// The font of each label sheet's captions, `null` for Courier.
  final List<PdfFont?> sheetFonts = <PdfFont?>[];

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
      text: switch (spec.bytes) {
        final Uint8List bytes => 'bytes:${base64Encode(bytes)}',
        null => spec.payload,
      },
      // As the engine: the writer's level, else what a logo needs, else M.
      errorCorrection: spec.format == BarcodeFormat.qrCode
          ? spec.errorCorrection ??
                style.logo?.neededErrorCorrection ??
                ErrorCorrection.medium
          : null,
    );
  }

  @override
  Future<Uint8List> png(
    BarcodeSymbol symbol,
    BarcodeStyle style,
    int size,
  ) async {
    drawn.add(('png', style));
    return Uint8List.fromList(utf8.encode(symbol.text ?? ''));
  }

  @override
  Future<String> svg(BarcodeSymbol symbol, BarcodeStyle style) async {
    drawn.add(('svg', style));
    return '<svg>${symbol.text}</svg>';
  }

  @override
  Future<Uint8List> pdf(
    BarcodeSymbol symbol,
    BarcodeStyle style, {
    double? width,
    PaperSize? paper,
  }) async {
    drawn.add(('pdf', style));
    return Uint8List.fromList(utf8.encode('%PDF ${symbol.text}'));
  }

  @override
  Future<Barcode?> read(Uint8List png) async {
    if (unreadable) {
      return null;
    }
    final String text = utf8.decode(png);
    if (text.startsWith('bytes:')) {
      final Barcode code = qr('');
      return Barcode(
        format: code.format,
        text: '',
        bytes: base64Decode(text.substring(6)),
        position: code.position,
      );
    }
    return qr(text);
  }

  /// The first item in [refused] is the one the writer cannot encode.
  @override
  Future<BarcodeItemIssue?> checkItems(
    BarcodeWriter writer,
    List<String> items,
  ) async {
    for (int i = 0; i < items.length; i++) {
      if (refused.contains(items[i])) {
        return BarcodeItemIssue(i, items[i], 'does not fit');
      }
    }
    return null;
  }

  /// A "PDF" naming the grid and the items.
  @override
  Future<Uint8List> labelSheetPdf(
    BarcodeLabelSheet sheet,
    List<String> items, {
    void Function(int done, int total)? onProgress,
    PdfFont? font,
  }) async {
    sheets.add((sheet, items));
    sheetFonts.add(font);
    for (final String item in items) {
      if (refused.contains(item)) {
        throw BarcodeWriteException('Item "$item" cannot be encoded');
      }
    }
    onProgress?.call(items.length, items.length);
    return Uint8List.fromList(
      utf8.encode(
        '%PDF labels ${sheet.columns}x${sheet.rows} ${items.join(',')}',
      ),
    );
  }
}
