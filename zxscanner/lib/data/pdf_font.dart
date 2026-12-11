import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';

import '../platform/pdf_font.dart';

/// The PDF font on this device: none until the user downloads it.
@immutable
final class PdfFontState {
  const PdfFontState({this.font, this.size = 0, this.downloading = false});

  /// The font, or `null` when it is not downloaded.
  final PdfFont? font;

  /// Its file size in bytes.
  final int size;

  /// Whether a download is under way.
  final bool downloading;
}

/// The downloaded PDF font, read from the store once.
final AsyncNotifierProvider<PdfFontNotifier, PdfFontState> pdfFontProvider =
    AsyncNotifierProvider<PdfFontNotifier, PdfFontState>(PdfFontNotifier.new);

/// Holds the [PdfFontState]: downloads and deletes the font.
class PdfFontNotifier extends AsyncNotifier<PdfFontState> {
  @override
  Future<PdfFontState> build() async {
    final PdfFontStore store = ref.watch(pdfFontStoreProvider);
    final Uint8List? bytes = await store.read();
    if (bytes == null) {
      return const PdfFontState();
    }
    try {
      return PdfFontState(font: PdfFont(bytes), size: bytes.length);
    } on Object {
      // A file that is not the font: gone, to be downloaded again.
      await store.delete();
      return const PdfFontState();
    }
  }

  /// Downloads the font and keeps it; only after the user agreed. Throws
  /// [PdfFontUnavailable] when it could not be downloaded.
  Future<PdfFont> download() async {
    final PdfFontState before = await future;
    if (before.font case final PdfFont font) {
      return font;
    }
    state = const AsyncData<PdfFontState>(PdfFontState(downloading: true));
    try {
      final Uint8List bytes = await ref.read(pdfFontSourceProvider).download();
      final PdfFont font = PdfFont(bytes);
      await ref.read(pdfFontStoreProvider).write(bytes);
      state = AsyncData<PdfFontState>(
        PdfFontState(font: font, size: bytes.length),
      );
      return font;
    } on Object {
      state = const AsyncData<PdfFontState>(PdfFontState());
      rethrow;
    }
  }

  /// Deletes the font: PDFs print `?` for those letters again.
  Future<void> delete() async {
    await ref.read(pdfFontStoreProvider).delete();
    state = const AsyncData<PdfFontState>(PdfFontState());
  }
}
