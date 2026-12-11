import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The app's colours and type, read by every component.
@immutable
final class ZxTheme extends ThemeExtension<ZxTheme> {
  /// The theme of one brightness and contrast.
  const ZxTheme({
    required this.colors,
    required this.text,
    required this.highContrast,
    this.accent = ZxAccent.mint,
  });

  /// The colours.
  final ZxColors colors;

  /// The text styles.
  final ZxTypography text;

  /// Increase Contrast is on: controls get a visible edge and the focus ring
  /// is wider.
  final bool highContrast;

  /// The accent chosen in Settings, already in [colors]; the scanner takes
  /// its colour.
  final ZxAccent accent;

  /// The width of the keyboard focus ring.
  double get focusWidth =>
      highContrast ? focusRingWidthHighContrast : focusRingWidth;

  /// The width of control edges.
  double get edgeWidth => highContrast ? 1.5 : 1;

  /// The theme of [context].
  static ZxTheme of(BuildContext context) =>
      Theme.of(context).extension<ZxTheme>()!;

  @override
  ZxTheme copyWith({
    ZxColors? colors,
    ZxTypography? text,
    bool? highContrast,
    ZxAccent? accent,
  }) => ZxTheme(
    colors: colors ?? this.colors,
    text: text ?? this.text,
    highContrast: highContrast ?? this.highContrast,
    accent: accent ?? this.accent,
  );

  // Theme changes are not animated: colours of every component switch at
  // once, as the system's do.
  @override
  ZxTheme lerp(ZxTheme? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// The app's [ThemeData] for [brightness], [highContrast], the [accent] and
/// the script of the app's language ([latin]).
ThemeData buildTheme({
  required Brightness brightness,
  bool highContrast = false,
  ZxAccent accent = ZxAccent.mint,
  bool latin = true,
}) {
  final bool dark = brightness == Brightness.dark;
  final ZxColors c = switch ((dark, highContrast)) {
    (false, false) => ZxColors.light,
    (true, false) => ZxColors.dark,
    (false, true) => ZxColors.lightHighContrast,
    (true, true) => ZxColors.darkHighContrast,
  }.withAccent(accent, dark: dark, highContrast: highContrast);
  final ZxTypography type = ZxTypography(latin: latin);
  final ColorScheme scheme =
      ColorScheme.fromSeed(
        seedColor: accent.fill,
        brightness: brightness,
      ).copyWith(
        primary: c.primaryFill,
        onPrimary: c.onPrimaryFill,
        secondary: c.lockInk,
        surface: c.surface,
        onSurface: c.ink,
        onSurfaceVariant: c.inkMuted,
        outline: c.line,
        outlineVariant: c.line,
        error: c.danger,
        surfaceContainerLowest: c.raised,
        surfaceContainerLow: c.raised,
        surfaceContainer: c.raised,
        surfaceContainerHigh: c.raised,
        surfaceContainerHighest: c.raised,
      );
  final ThemeData base = ThemeData(
    colorScheme: scheme,
    brightness: brightness,
    fontFamily: type.body.fontFamily,
    scaffoldBackgroundColor: c.surface,
    canvasColor: c.surface,
    dividerColor: c.line,
    focusColor: c.focus,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: c.ink.withValues(alpha: 0.04),
    extensions: <ThemeExtension<dynamic>>[
      ZxTheme(
        colors: c,
        text: type,
        highContrast: highContrast,
        accent: accent,
      ),
    ],
  );
  return base.copyWith(
    textTheme: base.textTheme
        .copyWith(
          displayLarge: type.display,
          headlineMedium: type.largeTitle,
          titleLarge: type.title,
          titleMedium: type.heading,
          bodyLarge: type.body,
          bodyMedium: type.row,
          bodySmall: type.rowDetail,
          labelLarge: type.bodyStrong,
          labelMedium: type.label,
          labelSmall: type.caption,
        )
        .apply(bodyColor: c.ink, displayColor: c.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      foregroundColor: c.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: type.heading.copyWith(color: c.ink),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: c.ink,
        borderRadius: BorderRadius.circular(radiusSm),
      ),
      textStyle: type.label.copyWith(color: c.raised),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.raised,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusXl),
      ),
      titleTextStyle: type.title.copyWith(color: c.ink),
      contentTextStyle: type.body.copyWith(color: c.inkMuted),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.raised,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(radiusSheet)),
      ),
      showDragHandle: true,
      dragHandleColor: c.line,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.lockInk,
      selectionColor: c.lockSoft,
      selectionHandleColor: c.lockInk,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll<Color>(
        c.inkMuted.withValues(alpha: 0.4),
      ),
    ),
  );
}
