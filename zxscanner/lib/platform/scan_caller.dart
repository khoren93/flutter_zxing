import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';

/// What another app asked for when it started ZXScanner as its scanner,
/// with the extras of ZXing's `com.google.zxing.client.android.SCAN`.
@immutable
final class ScanRequest {
  const ScanRequest({this.formats, this.prompt, this.save, this.caller});

  /// Reads the extras the runner passes on: `SCAN_FORMATS`, `SCAN_MODE`,
  /// `PROMPT_MESSAGE`, `SAVE_HISTORY` and the asking app's name.
  factory ScanRequest.fromMap(Map<Object?, Object?> map) {
    String? text(String key) => switch (map[key]) {
      final String s when s.trim().isNotEmpty => s.trim(),
      _ => null,
    };
    return ScanRequest(
      formats: zxingFormats(formats: text('formats'), mode: text('mode')),
      prompt: text('prompt'),
      save: switch (map['saveHistory']) {
        final bool save => save,
        _ => null,
      },
      caller: text('caller'),
    );
  }

  /// The kinds of code the app wants; `null` for the user's own choice.
  final Set<BarcodeFormat>? formats;

  /// What to show over the camera; `null` for the scanner's own hint.
  final String? prompt;

  /// Whether the app asked to keep the code in History (`SAVE_HISTORY`);
  /// `null` when it did not say.
  final bool? save;

  /// The name of the app that asked, where the system tells it.
  final String? caller;
}

/// The code sent back to the app that asked, as ZXing's scanner sends it.
@immutable
final class ScanReply {
  const ScanReply({
    required this.text,
    required this.format,
    required this.bytes,
    this.orientation,
    this.ecLevel,
  });

  /// [barcode] as the reply's extras.
  factory ScanReply.of(Barcode barcode) => ScanReply(
    text: barcode.text,
    format: zxingFormatName(barcode.format),
    bytes: barcode.bytes,
    orientation: (barcode.rotation + 360) % 360,
    ecLevel: barcode.ecLevel,
  );

  /// `SCAN_RESULT`.
  final String text;

  /// `SCAN_RESULT_FORMAT`, such as `QR_CODE` or `EAN_13`.
  final String format;

  /// `SCAN_RESULT_BYTES`: the payload's bytes; left out when empty.
  final Uint8List bytes;

  /// `SCAN_RESULT_ORIENTATION`: degrees clockwise, 0 to 359.
  final int? orientation;

  /// `SCAN_RESULT_ERROR_CORRECTION_LEVEL`.
  final String? ecLevel;

  Map<String, Object?> toMap() => <String, Object?>{
    'text': text,
    'format': format,
    'bytes': bytes,
    'orientation': orientation,
    'ecLevel': ecLevel,
  };
}

/// The app that started ZXScanner as its scanner (Android).
abstract interface class ScanCaller {
  /// What it asked for; `null` when no app is waiting.
  Future<ScanRequest?> request();

  /// Sends [reply] to it and closes the scanner.
  Future<void> reply(ScanReply reply);

  /// Tells it nothing was scanned and closes the scanner.
  Future<void> cancel();
}

/// No app waiting: every system but Android, and Android's own launch.
class NoScanCaller implements ScanCaller {
  const NoScanCaller();

  @override
  Future<ScanRequest?> request() async => null;

  @override
  Future<void> reply(ScanReply reply) async {}

  @override
  Future<void> cancel() async {}
}

/// Android: the activity started for `SCAN`
/// (`android/app/src/main/kotlin/…/ScanForCallerActivity.kt`) over
/// `zxscanner/caller`.
class ChannelScanCaller implements ScanCaller {
  const ChannelScanCaller();

  static const MethodChannel _channel = MethodChannel('zxscanner/caller');

  @override
  Future<ScanRequest?> request() async {
    try {
      final Map<Object?, Object?>? map = await _channel
          .invokeMapMethod<Object?, Object?>('request');
      return map == null ? null : ScanRequest.fromMap(map);
    } on MissingPluginException {
      // The app's own activity: no app is waiting.
      return null;
    }
  }

  @override
  Future<void> reply(ScanReply reply) =>
      _channel.invokeMethod<void>('reply', reply.toMap());

  @override
  Future<void> cancel() => _channel.invokeMethod<void>('cancel');
}

/// The app waiting for a code; tests put a fake in its place.
final Provider<ScanCaller> scanCallerProvider = Provider<ScanCaller>(
  (Ref ref) => !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? const ChannelScanCaller()
      : const NoScanCaller(),
);

