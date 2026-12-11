import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_zxing/rendering.dart';

import 'logo_image.dart';

/// How the gradient of a code runs.
enum GradientDirection { diagonal, across, down }

/// The size of a frame's text.
enum FrameTextSize { s, m, l }

/// The corners of a frame's card.
enum FrameCorners { square, small, large }

/// The built-in signs a logo can be.
enum LogoSign { wifi, link, phone, mail }

/// The logo sizes offered, as a fraction of the code's width.
const List<double> logoSizes = <double>[0.12, 0.18, 0.22, 0.28];

/// A logo: a built-in sign or the user's picture (a PNG, at most 256 px).
@immutable
final class LogoDesign {
  const LogoDesign({
    this.sign,
    this.image,
    this.size = 0.22,
    this.clear = true,
  });

  final LogoSign? sign;
  final Uint8List? image;

  /// Fraction of the code's width, 0.1–0.3.
  final double size;

  /// Leave the modules under the logo out.
  final bool clear;

  LogoDesign copyWith({double? size, bool? clear}) => LogoDesign(
    sign: sign,
    image: image,
    size: size ?? this.size,
    clear: clear ?? this.clear,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    if (sign != null) 'sign': sign!.name,
    if (image != null) 'image': base64Encode(image!),
    'size': size,
    'clear': clear,
  };

  static LogoDesign? fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return null;
    }
    final LogoSign? sign = LogoSign.values.asNameMap()[json['sign']];
    final Uint8List? image = json['image'] is String
        ? base64Decode(json['image']! as String)
        : null;
    if (sign == null && image == null) {
      return null;
    }
    return LogoDesign(
      sign: sign,
      image: image,
      size: (json['size'] as num?)?.toDouble() ?? 0.22,
      clear: json['clear'] as bool? ?? true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LogoDesign &&
      other.sign == sign &&
      listEquals(other.image, image) &&
      other.size == size &&
      other.clear == clear;

  @override
  int get hashCode => Object.hash(
    sign,
    image == null ? null : Object.hashAll(image!),
    size,
    clear,
  );
}

/// Text above and under a code on a card: "Scan me".
@immutable
final class FrameDesign {
  const FrameDesign({
    this.above = '',
    this.below = '',
    this.textSize = FrameTextSize.m,
    this.card = true,
    this.cardColor = const Color(0xFFFFFFFF),
    this.corners = FrameCorners.large,
  });

  final String above;
  final String below;
  final FrameTextSize textSize;
  final bool card;
  final Color cardColor;
  final FrameCorners corners;

  bool get hasText => above.trim().isNotEmpty || below.trim().isNotEmpty;

  FrameDesign copyWith({
    String? above,
    String? below,
    FrameTextSize? textSize,
    bool? card,
    Color? cardColor,
    FrameCorners? corners,
  }) => FrameDesign(
    above: above ?? this.above,
    below: below ?? this.below,
    textSize: textSize ?? this.textSize,
    card: card ?? this.card,
    cardColor: cardColor ?? this.cardColor,
    corners: corners ?? this.corners,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'above': above,
    'below': below,
    'textSize': textSize.name,
    'card': card,
    'cardColor': colorHex(cardColor),
    'corners': corners.name,
  };

  static FrameDesign? fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return null;
    }
    return FrameDesign(
      above: json['above'] as String? ?? '',
      below: json['below'] as String? ?? '',
      textSize:
          FrameTextSize.values.asNameMap()[json['textSize']] ?? FrameTextSize.m,
      card: json['card'] as bool? ?? true,
      cardColor: colorOf(json['cardColor']) ?? const Color(0xFFFFFFFF),
      corners:
          FrameCorners.values.asNameMap()[json['corners']] ??
          FrameCorners.large,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FrameDesign &&
      other.above == above &&
      other.below == below &&
      other.textSize == textSize &&
      other.card == card &&
      other.cardColor == cardColor &&
      other.corners == corners;

  @override
  int get hashCode =>
      Object.hash(above, below, textSize, card, cardColor, corners);
}

/// `#rrggbbaa`… as `#aarrggbb`, the way the JSON keeps colours.
String colorHex(Color c) =>
    '#${c.toARGB32().toRadixString(16).padLeft(8, '0')}';

