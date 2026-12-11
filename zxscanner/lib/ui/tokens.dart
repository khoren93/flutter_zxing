import 'package:material_ui/material_ui.dart';

// The design tokens of the canvas "Scanner templates" (ds/flutterzxing and
// zxs.css), as the app uses them.

// ---------------------------------------------------------------------------
// Colours that are the same in every theme.

/// The brand colour and a locked code: a mark, never text.
const Color lockColor = Color(0xFF2EE6B5);

/// Text and icons on [lockColor].
const Color onLockColor = Color(0xFF03261D);

/// The torch when on, and a hint that asks for attention: a mark, never text.
const Color signalColor = Color(0xFFFFB21E);

/// Text and icons on [signalColor].
const Color onSignalColor = Color(0xFF2A1D00);

/// Behind the camera preview, in both themes.
const Color cameraColor = Color(0xFF1A1E25);

// ---------------------------------------------------------------------------
// Spacing, radii, strokes.

/// Icon to its label inside a chip.
const double space1 = 4;

/// Between chips.
const double space2 = 8;

/// Between buttons in a row.
const double space3 = 12;

/// Inner padding of panels.
const double space4 = 16;

/// Screen edge to the content.
const double space5 = 24;

/// Between sections.
const double space6 = 32;

/// The smallest touch target.
const double space7 = 48;

/// Chips and small tags.
const double radiusSm = 10;

/// Fields and list rows.
const double radiusMd = 14;

/// Cards and list groups.
const double radiusLg = 22;

/// Large cards and glass panels.
const double radiusXl = 24;

/// The top corners of a sheet.
const double radiusSheet = 32;

/// The keyboard focus ring: width and gap to the control.
const double focusRingWidth = 2;

/// The focus ring with Increase Contrast on.
const double focusRingWidthHighContrast = 3;

/// The gap between a control and its focus ring.
const double focusRingGap = 2;

// ---------------------------------------------------------------------------
// Motion. With reduced motion every duration is zero ([motion]).

/// Press states, chip changes.
const Duration motionFast = Duration(milliseconds: 140);

/// Panels in and out.
const Duration motionBase = Duration(milliseconds: 260);

/// A sheet rising.
const Duration motionSheet = Duration(milliseconds: 420);

/// Everything that moves into place.
const Cubic easeStandard = Cubic(0.2, 0, 0, 1);

/// Leaving the screen.
const Cubic easeExit = Cubic(0.4, 0, 1, 1);

/// [duration], or zero when the system asks for reduced motion.
Duration motion(BuildContext context, Duration duration) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

// ---------------------------------------------------------------------------
// Colours of one theme.

/// The colours of one theme: light or dark, with or without Increase
/// Contrast.
@immutable
final class ZxColors {
  const ZxColors._({
    required this.surface,
    required this.raised,
    required this.line,
    required this.ink,
    required this.inkMuted,
    required this.lockSoft,
    required this.lockInk,
    required this.signalInk,
    required this.warnSoft,
    required this.danger,
    required this.dangerSoft,
    required this.made,
    required this.madeInk,
    required this.focus,
    required this.shadow,
    required this.primaryFill,
    required this.onPrimaryFill,
  });

  /// Light.
  static const ZxColors light = ZxColors._(
    surface: Color(0xFFF4F6F9),
    raised: Color(0xFFFFFFFF),
    line: Color(0xFFDFE4EB),
    ink: Color(0xFF0E1218),
    inkMuted: Color(0xFF4B5563),
    lockSoft: Color(0x2E2EE6B5),
    lockInk: Color(0xFF00735D),
    signalInk: Color(0xFF8A5A00),
    warnSoft: Color(0x38FFB21E),
    danger: Color(0xFFB3261E),
    dangerSoft: Color(0x1AC4271F),
    made: Color(0x1F2563EB),
    madeInk: Color(0xFF1D4ED8),
    focus: Color(0xFF2563EB),
    shadow: Color(0x1A0E1218),
    primaryFill: lockColor,
    onPrimaryFill: onLockColor,
  );

