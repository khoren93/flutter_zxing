import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../platform/code_maker.dart';
import 'code_design.dart';

/// How a point of the check came out.
enum CheckLevel { ok, warn, bad }

/// Contrast under which some cameras miss a code (WCAG's 3:1 for graphics).
const double minContrast = 3;

/// A module's side in print, in mm: phones read 2D codes from about 0.5 mm
/// at arm's length; linear codes are made for scanners, nominal 0.33 mm.
double moduleMm(BarcodeFormat format) => format.isLinear ? 0.33 : 0.5;

/// Pixels per module on a screen that every camera reads.
const int modulePixels = 4;

/// What error correction restores of a QR code, as a fraction.
double? restores(ErrorCorrection? level) => switch (level) {
  ErrorCorrection.low => 0.07,
  ErrorCorrection.medium => 0.15,
  ErrorCorrection.quartile => 0.25,
  ErrorCorrection.high => 0.30,
  _ => null,
};

/// The check before export (board ZxsCreateCheck): the code is drawn as
/// it will be exported and read back by the engine, then its contrast,
/// logo and smallest size are looked at.
@immutable
final class CodeCheck {
  const CodeCheck({
    required this.reads,
    required this.contrast,
    required this.inverted,
    required this.minWidthMm,
    required this.minPixels,
    this.logoHides,
    this.logoRestores,
  });

  /// Works the check out for [symbol] drawn with [style] in [design].
  static Future<CodeCheck> run(
    CodeMaker maker, {
    required CodeSpec spec,
    required BarcodeSymbol symbol,
    required BarcodeStyle style,
    required CodeDesign design,
  }) async {
    final int across = symbol.width + 2 * symbol.quietZone;
    bool reads = false;
    try {
      final Uint8List png = await maker.png(
        symbol,
        style,
        math.max(400, across * modulePixels * 2),
      );
      reads = readsAs(spec, await maker.read(png));
    } on Object {
      reads = false;
    }
    // The darkest and lightest end of the code against what is under it.
    final Color ground = design.ground;
    final double contrast = math.min(
      contrastRatio(design.darkest, ground),
      contrastRatio(design.lightest, ground),
    );
    final LogoDesign? logo = style.logo == null ? null : design.logo;
    return CodeCheck(
      reads: reads,
      contrast: contrast,
      inverted: design.darkest.computeLuminance() > ground.computeLuminance(),
      minWidthMm: across * moduleMm(symbol.format),
      minPixels: across * modulePixels,
      logoHides: logo == null ? null : logo.size * logo.size,
      logoRestores: logo == null ? null : restores(symbol.errorCorrection),
    );
  }

  /// The engine read the same thing back.
  final bool reads;

  /// The lowest contrast of the code with its ground, 1–21.
  final double contrast;

  /// A light code on a dark ground: some readers miss it.
  final bool inverted;

  /// The smallest width in print, in mm, with the quiet zone.
  final double minWidthMm;

  /// The smallest width on a screen, in pixels.
  final int minPixels;

  /// The part of the code the logo covers, or `null` without a logo.
  final double? logoHides;

  /// What error correction restores, or `null` when the format says
  /// nothing about it.
  final double? logoRestores;

  CheckLevel get readLevel => reads ? CheckLevel.ok : CheckLevel.bad;

  CheckLevel get contrastLevel =>
      inverted || contrast < minContrast ? CheckLevel.warn : CheckLevel.ok;

  /// A logo is fine while it hides well under what error correction
  /// restores: the rest is for scratches and glare.
  CheckLevel? get logoLevel {
    final double? hides = logoHides;
    if (hides == null) {
      return null;
    }
    final double? can = logoRestores;
    return can != null && hides <= can * 0.75 ? CheckLevel.ok : CheckLevel.warn;
  }

  /// Bad when it does not read; a warning when it reads here but may not
  /// everywhere.
  CheckLevel get verdict {
    if (!reads) {
      return CheckLevel.bad;
    }
    return contrastLevel == CheckLevel.warn || logoLevel == CheckLevel.warn
        ? CheckLevel.warn
        : CheckLevel.ok;
  }
}

/// Whether [read] is what [spec] holds: the same bytes, the same text, or
/// the text with the check digit a product code adds.
bool readsAs(CodeSpec spec, Barcode? read) {
  if (read == null) {
    return false;
  }
  final Uint8List? bytes = spec.bytes;
  if (bytes != null) {
    return listEquals(read.bytes, bytes);
  }
  final String payload = spec.payload ?? '';
  if (read.text == payload) {
    return true;
  }
  return spec.format.isLinear &&
      read.text.length == payload.length + 1 &&
      read.text.startsWith(payload);
}

/// [color] made darker until it has [ratio] with [ground].
Color darkerFor(Color color, Color ground, {double ratio = 4.5}) {
  HSLColor hsl = HSLColor.fromColor(color);
  while (hsl.lightness > 0 && contrastRatio(hsl.toColor(), ground) < ratio) {
    hsl = hsl.withLightness(math.max(0, hsl.lightness - 0.04));
  }
  return hsl.toColor();
}

/// The design with enough contrast: a dark ground turns white, then the
/// code's colours darken.
CodeDesign withContrast(CodeDesign design) {
  CodeDesign d = design;
  if (d.darkest.computeLuminance() > d.ground.computeLuminance()) {
    final FrameDesign? f = d.frame;
    d = d.copyWith(
      background: const Color(0xFFFFFFFF),
      frame: f == null || !f.card
          ? null
          : () => f.copyWith(cardColor: const Color(0xFFFFFFFF)),
    );
  }
  final Color ground = d.ground;
  final (Color, Color)? g = d.gradient;
  return d.copyWith(
    color: darkerFor(d.color, ground),
    gradient: g == null
        ? null
        : () => (darkerFor(g.$1, ground), darkerFor(g.$2, ground)),
  );
}

/// The design with the next smaller logo, or without one.
CodeDesign withSmallerLogo(CodeDesign design) {
  final LogoDesign? logo = design.logo;
  if (logo == null) {
    return design;
  }
  final double? smaller = logoSizes.reversed
      .where((double s) => s < logo.size - 0.001)
      .firstOrNull;
  return design.copyWith(
    logo: () => smaller == null ? null : logo.copyWith(size: smaller),
  );
}
