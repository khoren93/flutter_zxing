import 'package:flutter/services.dart';
import 'package:flutter_zxing/scanner.dart';

/// A QR code of [text], as a scanner reports it.
Barcode qr(String text) => Barcode(
  format: BarcodeFormat.qrCode,
  text: text,
  bytes: Uint8List.fromList(text.codeUnits),
  position: const BarcodePosition(
    topLeft: Offset.zero,
    topRight: Offset(10, 0),
    bottomRight: Offset(10, 10),
    bottomLeft: Offset(0, 10),
  ),
);