  /// Dark.
  static const ZxColors dark = ZxColors._(
    surface: Color(0xFF0B0E13),
    raised: Color(0xFF161A21),
    line: Color(0xFF283039),
    ink: Color(0xFFEEF1F5),
    inkMuted: Color(0xFFA7B0BD),
    lockSoft: Color(0x382EE6B5),
    lockInk: Color(0xFF4FF0C4),
    signalInk: Color(0xFFFFC857),
    warnSoft: Color(0x3DFFB21E),
    danger: Color(0xFFFF8A80),
    dangerSoft: Color(0x29FF7A70),
    made: Color(0x297CB2FF),
    madeInk: Color(0xFF9CC3FF),
    focus: Color(0xFF7CB2FF),
    shadow: Color(0x80000000),
    primaryFill: lockColor,
    onPrimaryFill: onLockColor,
  );

  /// Light with Increase Contrast: darker quiet text, stronger lines, and
  /// the mint fill turns deep green with white text.
  static const ZxColors lightHighContrast = ZxColors._(
    surface: Color(0xFFFFFFFF),
    raised: Color(0xFFFFFFFF),
    line: Color(0xFF5F6B7A),
    ink: Color(0xFF05080C),
    inkMuted: Color(0xFF262D37),
    lockSoft: Color(0x1A005443),
    lockInk: Color(0xFF005443),
    signalInk: Color(0xFF5C3B00),
    warnSoft: Color(0x125C3B00),
    danger: Color(0xFF8F1A14),
    dangerSoft: Color(0x128F1A14),
    made: Color(0x1A1D4ED8),
    madeInk: Color(0xFF1D3FB0),
    focus: Color(0xFF1D4ED8),
    shadow: Color(0x1A0E1218),
    primaryFill: Color(0xFF005443),
    onPrimaryFill: Color(0xFFFFFFFF),
  );

  /// Dark with Increase Contrast.
  static const ZxColors darkHighContrast = ZxColors._(
    surface: Color(0xFF000000),
    raised: Color(0xFF0F1216),
    line: Color(0xFF8F9AA8),
    ink: Color(0xFFFFFFFF),
    inkMuted: Color(0xFFDFE4EB),
    lockSoft: Color(0x382EE6B5),
    lockInk: Color(0xFF7DFAD8),
    signalInk: Color(0xFFFFD27A),
    warnSoft: Color(0x29FFD27A),
    danger: Color(0xFFFFB4AC),
    dangerSoft: Color(0x1AFFB4AC),
    made: Color(0x297CB2FF),
    madeInk: Color(0xFFBCD6FF),
    focus: Color(0xFFA8CCFF),
    shadow: Color(0x80000000),
    primaryFill: lockColor,
    onPrimaryFill: onLockColor,
  );

  /// These colours with [accent] in place of mint, for a theme that is
  /// [dark] and has Increase Contrast on or not ([highContrast]).
  ZxColors withAccent(
    ZxAccent accent, {
    required bool dark,
    required bool highContrast,
  }) {
    if (accent == ZxAccent.mint) {
      return this;
    }
    final (Color fill, Color onFill, Color accentInk) = switch ((
      dark,
      highContrast,
    )) {
      (false, false) => (accent.fill, accent.onFill, accent.inkLight),
      (true, false) => (accent.fill, accent.onFill, accent.inkDark),
      (false, true) => (
        accent.inkLightHighContrast,
        const Color(0xFFFFFFFF),
        accent.inkLightHighContrast,
      ),
      (true, true) => (
        accent.fillDarkHighContrast,
        accent.onFill,
        accent.inkDarkHighContrast,
      ),
    };
    return ZxColors._(
      surface: surface,
      raised: raised,
      line: line,
      ink: ink,
      inkMuted: inkMuted,
      // The soft tint keeps the alpha of the mint one.
      lockSoft: (highContrast && !dark ? accentInk : accent.fill).withAlpha(
        (lockSoft.a * 255).round(),
      ),
      lockInk: accentInk,
      signalInk: signalInk,
      warnSoft: warnSoft,
      danger: danger,
      dangerSoft: dangerSoft,
      made: made,
      madeInk: madeInk,
      focus: focus,
      shadow: shadow,
      primaryFill: fill,
      onPrimaryFill: onFill,
    );
  }