/// A colour from [colorHex], or `null`.
Color? colorOf(Object? json) {
  if (json is! String || !json.startsWith('#')) {
    return null;
  }
  final int? v = int.tryParse(json.substring(1), radix: 16);
  if (v == null) {
    return null;
  }
  return Color(json.length == 7 ? 0xFF000000 | v : v);
}

/// How a made code looks: colours, shapes, a logo and a frame. Kept as
/// JSON in `Codes.design` and in the user's styles.
@immutable
final class CodeDesign {
  const CodeDesign({
    this.color = const Color(0xFF0E1218),
    this.gradient,
    this.direction = GradientDirection.diagonal,
    this.background = const Color(0xFFFFFFFF),
    this.modules = ModuleShape.square,
    this.eyes = FinderShape.square,
    this.quietZone = true,
    this.logo,
    this.frame,
  });

  factory CodeDesign.fromJson(Map<String, Object?> json) {
    final Object? g = json['gradient'];
    final (Color, Color)? gradient =
        g is List<Object?> &&
            g.length == 2 &&
            colorOf(g[0]) != null &&
            colorOf(g[1]) != null
        ? (colorOf(g[0])!, colorOf(g[1])!)
        : null;
    return CodeDesign(
      color: colorOf(json['color']) ?? const Color(0xFF0E1218),
      gradient: gradient,
      direction:
          GradientDirection.values.asNameMap()[json['direction']] ??
          GradientDirection.diagonal,
      background: colorOf(json['background']) ?? const Color(0xFFFFFFFF),
      modules:
          ModuleShape.values.asNameMap()[json['modules']] ?? ModuleShape.square,
      eyes: FinderShape.values.asNameMap()[json['eyes']] ?? FinderShape.square,
      quietZone: json['quietZone'] as bool? ?? true,
      logo: LogoDesign.fromJson(json['logo']),
      frame: FrameDesign.fromJson(json['frame']),
    );
  }

  /// The colour of the modules, or the gradient's first colour.
  final Color color;

  /// Two colours, or `null` for a solid fill.
  final (Color, Color)? gradient;
  final GradientDirection direction;

  /// Transparent: `Color(0)`.
  final Color background;
  final ModuleShape modules;
  final FinderShape eyes;
  final bool quietZone;
  final LogoDesign? logo;
  final FrameDesign? frame;

  /// The darkest colour of the code: what contrast is measured with.
  Color get darkest {
    final (Color, Color)? g = gradient;
    if (g == null) {
      return color;
    }
    return g.$1.computeLuminance() > g.$2.computeLuminance() ? g.$2 : g.$1;
  }

  /// The lightest colour of the code.
  Color get lightest {
    final (Color, Color)? g = gradient;
    if (g == null) {
      return color;
    }
    return g.$1.computeLuminance() > g.$2.computeLuminance() ? g.$1 : g.$2;
  }

  /// The ground the code is read on: the background, the card's colour
  /// when the background is transparent, else white paper.
  Color get ground {
    if (background.a > 0) {
      return background;
    }
    final FrameDesign? f = frame;
    return f != null && f.card ? f.cardColor : const Color(0xFFFFFFFF);
  }

  CodeDesign copyWith({
    Color? color,
    ValueGetter<(Color, Color)?>? gradient,
    GradientDirection? direction,
    Color? background,
    ModuleShape? modules,
    FinderShape? eyes,
    bool? quietZone,
    ValueGetter<LogoDesign?>? logo,
    ValueGetter<FrameDesign?>? frame,
  }) => CodeDesign(
    color: color ?? this.color,
    gradient: gradient == null ? this.gradient : gradient(),
    direction: direction ?? this.direction,
    background: background ?? this.background,
    modules: modules ?? this.modules,
    eyes: eyes ?? this.eyes,
    quietZone: quietZone ?? this.quietZone,
    logo: logo == null ? this.logo : logo(),
    frame: frame == null ? this.frame : frame(),
  );

