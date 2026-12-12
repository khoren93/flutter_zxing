import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_zxing/rendering.dart';

import 'logo_image.dart';

/// How the gradient of a code runs.
enum GradientDirection { diagonal, across, down }

/// The size of a frame's text, a fraction of the code's width: the
/// default, the slider's bounds, and the sizes S, M and L of designs of
/// earlier versions.
const double frameTextSize = 0.09;
const double frameTextMin = 0.05;
const double frameTextMax = 0.16;
const Map<String, double> _frameTextSizes = <String, double>{
  's': 0.07,
  'm': 0.09,
  'l': 0.11,
};

/// The corners of a frame's card.
enum FrameCorners { square, small, large }

/// How a frame's text is set: bold, regular, or bold with wide letter
/// spacing, like a handle on a profile card.
enum FrameLettering { bold, regular, spaced }

/// The built-in signs a logo can be: what a code holds, then services.
/// Their names are kept in designs: add new ones, never rename.
enum LogoSign {
  wifi,
  link,
  web,
  phone,
  mail,
  message,
  location,
  contact,
  payment,
  calendar,
  telegram,
  whatsapp,
  instagram,
  facebook,
  messenger,
  viber,
  signal,
  x,
  youtube,
  tiktok,
  linkedin,
}

/// The logo size's default and the slider's bounds, as a fraction of the
/// code's width.
const double logoSize = 0.22;
const double logoMin = 0.10;
const double logoMax = 0.30;

/// The steps the check tries when the logo is too large to read.
const List<double> logoSizes = <double>[0.12, 0.18, 0.22, 0.28];

/// The quiet zone slider's top, in modules: twice a QR code's.
const int quietZoneMax = 8;

/// A logo: a built-in sign or the user's picture (a PNG, at most 256 px).
@immutable
final class LogoDesign {
  const LogoDesign({
    this.sign,
    this.image,
    this.size = logoSize,
    this.clear = true,
    this.round = false,
    this.color,
  });

  final LogoSign? sign;
  final Uint8List? image;

  /// Fraction of the code's width, 0.1–0.3.
  final double size;

  /// Leave the modules under the logo out.
  final bool clear;

  /// Cut into a circle, like a profile picture.
  final bool round;

  /// The plate of a built-in sign; `null` follows the code's colour. The
  /// user's picture keeps its own colours.
  final Color? color;

  LogoDesign copyWith({
    double? size,
    bool? clear,
    bool? round,
    ValueGetter<Color?>? color,
  }) => LogoDesign(
    sign: sign,
    image: image,
    size: size ?? this.size,
    clear: clear ?? this.clear,
    round: round ?? this.round,
    color: color == null ? this.color : color(),
  );

  /// The picture the library draws; a sign on a plate of its [color], or
  /// of [codeColor] when it follows the code.
  ImageProvider providerFor(Color codeColor) => switch (image) {
    final Uint8List bytes => PictureLogoImage(bytes, round: round),
    _ => SignLogoImage(sign!, round: round, color: color ?? codeColor),
  };

