import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/theme.dart';

/// The library's scanner in the app's look (ZS-Р12): dark glass in both
/// themes, the accent chosen in Settings and the app's fonts. With Increase Contrast the glass is
/// solid, as the app's own glass is.
ScannerTheme appScannerTheme(BuildContext context) {
  final ZxTheme zx = ZxTheme.of(context);
  return ScannerTheme(
    accent: zx.accent.fill,
    brightness: Brightness.dark,
    fontFamily: zx.text.body.fontFamily,
    monoFontFamily: zx.text.mono.fontFamily,
    blur: zx.highContrast ? false : null,
  );
}
