import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';

/// What a made code holds: text or bytes in a format.
@immutable
final class CodeSpec {
  const CodeSpec({
    required this.format,
    this.payload,
    this.bytes,
    this.gs1 = false,
    this.errorCorrection,
    this.mask,
  });

  final BarcodeFormat format;
  final String? payload;
  final Uint8List? bytes;
  final bool gs1;
  final ErrorCorrection? errorCorrection;

  /// The QR mask, 0 to 7; `null` lets the library pick the best.
  final int? mask;

  /// This code with [errorCorrection] when it has none of its own (a
  /// standard's, like EPC's M).
  CodeSpec withErrorCorrection(ErrorCorrection? level) =>
      errorCorrection != null || level == null
      ? this
      : CodeSpec(
          format: format,
          payload: payload,
          bytes: bytes,
          gs1: gs1,
          errorCorrection: level,
          mask: mask,
        );

  BarcodeWriter get writer => BarcodeWriter(
    format,
    gs1: gs1,
    errorCorrection: format.hasErrorCorrection ? errorCorrection : null,
    zxingOptions: mask != null && format == BarcodeFormat.qrCode
        ? 'dataMask=$mask'
        : null,
  );

  @override
  bool operator ==(Object other) =>
      other is CodeSpec &&
      other.format == format &&
      other.payload == payload &&
      listEquals(other.bytes, bytes) &&
      other.gs1 == gs1 &&
      other.errorCorrection == errorCorrection &&
      other.mask == mask;

  @override
  int get hashCode => Object.hash(
    format,
    payload,
    bytes == null ? null : Object.hashAll(bytes!),
    gs1,
    errorCorrection,
    mask,
  );
}

/// Makes codes with the library's engine: encodes, draws as PNG, SVG and
/// PDF, and reads a picture back. Tests put a fake in its place, so widget
/// tests need no engine.
abstract interface class CodeMaker {
  /// Throws `BarcodeWriteException` when the format cannot hold [spec].
  Future<BarcodeSymbol> encode(CodeSpec spec, BarcodeStyle style);

  Future<Uint8List> png(BarcodeSymbol symbol, BarcodeStyle style, int size);

  Future<String> svg(BarcodeSymbol symbol, BarcodeStyle style);

  /// A page [width] mm wide around the code, or a sheet of [paper] with
  /// the code [width] mm wide in its middle.
  Future<Uint8List> pdf(
    BarcodeSymbol symbol,
    BarcodeStyle style, {
    double? width,
    PaperSize? paper,
  });

  /// The code in a picture, or `null`.
  Future<Barcode?> read(Uint8List png);

  /// The first of [items] that [writer] cannot encode, or `null` when all
  /// can.
  Future<BarcodeItemIssue?> checkItems(
    BarcodeWriter writer,
    List<String> items,
  );

  /// [items] on a sheet of labels as one PDF, the captions in [font] when
  /// given; [onProgress] after each page. Throws `BarcodeWriteException`
  /// for an item that cannot be encoded and `ArgumentError` when the
  /// labels leave no room.
  Future<Uint8List> labelSheetPdf(
    BarcodeLabelSheet sheet,
    List<String> items, {
    void Function(int done, int total)? onProgress,
    PdfFont? font,
  });
}

/// [CodeMaker] with the library.
class LibraryCodeMaker implements CodeMaker {
  const LibraryCodeMaker();

  @override
  Future<BarcodeSymbol> encode(CodeSpec spec, BarcodeStyle style) {
    final Uint8List? bytes = spec.bytes;
    return bytes != null
        ? style.encodeBytes(bytes, writer: spec.writer)
        : style.encode(spec.payload ?? '', writer: spec.writer);
  }

  @override
  Future<Uint8List> png(BarcodeSymbol symbol, BarcodeStyle style, int size) =>
      style.toPng(symbol, size: size);

  @override
  Future<String> svg(BarcodeSymbol symbol, BarcodeStyle style) =>
      style.toSvg(symbol, size: 1024);

  @override
  Future<Uint8List> pdf(
    BarcodeSymbol symbol,
    BarcodeStyle style, {
    double? width,
    PaperSize? paper,
  }) => style.toPdf(symbol, width: width, paper: paper);

  @override
  Future<Barcode?> read(Uint8List png) => const BarcodeReader().read(png);

  @override
  Future<BarcodeItemIssue?> checkItems(
    BarcodeWriter writer,
    List<String> items,
  ) => writer.checkItems(items);

  @override
  Future<Uint8List> labelSheetPdf(
    BarcodeLabelSheet sheet,
    List<String> items, {
    void Function(int done, int total)? onProgress,
    PdfFont? font,
  }) => sheet.pdf(items, onProgress: onProgress, font: font);
}

/// The app's [CodeMaker]; tests override it.
final Provider<CodeMaker> codeMakerProvider = Provider<CodeMaker>(
  (Ref ref) => const LibraryCodeMaker(),
);