  Map<String, Object?> toJson() => <String, Object?>{
    if (sign != null) 'sign': sign!.name,
    if (image != null) 'image': base64Encode(image!),
    'size': size,
    'clear': clear,
    // Written only when not the default: designs of earlier versions have
    // no keys for them.
    if (round) 'round': true,
    if (color != null) 'color': colorHex(color!),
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
      size: ((json['size'] as num?)?.toDouble() ?? logoSize).clamp(
        logoMin,
        logoMax,
      ),
      clear: json['clear'] as bool? ?? true,
      round: json['round'] == true,
      color: colorOf(json['color']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LogoDesign &&
      other.sign == sign &&
      listEquals(other.image, image) &&
      other.size == size &&
      other.clear == clear &&
      other.round == round &&
      other.color == color;

  @override
  int get hashCode => Object.hash(
    sign,
    image == null ? null : Object.hashAll(image!),
    size,
    clear,
    round,
    color,
  );
}

/// Text above and under a code on a card: "Scan me".
@immutable
final class FrameDesign {
  const FrameDesign({
    this.above = '',
    this.below = '',
    this.textSize = frameTextSize,
    this.card = true,
    this.cardColor = const Color(0xFFFFFFFF),
    this.corners = FrameCorners.large,
    this.shadow = false,
    this.lettering = FrameLettering.bold,
  });

  final String above;
  final String below;

  /// Font size, a fraction of the code's width.
  final double textSize;
  final bool card;
  final Color cardColor;
  final FrameCorners corners;

  /// A soft shadow under the card.
  final bool shadow;
  final FrameLettering lettering;

  bool get hasText => above.trim().isNotEmpty || below.trim().isNotEmpty;

  FrameDesign copyWith({
    String? above,
    String? below,
    double? textSize,
    bool? card,
    Color? cardColor,
    FrameCorners? corners,
    bool? shadow,
    FrameLettering? lettering,
  }) => FrameDesign(
    above: above ?? this.above,
    below: below ?? this.below,
    textSize: textSize ?? this.textSize,
    card: card ?? this.card,
    cardColor: cardColor ?? this.cardColor,
    corners: corners ?? this.corners,
    shadow: shadow ?? this.shadow,
    lettering: lettering ?? this.lettering,
  );

  /// The frame without its text: its look.
  FrameDesign get look => copyWith(above: '', below: '');

  Map<String, Object?> toJson() => <String, Object?>{
    'above': above,
    'below': below,
    'card': card,
    'cardColor': colorHex(cardColor),
    'corners': corners.name,
    // Written only when not the default: designs of earlier versions have
    // no keys for them, or read S, M and L there.
    if (textSize != frameTextSize) 'textSize': textSize,
    if (shadow) 'shadow': true,
    if (lettering != FrameLettering.bold) 'lettering': lettering.name,
  };

  static FrameDesign? fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return null;
    }
    return FrameDesign(
      above: json['above'] as String? ?? '',
      below: json['below'] as String? ?? '',
      textSize: switch (json['textSize']) {
        final num n => n.toDouble().clamp(frameTextMin, frameTextMax),
        final String name => _frameTextSizes[name] ?? frameTextSize,
        _ => frameTextSize,
      },
      card: json['card'] as bool? ?? true,
      cardColor: colorOf(json['cardColor']) ?? const Color(0xFFFFFFFF),
      corners:
          FrameCorners.values.asNameMap()[json['corners']] ??
          FrameCorners.large,
      shadow: json['shadow'] == true,
      lettering:
          FrameLettering.values.asNameMap()[json['lettering']] ??
          FrameLettering.bold,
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
      other.corners == corners &&
      other.shadow == shadow &&
      other.lettering == lettering;

  @override
  int get hashCode => Object.hash(
    above,
    below,
    textSize,
    card,
    cardColor,
    corners,
    shadow,
    lettering,
  );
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
    this.quietZone,
    this.logo,
    this.frame,
    this.errorCorrection,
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
      quietZone: json['quietZone'] == false
          ? 0
          : switch (json['quietModules']) {
              final int n => n.clamp(0, 64),
              _ => null,
            },
      logo: LogoDesign.fromJson(json['logo']),
      frame: FrameDesign.fromJson(json['frame']),
      errorCorrection: ErrorCorrection.values.asNameMap()[json['ecc']],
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

  /// The margin around the code in modules: `null` the one its format
  /// needs (4 for a QR code), 0 none.
  final int? quietZone;
  final LogoDesign? logo;
  final FrameDesign? frame;

  /// The error correction the user chose; `null` for Auto, the level the
  /// library picks (M, or what the logo needs). Designs of earlier
  /// versions have none: Auto.
  final ErrorCorrection? errorCorrection;

  /// The error correction a code of [format] is encoded with in this
  /// design: [errorCorrection], unless it is too little for the logo (a
  /// level chosen before the logo grew), then `null`, Auto.
  ErrorCorrection? errorCorrectionFor(BarcodeFormat format) =>
      errorCorrection == null
      ? null
      : toStyle().errorCorrectionFor(format, errorCorrection);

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
    ValueGetter<int?>? quietZone,
    ValueGetter<LogoDesign?>? logo,
    ValueGetter<FrameDesign?>? frame,
    ValueGetter<ErrorCorrection?>? errorCorrection,
  }) => CodeDesign(
    color: color ?? this.color,
    gradient: gradient == null ? this.gradient : gradient(),
    direction: direction ?? this.direction,
    background: background ?? this.background,
    modules: modules ?? this.modules,
    eyes: eyes ?? this.eyes,
    quietZone: quietZone == null ? this.quietZone : quietZone(),
    logo: logo == null ? this.logo : logo(),
    frame: frame == null ? this.frame : frame(),
    errorCorrection: errorCorrection == null
        ? this.errorCorrection
        : errorCorrection(),
  );

