import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Light, dark or as the system. Kept between launches in C3 (Settings).
final NotifierProvider<ThemeModeNotifier, ThemeMode> themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// Holds the app's [ThemeMode].
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  /// Switches to [mode].
  void choose(ThemeMode mode) => state = mode;
}

/// A language of the app, or the system's.
enum AppLanguage {
  /// The system's language when the app has it, English otherwise.
  system(null, ''),

  /// English.
  en(Locale('en'), 'English'),

  /// Russian.
  ru(Locale('ru'), 'Русский'),

  /// Armenian.
  hy(Locale('hy'), 'Հայերեն');

  const AppLanguage(this.locale, this.endonym);

  /// The locale for the app; `null` follows the system.
  final Locale? locale;

  /// The language's name in that language, as a menu of languages shows
  /// it whatever the app's language is.
  final String endonym;

  /// The language that gives [locale]: English for one the app lacks.
  static AppLanguage of(Locale locale) => values.firstWhere(
    (AppLanguage l) => l.locale?.languageCode == locale.languageCode,
    orElse: () => en,
  );
}

/// The app's language. Changes at once, without a restart; kept between
/// launches in C3 (Settings).
final NotifierProvider<LanguageNotifier, AppLanguage> languageProvider =
    NotifierProvider<LanguageNotifier, AppLanguage>(LanguageNotifier.new);

/// Holds the app's [AppLanguage].
class LanguageNotifier extends Notifier<AppLanguage> {
  @override
  AppLanguage build() => AppLanguage.system;

  /// Switches to [language].
  void choose(AppLanguage language) => state = language;
}

/// Whether the place of each scan is kept (Place in Settings): off until
/// the user turns it on. Kept between launches in C3 (Settings).
final NotifierProvider<PlaceNotifier, bool> placeProvider =
    NotifierProvider<PlaceNotifier, bool>(PlaceNotifier.new);

/// Holds whether Place is on.
class PlaceNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Turns Place on or off.
  void choose(bool on) => state = on;
}
