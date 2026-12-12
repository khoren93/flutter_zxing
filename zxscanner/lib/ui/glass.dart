import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// The colours of what the app draws on [ZxGlass]: the dark theme, with
/// Increase Contrast as in [zx], and the accent chosen in Settings, whatever
/// the app's own theme is.
ZxColors glassColors(ZxTheme zx) =>
    (zx.highContrast ? ZxColors.darkHighContrast : ZxColors.dark).withAccent(
      zx.accent,
      dark: true,
      highContrast: zx.highContrast,
    );

/// The glass of everything the app draws over the camera: always dark, with
/// the library's blur, colour and edge, so the app's bar and the scanner's
/// buttons are one material.
///
/// The blur is grouped: every panel under one [BackdropGroup] reads the
/// camera once per frame. With Increase Contrast, or when [blur] is off
/// (slow frames), it is a solid fill with a white edge and no blur.
class ZxGlass extends StatelessWidget {
  const ZxGlass({
    required this.child,
    this.shape = const StadiumBorder(),
    this.blur = true,
    super.key,
  });

  final Widget child;
  final OutlinedBorder shape;

  /// Whether the camera is blurred behind it.
  final bool blur;

  static const ScannerTheme _dark = ScannerTheme(brightness: Brightness.dark);

  @override
  Widget build(BuildContext context) {
    final bool solid = ZxTheme.of(context).highContrast || !blur;
    if (solid) {
      return DecoratedBox(
        decoration: ShapeDecoration(
          color: const Color(0xFF15181D),
          shape: shape.copyWith(
            side: const BorderSide(color: Color(0xEBFFFFFF), width: 1.5),
          ),
        ),
        child: child,
      );
    }
    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: BackdropFilter.grouped(
        filter: _dark.glassFilter,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: _dark.glassColor,
            shape: shape.copyWith(
              side: BorderSide(color: _dark.glassEdgeColor, width: 0.5),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