  /// The library's style for this design.
  BarcodeStyle toStyle() {
    final (Color, Color)? g = gradient;
    final FrameDesign? f = frame;
    final double text = f?.textSize ?? frameTextSize;
    // The text is drawn on the card, or on the background without one:
    // white where that is dark, else the code's colour.
    final Color under = f != null && f.card ? f.cardColor : ground;
    final bool light = under.computeLuminance() < 0.25;
    final FontWeight weight = f?.lettering == FrameLettering.regular
        ? FontWeight.w500
        : FontWeight.w700;
    final TextStyle ink = TextStyle(
      color: light ? const Color(0xFFFFFFFF) : null,
      fontWeight: weight,
    );
    BarcodeCaption? caption(String t) => t.trim().isEmpty
        ? null
        : BarcodeCaption(
            t.trim(),
            size: text,
            style: ink,
            letterSpacing: f?.lettering == FrameLettering.spaced ? 0.12 : 0,
          );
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
      quietZone: quietZone != 0,
      quietZoneSize: quietZone,
      logo: switch (logo) {
        final LogoDesign l => BarcodeLogo(
          l.providerFor(color),
          size: l.size,
          clearBackground: l.clear,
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
              elevation: f.shadow ? 0.04 : 0,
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
    // Read as on or off by earlier versions.
    'quietZone': quietZone != 0,
    if (quietZone case final int n when n != 0) 'quietModules': n,
    if (logo != null) 'logo': logo!.toJson(),
    if (frame != null) 'frame': frame!.toJson(),
    // Written only when chosen: designs of earlier versions have no key.
    if (errorCorrection != null) 'ecc': errorCorrection!.name,
  };

  /// Designs read lately: lists draw the same ones again and again, and a
  /// design read twice would load its logo twice.
  static final Map<String, CodeDesign> _decoded = <String, CodeDesign>{};

  /// The design kept as text, or the classic one when it cannot be read.
  static CodeDesign decode(String? text) {
    if (text == null) {
      return const CodeDesign();
    }
    final CodeDesign? known = _decoded.remove(text);
    if (known != null) {
      _decoded[text] = known;
      return known;
    }
    final CodeDesign design = _decode(text);
    _decoded[text] = design;
    while (_decoded.length > 64) {
      _decoded.remove(_decoded.keys.first);
    }
    return design;
  }

  static CodeDesign _decode(String text) {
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
      other.frame == frame &&
      other.errorCorrection == errorCorrection;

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
    errorCorrection,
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

/// Ready-made cards of the Frame tab: their look, without text.
enum FrameTemplate {
  /// No frame.
  none,

  /// "Scan me" above the code on a white card.
  scanMe,

  /// A profile card, like a messenger's: a white card with a soft shadow,
  /// a round logo (the avatar) and a spaced handle under the code.
  profile,

  /// A dark label with large text under the code.
  label;

  /// The frame's look; `null` for [none].
  FrameDesign? get frame => switch (this) {
    FrameTemplate.none => null,
    FrameTemplate.scanMe => const FrameDesign(),
    FrameTemplate.profile => const FrameDesign(
      shadow: true,
      lettering: FrameLettering.spaced,
    ),
    FrameTemplate.label => const FrameDesign(
      textSize: 0.11,
      cardColor: Color(0xFF0E1218),
      corners: FrameCorners.small,
    ),
  };

  /// Where the template's sample text goes: above or under the code.
  bool get textAbove => this == FrameTemplate.scanMe;

  /// The template [design] has, if any.
  static FrameTemplate? of(CodeDesign design) {
    final FrameDesign? look = design.frame?.look;
    for (final FrameTemplate t in values) {
      if (t.frame?.look == look) {
        return t;
      }
    }
    return null;
  }

  /// [design] in this template: the frame's look changes, its text stays;
  /// without text, [sample] goes where the template puts it. A profile
  /// card makes the logo round.
  CodeDesign apply(CodeDesign design, String sample) {
    final FrameDesign? look = frame;
    if (look == null) {
      return design.copyWith(frame: () => null);
    }
    final FrameDesign? before = design.frame;
    final bool hasText = before?.hasText ?? false;
    final FrameDesign next = look.copyWith(
      above: hasText ? before!.above : (textAbove ? sample : ''),
      below: hasText ? before!.below : (textAbove ? '' : sample),
    );
    final LogoDesign? logo = design.logo;
    return design.copyWith(
      frame: () => next,
      logo: this == FrameTemplate.profile && logo != null
          ? () => logo.copyWith(round: true)
          : null,
    );
  }
}

/// The contrast of two colours, 1–21 (WCAG).
double contrastRatio(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = la > lb ? la : lb;
  final double lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