  /// The library's style for this design.
  BarcodeStyle toStyle() {
    final (Color, Color)? g = gradient;
    final FrameDesign? f = frame;
    final double text = switch (f?.textSize) {
      FrameTextSize.s => 0.07,
      FrameTextSize.l => 0.11,
      _ => 0.09,
    };
    // The text is drawn on the card, or on the background without one:
    // white where that is dark, else the code's colour.
    final Color under = f != null && f.card ? f.cardColor : ground;
    final TextStyle? ink = under.computeLuminance() < 0.25
        ? const TextStyle(color: Color(0xFFFFFFFF))
        : null;
    BarcodeCaption? caption(String t) => t.trim().isEmpty
        ? null
        : BarcodeCaption(t.trim(), size: text, style: ink);
    return BarcodeStyle(
      color: color,
      backgroundColor: background,
      gradient: g == null
          ? null
          : LinearGradient(
              begin: switch (direction) {
                GradientDirection.diagonal => Alignment.topLeft,
                GradientDirection.across => Alignment.centerLeft,
                GradientDirection.down => Alignment.topCenter,
              },
              end: switch (direction) {
                GradientDirection.diagonal => Alignment.bottomRight,
                GradientDirection.across => Alignment.centerRight,
                GradientDirection.down => Alignment.bottomCenter,
              },
              colors: <Color>[g.$1, g.$2],
            ),
      moduleShape: modules,
      finderShape: eyes,
      quietZone: quietZone,
      logo: switch (logo) {
        LogoDesign(:final LogoSign sign) => BarcodeLogo(
          SignLogoImage(sign),
          size: logo!.size,
          clearBackground: logo!.clear,
        ),
        LogoDesign(:final Uint8List image) => BarcodeLogo(
          MemoryImage(image),
          size: logo!.size,
          clearBackground: logo!.clear,
        ),
        _ => null,
      },
      title: f == null ? null : caption(f.above),
      caption: f == null ? null : caption(f.below),
      card: f == null || !f.card
          ? null
          : BarcodeCard(
              color: f.cardColor,
              radius: switch (f.corners) {
                FrameCorners.square => 0,
                FrameCorners.small => 0.05,
                FrameCorners.large => 0.12,
              },
            ),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'color': colorHex(color),
    if (gradient != null)
      'gradient': <String>[colorHex(gradient!.$1), colorHex(gradient!.$2)],
    'direction': direction.name,
    'background': colorHex(background),
    'modules': modules.name,
    'eyes': eyes.name,
    'quietZone': quietZone,
    if (logo != null) 'logo': logo!.toJson(),
    if (frame != null) 'frame': frame!.toJson(),
  };

  /// The design kept as text, or the classic one when it cannot be read.
  static CodeDesign decode(String? text) {
    if (text == null) {
      return const CodeDesign();
    }
    try {
      final Object? json = jsonDecode(text);
      if (json is Map<String, Object?>) {
        final Object? style = json['style'];
        return CodeDesign.fromJson(
          style is Map<String, Object?> ? style : json,
        );
      }
    } on FormatException {
      // A design written by a newer version: draw it classic.
    }
    return const CodeDesign();
  }

  String encode() => jsonEncode(toJson());

  @override
  bool operator ==(Object other) =>
      other is CodeDesign &&
      other.color == color &&
      other.gradient == gradient &&
      other.direction == direction &&
      other.background == background &&
      other.modules == modules &&
      other.eyes == eyes &&
      other.quietZone == quietZone &&
      other.logo == logo &&
      other.frame == frame;

  @override
  int get hashCode => Object.hash(
    color,
    gradient,
    direction,
    background,
    modules,
    eyes,
    quietZone,
    logo,
    frame,
  );
}

/// The styles that come with the app (board ZxsCreateStyle), by name.
const Map<String, CodeDesign> builtInDesigns = <String, CodeDesign>{
  'Classic': CodeDesign(),
  'Soft': CodeDesign(
    color: Color(0xFF1B2430),
    modules: ModuleShape.rounded,
    eyes: FinderShape.rounded,
  ),
  'Dots': CodeDesign(
    color: Color(0xFF1F3A5F),
    modules: ModuleShape.circle,
    eyes: FinderShape.circle,
  ),
  'Lagoon': CodeDesign(
    color: Color(0xFF008A6E),
    gradient: (Color(0xFF008A6E), Color(0xFF2457D6)),
    modules: ModuleShape.rounded,
    eyes: FinderShape.rounded,
  ),
  'Violet': CodeDesign(
    color: Color(0xFF6D28D9),
    modules: ModuleShape.rounded,
    eyes: FinderShape.circle,
  ),
  'Studio': CodeDesign(
    modules: ModuleShape.circle,
    eyes: FinderShape.rounded,
    logo: LogoDesign(sign: LogoSign.wifi),
  ),
};

/// The contrast of two colours, 1–21 (WCAG).
double contrastRatio(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = la > lb ? la : lb;
  final double lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
