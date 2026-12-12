import 'dart:typed_data';

import 'package:flutter_zxing/content.dart';

import 'code_picture.dart';

/// The mask of a QR code, 0 to 7: one of the eight patterns laid over its
/// modules so that they have no large blocks of one colour. The maker of the
/// code picks it, so one text makes different pictures in different makers.
///
/// Read from the format information beside the finder patterns, from the
/// modules the reader sampled: those of a code just read ([barcode]'s
/// symbol), or those History kept ([picture], `Codes.picture`). `null` for
/// other formats, without modules, or when neither copy of the format
/// information can be told.
int? qrMaskOf(Barcode barcode, Uint8List? picture) {
  if (barcode.format != BarcodeFormat.qrCode) {
    return null;
  }
  final BarcodeSymbol? symbol = barcode.symbol;
  if (symbol != null) {
    return qrMask(symbol.width, symbol.height, symbol.modules);
  }
  return switch (CodePicture.read(picture)) {
    final ModulePicture p => qrMask(p.width, p.height, p.modules),
    _ => null,
  };
}

/// The mask of the QR code of [modules] ([width] × [height], one byte a
/// module, row by row, non-zero dark); `null` when it is not one.
int? qrMask(int width, int height, Uint8List modules) {
  if (width != height || width < 21 || (width - 17) % 4 != 0) {
    return null;
  }
  final int n = width;
  int bit(int row, int col) => modules[row * n + col] != 0 ? 1 : 0;
  int read(List<(int, int)> at) {
    int v = 0;
    for (final (int row, int col) in at) {
      v = v << 1 | bit(row, col);
    }
    return v;
  }

  // The two copies, in the order of ISO/IEC 18004 (as zxing reads them).
  final int first = read(<(int, int)>[
    for (int col = 0; col <= 5; col++) (8, col),
    (8, 7),
    (8, 8),
    (7, 8),
    for (int row = 5; row >= 0; row--) (row, 8),
  ]);
  final int second = read(<(int, int)>[
    for (int row = n - 1; row >= n - 7; row--) (row, 8),
    for (int col = n - 8; col < n; col++) (8, col),
  ]);
  int? best;
  int least = 4; // A copy with more than 3 wrong bits is not told.
  for (int data = 0; data < 32; data++) {
    final int word = _formatWord(data);
    for (final int copy in <int>[first, second]) {
      final int wrong = _bits(word ^ copy);
      if (wrong < least) {
        least = wrong;
        best = data;
      }
    }
  }
  return best == null ? null : best & 7;
}

/// The 15 bits of format information that carry [data] (the error
/// correction level and the mask), with their BCH bits and the XOR mask.
int _formatWord(int data) {
  int v = data << 10;
  for (int i = 14; i >= 10; i--) {
    if (v >> i & 1 != 0) {
      v ^= 0x537 << (i - 10);
    }
  }
  return (data << 10 | v) ^ 0x5412;
}

int _bits(int v) {
  int count = 0;
  for (; v != 0; v &= v - 1) {
    count++;
  }
  return count;
}