  /// Page background of screens without a camera.
  final Color surface;

  /// Cards, rows, fields and sheets on [surface].
  final Color raised;

  /// Hairlines and the edge of controls.
  final Color line;

  /// Primary text and icons.
  final Color ink;

  /// Secondary text.
  final Color inkMuted;

  /// The current item, a passed check, behind [lockInk].
  final Color lockSoft;

  /// The brand colour as text and icons.
  final Color lockInk;

  /// Attention as text.
  final Color signalInk;

  /// Behind a warning.
  final Color warnSoft;

  /// Errors as text and icons, always with a word.
  final Color danger;

  /// Behind an error.
  final Color dangerSoft;

  /// Behind the "Created" tag.
  final Color made;

  /// The "Created" tag.
  final Color madeInk;

  /// The keyboard focus ring.
  final Color focus;

  /// The soft shadow of floating raised surfaces.
  final Color shadow;

  /// The primary button.
  final Color primaryFill;

  /// Text and icons on [primaryFill].
  final Color onPrimaryFill;
}

// ---------------------------------------------------------------------------
// Accents.

/// The accents Settings offers (board ZxsSettingsMain): the colour of the
/// main button, the switches, the current item and brand text. Mint is the
/// brand's and the default; the app's mark stays mint whatever is chosen.
enum ZxAccent {
  mint(
    fill: lockColor,
    onFill: onLockColor,
    inkLight: Color(0xFF00735D),
    inkDark: Color(0xFF4FF0C4),
    inkLightHighContrast: Color(0xFF005443),
    fillDarkHighContrast: lockColor,
    inkDarkHighContrast: Color(0xFF7DFAD8),
  ),
  blue(
    fill: Color(0xFF4F8CFF),
    onFill: Color(0xFF020A1F),
    inkLight: Color(0xFF1D4ED8),
    inkDark: Color(0xFF8AB4FF),
    inkLightHighContrast: Color(0xFF1E3A8A),
    fillDarkHighContrast: Color(0xFF8AB4FF),
    inkDarkHighContrast: Color(0xFFBCD4FF),
  ),
  violet(
    fill: Color(0xFF9B7BFF),
    onFill: Color(0xFF12062E),
    inkLight: Color(0xFF6D28D9),
    inkDark: Color(0xFFBFA9FF),
    inkLightHighContrast: Color(0xFF4C1D95),
    fillDarkHighContrast: Color(0xFFBFA9FF),
    inkDarkHighContrast: Color(0xFFDDD3FF),
  ),
  coral(
    fill: Color(0xFFFF7A59),
    onFill: Color(0xFF2B0A00),
    inkLight: Color(0xFFB3361A),
    inkDark: Color(0xFFFF9F86),
    inkLightHighContrast: Color(0xFF7A2210),
    fillDarkHighContrast: Color(0xFFFF9F86),
    inkDarkHighContrast: Color(0xFFFFC9B9),
  ),
  pink(
    fill: Color(0xFFF472B6),
    onFill: Color(0xFF2E0418),
    inkLight: Color(0xFFBE185D),
    inkDark: Color(0xFFF79BCB),
    inkLightHighContrast: Color(0xFF831843),
    fillDarkHighContrast: Color(0xFFF79BCB),
    inkDarkHighContrast: Color(0xFFFBCFE8),
  );

  const ZxAccent({
    required this.fill,
    required this.onFill,
    required this.inkLight,
    required this.inkDark,
    required this.inkLightHighContrast,
    required this.fillDarkHighContrast,
    required this.inkDarkHighContrast,
  });

  /// The swatch, the main button and the switches; the scanner's accent.
  final Color fill;

  /// Text and icons on [fill].
  final Color onFill;

  /// The accent as text in the light theme.
  final Color inkLight;

  /// The accent as text in the dark theme.
  final Color inkDark;

  /// The accent as text, and the main button with white text, in the light
  /// theme with Increase Contrast.
  final Color inkLightHighContrast;

  /// The main button in the dark theme with Increase Contrast.
  final Color fillDarkHighContrast;

  /// The accent as text in the dark theme with Increase Contrast.
  final Color inkDarkHighContrast;
}

// ---------------------------------------------------------------------------
// Type.

