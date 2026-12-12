import 'package:flutter_zxing/scanner.dart' show BarcodeFormat;

import '../../app/l10n.dart';

/// Why a format surely cannot hold a text: the format menu greys it out
/// with the reason. The checks only rule out what the writer would refuse
/// for certain (zint's characters and limits); a text near a limit may
/// still not fit, and the preview says so then.
enum FitProblem { tooLong, digitsOnly, code39, ascii, latin1, codabar }

/// What [format] cannot do with [text], or `null` when it may hold it.
FitProblem? fitProblem(BarcodeFormat format, String text) {
  if (text.isEmpty) {
    return null;
  }
  final List<int> chars = text.runes.toList();
  bool all(bool Function(int c) test) => chars.every(test);
  final int digits = chars.where(_isDigit).length;
  switch (format) {
    case BarcodeFormat.qrCode || BarcodeFormat.qrCodeModel2:
      return _over(chars, _qrAlnum, 7089, 4296, 2953);
    case BarcodeFormat.microQrCode:
      // No ECI: a character past Latin-1 takes two bytes (Shift JIS).
      return _over(chars, _qrAlnum, 35, 21, 15, wide: 2);
    case BarcodeFormat.rmqrCode:
      return _over(chars, _qrAlnum, 361, 219, 150);
    case BarcodeFormat.dataMatrix:
      return _over(chars, _isAscii, 3116, 2335, 1556);
    case BarcodeFormat.aztec || BarcodeFormat.aztecCode:
      return _over(chars, _isAscii, 3832, 3067, 1914);
    case BarcodeFormat.pdf417 || BarcodeFormat.compactPdf417:
      return _over(chars, _isAscii, 2710, 1850, 1108);
    case BarcodeFormat.microPdf417:
      return _over(chars, _isAscii, 366, 250, 150);
    case BarcodeFormat.code128:
      if (!all((int c) => c <= 0xFF)) {
        return FitProblem.latin1;
      }
      // At least one symbol character a pair of digits, one each other
      // character, two each one past ASCII; 102 at most.
      final int glyphs =
          digits ~/ 2 +
          chars.where((int c) => !_isDigit(c) && c < 0x80).length +
          2 * chars.where((int c) => c >= 0x80).length;
      return chars.length > 256 || glyphs > 102 ? FitProblem.tooLong : null;
    case BarcodeFormat.code39 || BarcodeFormat.code39Standard:
      if (!all(_isCode39)) {
        return FitProblem.code39;
      }
      return chars.length > 86 ? FitProblem.tooLong : null;
    case BarcodeFormat.code39Extended:
      if (!all(_isAscii)) {
        return FitProblem.ascii;
      }
      return _cost(chars) > 86 ? FitProblem.tooLong : null;
    case BarcodeFormat.code93:
      if (!all(_isAscii)) {
        return FitProblem.ascii;
      }
      return _cost(chars) > 123 ? FitProblem.tooLong : null;
    case BarcodeFormat.codabar:
      if (chars.length > 103) {
        return FitProblem.tooLong;
      }
      return RegExp(r'^[A-D][0-9\-$:/.+]+[A-D]$').hasMatch(text)
          ? null
          : FitProblem.codabar;
    case BarcodeFormat.telepen || BarcodeFormat.telepenAlpha:
      if (!all(_isAscii)) {
        return FitProblem.ascii;
      }
      // Digits only are written as Telepen Numeric, two a character.
      final int limit = digits == chars.length ? 136 : 69;
      return chars.length > limit ? FitProblem.tooLong : null;
    default:
      if ((format.input?.digitsOnly ?? false) && digits != chars.length) {
        return FitProblem.digitsOnly;
      }
      return null;
  }
}

/// The reason of [problem], short enough for the format menu.
String fitReason(AppLocalizations l, FitProblem problem) => switch (problem) {
  FitProblem.tooLong => l.createFitTooLong,
  FitProblem.digitsOnly => l.createFitDigits,
  FitProblem.code39 => l.createFitCode39,
  FitProblem.ascii => l.createFitAscii,
  FitProblem.latin1 => l.createFitLatin1,
  FitProblem.codabar => l.createFitCodabar,
};

/// Too long for a 2D code that holds [digitLimit] digits, [letterLimit]
/// characters of its compact set ([letter]) or [byteLimit] bytes: each
/// character takes its share of the room in its cheapest mode, so a text
/// is ruled out only when even the cheapest mixing is too long.
FitProblem? _over(
  List<int> chars,
  bool Function(int c) letter,
  int digitLimit,
  int letterLimit,
  int byteLimit, {
  int wide = 1,
}) {
  double share = 0;
  for (final int c in chars) {
    share += _isDigit(c)
        ? 1 / digitLimit
        : letter(c)
        ? 1 / letterLimit
        : (c > 0xFF ? wide : 1) / byteLimit;
  }
  // A little room for the sum's rounding.
  return share > 1 + 1e-9 ? FitProblem.tooLong : null;
}

bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

bool _isAscii(int c) => c < 0x80;

const String _code39Set = r'0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ -.$/+%';
const String _qrAlnumSet = r'0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:';

bool _isCode39(int c) => _code39Set.codeUnits.contains(c);

bool _qrAlnum(int c) => _qrAlnumSet.codeUnits.contains(c);

/// Symbol characters of full ASCII Code 39 and Code 93: two for a
/// character outside the Code 39 set.
int _cost(List<int> chars) =>
    chars.fold(0, (int n, int c) => n + (_isCode39(c) ? 1 : 2));
