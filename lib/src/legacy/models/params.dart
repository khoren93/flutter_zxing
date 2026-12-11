import 'dart:core';

import 'format.dart';
import 'image_format.dart';

// Represents the parameters for decoding a barcode
@Deprecated(
  'Use ReaderOptions and BarcodeReader.formats instead. Will be removed in a '
  'future major version.',
)
class DecodeParams {
  @Deprecated(
    'Use ReaderOptions and BarcodeReader.formats instead. Will be removed in a '
    'future major version.',
  )
  DecodeParams({
    this.imageFormat = ImageFormat.lum,
    this.format = Format.any,
    this.width = 0,
    this.height = 0,
    this.cropLeft = 0,
    this.cropTop = 0,
    this.cropWidth = 0,
    this.cropHeight = 0,
    this.tryHarder = false,
    this.tryRotate = true,
    this.tryInverted = false,
    this.tryDownscale = false,
    this.maxNumberOfSymbols = 10,
    this.maxSize = 768,
    this.isMultiScan = false,
  });

  int imageFormat; // The image format of the image. The default is lum.
  int
  format; // Specify a set of BarcodeFormats that should be searched for, the default is all supported formats.
  int width; // The width of the image to scan, in pixels.
  int height; // The height of the image to scan, in pixels.
  // The area of the image to scan, in pixels: for readBarcode, readBarcodes
  // and camera frames. Since 4.0, image files and URLs (readBarcodeImage*,
  // readBarcodesImage*) are read whole.
  int cropLeft; // The left of the area of the image to scan, in pixels.
  int cropTop; // The top of the area of the image to scan, in pixels.
  int
  cropWidth; // The width of the area of the image to scan, in pixels. If 0, the entire image width is used.
  int
  cropHeight; // The height of the area of the image to scan, in pixels. If 0, the entire image height is used.
  bool tryHarder; // Spend more time to try to find a barcode
  bool tryRotate; // Try to detect rotated code
  bool tryInverted; // Try to detect inverted code
  bool tryDownscale; // try detecting code in downscaled images.
  int
  maxNumberOfSymbols; // The maximum number of symbols (barcodes) to detect / look for in the image with ReadBarcodes
  int
  maxSize; // Since 4.0 image files are read at full resolution: any value above 0 turns on tryDownscale for them, the size itself is not used. Default is 768.
  bool isMultiScan; // Whether to scan multiple barcodes

  /// Returns a copy of these params with the given fields replaced.
  ///
  /// Used to apply the decoded image size without mutating the instance the
  /// caller passed in, so a single [DecodeParams] can safely be reused.
  DecodeParams copyWith({
    int? imageFormat,
    int? format,
    int? width,
    int? height,
    int? cropLeft,
    int? cropTop,
    int? cropWidth,
    int? cropHeight,
    bool? tryHarder,
    bool? tryRotate,
    bool? tryInverted,
    bool? tryDownscale,
    int? maxNumberOfSymbols,
    int? maxSize,
    bool? isMultiScan,
  }) => DecodeParams(
    imageFormat: imageFormat ?? this.imageFormat,
    format: format ?? this.format,
    width: width ?? this.width,
    height: height ?? this.height,
    cropLeft: cropLeft ?? this.cropLeft,
    cropTop: cropTop ?? this.cropTop,
    cropWidth: cropWidth ?? this.cropWidth,
    cropHeight: cropHeight ?? this.cropHeight,
    tryHarder: tryHarder ?? this.tryHarder,
    tryRotate: tryRotate ?? this.tryRotate,
    tryInverted: tryInverted ?? this.tryInverted,
    tryDownscale: tryDownscale ?? this.tryDownscale,
    maxNumberOfSymbols: maxNumberOfSymbols ?? this.maxNumberOfSymbols,
    maxSize: maxSize ?? this.maxSize,
    isMultiScan: isMultiScan ?? this.isMultiScan,
  );
}

// Represents the parameters for encoding a barcode
@Deprecated(
  'Use the parameters of BarcodeWriter instead. Will be removed in a future '
  'major version.',
)
class EncodeParams {
  @Deprecated(
    'Use the parameters of BarcodeWriter instead. Will be removed in a future '
    'major version.',
  )
  EncodeParams({
    this.format = Format.qrCode,
    this.width = 100,
    this.height = 100,
    this.margin = 0,
    this.eccLevel = EccLevel.low,
  });

  int format; // The barcode format to be generated. The default is QRCode.
  int width; // The width of the barcode image, in pixels.
  int height; // The height of the barcode image, in pixels.
  int
  margin; // Used for all formats, sets the minimum number of quiet zone pixels
  EccLevel
  eccLevel; // The error correction level determines how much damage the QR code can withstand while still being readable. Used for Aztec, PDF417, and QRCode only
}

@Deprecated(
  'Use ErrorCorrection instead. Will be removed in a future major version.',
)
enum EccLevel {
  low, // Low error correction level. Can withstand up to 7% damage.
  medium, // Medium error correction level. Can withstand up to 15% damage.
  quartile, // Quartile error correction level. Can withstand up to 25% damage.
  high, // High error correction level. Can withstand up to 30% damage.
}

@Deprecated(
  'Use ErrorCorrection instead. Will be removed in a future major version.',
)
extension EccLevelExtension on EccLevel {
  static const Map<EccLevel, int> _valuesMap = <EccLevel, int>{
    EccLevel.low: 2,
    EccLevel.medium: 4,
    EccLevel.quartile: 6,
    EccLevel.high: 8,
  };

  int get value => _valuesMap[this] ?? 0;
}