/// The canvas fonts cover Latin script only: other scripts get the system
/// font for every style, so a line never mixes two fonts.
const String _display = 'Sora';
const String _text = 'Instrument Sans';

/// Mono: JetBrains Mono covers Latin, Cyrillic and Greek; other scripts fall
/// back to the system.
const String monoFamily = 'JetBrains Mono';

const List<String> _monoFallback = <String>[
  'SF Mono',
  'Menlo',
  'Consolas',
  'monospace',
];

/// The text styles of the canvas. Colours come from [ZxColors] at the
/// place of use.
@immutable
final class ZxTypography {
  /// The styles for text in [script]: the canvas fonts for Latin, the
  /// system font otherwise.
  factory ZxTypography({required bool latin}) {
    final String? display = latin ? _display : null;
    final String? text = latin ? _text : null;
    return ZxTypography._(
      largeTitle: _style(display, 30, 36, 600, -0.6),
      display: _style(display, 40, 44, 600, -0.8),
      title: _style(display, 22, 28, 600, -0.22),
      heading: _style(display, 18, 24, 600, -0.18),
      body: _style(text, 16, 24, 400),
      bodyStrong: _style(text, 16, 24, 600),
      row: _style(text, 15, 20, 600),
      rowDetail: _style(text, 13, 18, 500),
      hint: _style(text, 15, 20, 500),
      label: _style(text, 13, 18, 600, 0.26),
      tab: _style(text, 12, 16, 600),
      caption: _style(text, 12, 16, 600, 0.48),
      payload: _style(monoFamily, 15, 22, 500, 0, _monoFallback),
      mono: _style(monoFamily, 12, 16, 500, 0.48, _monoFallback),
    );
  }

  const ZxTypography._({
    required this.largeTitle,
    required this.display,
    required this.title,
    required this.heading,
    required this.body,
    required this.bodyStrong,
    required this.row,
    required this.rowDetail,
    required this.hint,
    required this.label,
    required this.tab,
    required this.caption,
    required this.payload,
    required this.mono,
  });

  static TextStyle _style(
    String? family,
    double size,
    double line,
    double weight, [
    double tracking = 0,
    List<String>? fallback,
  ]) => TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: size,
    height: line / size,
    fontWeight: FontWeight.values[(weight ~/ 100) - 1],
    // The fonts are variable: the weight is an axis.
    fontVariations: <FontVariation>[FontVariation.weight(weight)],
    letterSpacing: tracking,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// The title of a section page: History, Create.
  final TextStyle largeTitle;

  /// The one headline of a showcase or onboarding screen.
  final TextStyle display;

  /// The title of a result: the merchant, the network, the person.
  final TextStyle title;

  /// A sub-heading and the app name in the side bar.
  final TextStyle heading;

  /// Reading text.
  final TextStyle body;

  /// Buttons and the first line of a list row in a sheet.
  final TextStyle bodyStrong;

  /// The first line of a list row, side bar items, fields' values.
  final TextStyle row;

  /// The second line of a row.
  final TextStyle rowDetail;

  /// The hint under the scan window.
  final TextStyle hint;

  /// Labels of chips and fields.
  final TextStyle label;

  /// Tab bar labels.
  final TextStyle tab;

  /// Small all-caps metadata and section labels.
  final TextStyle caption;

  /// A payload as it is: URLs, GTINs, raw text.
  final TextStyle payload;

  /// The symbology chip, shortcuts, timestamps in mono.
  final TextStyle mono;
}

/// Whether the canvas fonts can write [locale]'s language.
bool usesLatinScript(Locale locale) {
  const Set<String> nonLatin = <String>{
    'ru', 'uk', 'be', 'bg', 'sr', 'mk', 'kk', 'ky', 'mn', 'tg', // Cyrillic
    'hy', 'ka', 'el', 'he', 'yi', 'ar', 'fa', 'ur', 'ps', //
    'zh', 'ja', 'ko', 'th', 'lo', 'km', 'my', //
    'hi', 'mr', 'ne', 'bn', 'pa', 'gu', 'ta', 'te', 'kn', 'ml', 'si', 'am',
  };
  return !nonLatin.contains(locale.languageCode);
}