/// The name ZXing gives [format]: `QR_CODE`, `EAN_13`, `CODE_128`. Kinds
/// ZXing does not read get their own name in the same style, such as
/// `TELEPEN` or `DX_FILM_EDGE`.
String zxingFormatName(BarcodeFormat format) => switch (format) {
  BarcodeFormat.aztec ||
  BarcodeFormat.aztecCode ||
  BarcodeFormat.aztecRune => 'AZTEC',
  BarcodeFormat.codabar => 'CODABAR',
  BarcodeFormat.code39 ||
  BarcodeFormat.code39Standard ||
  BarcodeFormat.code39Extended => 'CODE_39',
  BarcodeFormat.code93 => 'CODE_93',
  BarcodeFormat.code128 => 'CODE_128',
  BarcodeFormat.dataMatrix => 'DATA_MATRIX',
  BarcodeFormat.ean8 => 'EAN_8',
  BarcodeFormat.ean13 || BarcodeFormat.isbn || BarcodeFormat.eanUpc => 'EAN_13',
  BarcodeFormat.ean2 || BarcodeFormat.ean5 => 'UPC_EAN_EXTENSION',
  BarcodeFormat.upcA => 'UPC_A',
  BarcodeFormat.upcE => 'UPC_E',
  BarcodeFormat.itf || BarcodeFormat.itf14 => 'ITF',
  BarcodeFormat.maxiCode => 'MAXICODE',
  BarcodeFormat.pdf417 || BarcodeFormat.compactPdf417 => 'PDF_417',
  BarcodeFormat.qrCode ||
  BarcodeFormat.qrCodeModel1 ||
  BarcodeFormat.qrCodeModel2 => 'QR_CODE',
  BarcodeFormat.dataBar ||
  BarcodeFormat.dataBarOmni ||
  BarcodeFormat.dataBarStacked ||
  BarcodeFormat.dataBarStackedOmni => 'RSS_14',
  BarcodeFormat.dataBarExpanded ||
  BarcodeFormat.dataBarExpandedStacked => 'RSS_EXPANDED',
  BarcodeFormat.code32 => 'CODE_32',
  BarcodeFormat.pzn => 'PZN',
  BarcodeFormat.dataBarLimited => 'RSS_LIMITED',
  BarcodeFormat.telepen ||
  BarcodeFormat.telepenAlpha ||
  BarcodeFormat.telepenNumeric => 'TELEPEN',
  BarcodeFormat.dxFilmEdge => 'DX_FILM_EDGE',
  BarcodeFormat.microPdf417 => 'MICRO_PDF_417',
  BarcodeFormat.microQrCode => 'MICRO_QR_CODE',
  BarcodeFormat.rmqrCode => 'RMQR_CODE',
  BarcodeFormat.unknown => 'UNKNOWN',
};

/// The kinds of code a ZXing caller asks for: [formats] is `SCAN_FORMATS`
/// (names joined by commas, ahead of the mode), [mode] is `SCAN_MODE`
/// (`PRODUCT_MODE`, `ONE_D_MODE`, `QR_CODE_MODE`, `DATA_MATRIX_MODE`,
/// `AZTEC_MODE`, `PDF417_MODE`). `null` when it names none the app reads.
Set<BarcodeFormat>? zxingFormats({String? formats, String? mode}) {
  if (formats != null) {
    final Set<BarcodeFormat> chosen = <BarcodeFormat>{
      for (final String name in formats.split(','))
        ...?_byZxingName[name.trim().toUpperCase()],
    };
    if (chosen.isNotEmpty) {
      return chosen;
    }
  }
  return switch (mode?.trim().toUpperCase()) {
    'PRODUCT_MODE' => _product,
    'ONE_D_MODE' => <BarcodeFormat>{
      ..._product,
      ...?_byZxingName['CODE_39'],
      ...?_byZxingName['CODE_93'],
      ...?_byZxingName['CODE_128'],
      ...?_byZxingName['ITF'],
      ...?_byZxingName['CODABAR'],
    },
    'QR_CODE_MODE' => _byZxingName['QR_CODE'],
    'DATA_MATRIX_MODE' => _byZxingName['DATA_MATRIX'],
    'AZTEC_MODE' => _byZxingName['AZTEC'],
    'PDF417_MODE' => _byZxingName['PDF_417'],
    _ => null,
  };
}

/// ZXing's `PRODUCT_MODE`: UPC-A, UPC-E, EAN-8, EAN-13 and DataBar.
const Set<BarcodeFormat> _product = <BarcodeFormat>{
  BarcodeFormat.upcA,
  BarcodeFormat.upcE,
  BarcodeFormat.ean8,
  BarcodeFormat.ean13,
  BarcodeFormat.dataBarOmni,
  BarcodeFormat.dataBarStacked,
  BarcodeFormat.dataBarStackedOmni,
};

/// What the scanner looks for under each name ZXing gives a format.
const Map<String, Set<BarcodeFormat>> _byZxingName =
    <String, Set<BarcodeFormat>>{
      'AZTEC': <BarcodeFormat>{BarcodeFormat.aztec},
      'CODABAR': <BarcodeFormat>{BarcodeFormat.codabar},
      'CODE_39': <BarcodeFormat>{BarcodeFormat.code39},
      'CODE_93': <BarcodeFormat>{BarcodeFormat.code93},
      'CODE_128': <BarcodeFormat>{BarcodeFormat.code128},
      'DATA_MATRIX': <BarcodeFormat>{BarcodeFormat.dataMatrix},
      'EAN_8': <BarcodeFormat>{BarcodeFormat.ean8},
      'EAN_13': <BarcodeFormat>{BarcodeFormat.ean13},
      'ITF': <BarcodeFormat>{BarcodeFormat.itf},
      'MAXICODE': <BarcodeFormat>{BarcodeFormat.maxiCode},
      'PDF_417': <BarcodeFormat>{BarcodeFormat.pdf417},
      'QR_CODE': <BarcodeFormat>{BarcodeFormat.qrCode},
      'RSS_14': <BarcodeFormat>{
        BarcodeFormat.dataBarOmni,
        BarcodeFormat.dataBarStacked,
        BarcodeFormat.dataBarStackedOmni,
      },
      'RSS_EXPANDED': <BarcodeFormat>{
        BarcodeFormat.dataBarExpanded,
        BarcodeFormat.dataBarExpandedStacked,
      },
      'UPC_A': <BarcodeFormat>{BarcodeFormat.upcA},
      'UPC_E': <BarcodeFormat>{BarcodeFormat.upcE},
    };
