import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/settings.dart';
import '../features/settings/privacy.dart';
import '../ui/tokens.dart';

/// Light, dark or as the system. Kept between launches.
final NotifierProvider<ThemeModeNotifier, ThemeMode> themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// Holds the app's [ThemeMode].
class ThemeModeNotifier extends StoredNotifier<ThemeMode> {
  ThemeModeNotifier() : super('theme', ThemeMode.system);

  @override
  ThemeMode decode(Object json) => enumByName(ThemeMode.values, json);

  @override
  Object encode(ThemeMode value) => value.name;

  /// Switches to [mode].
  void choose(ThemeMode mode) => save(mode);
}

/// The accent of the app (mint by default). Kept between launches.
final NotifierProvider<AccentNotifier, ZxAccent> accentProvider =
    NotifierProvider<AccentNotifier, ZxAccent>(AccentNotifier.new);

/// Holds the app's [ZxAccent].
class AccentNotifier extends StoredNotifier<ZxAccent> {
  AccentNotifier() : super('accent', ZxAccent.mint);

  @override
  ZxAccent decode(Object json) => enumByName(ZxAccent.values, json);

  @override
  Object encode(ZxAccent value) => value.name;

  /// Switches to [accent].
  void choose(ZxAccent accent) => save(accent);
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
/// launches.
final NotifierProvider<LanguageNotifier, AppLanguage> languageProvider =
    NotifierProvider<LanguageNotifier, AppLanguage>(LanguageNotifier.new);

/// Holds the app's [AppLanguage].
class LanguageNotifier extends StoredNotifier<AppLanguage> {
  LanguageNotifier() : super('language', AppLanguage.system);

  @override
  AppLanguage decode(Object json) => enumByName(AppLanguage.values, json);

  @override
  Object encode(AppLanguage value) => value.name;

  /// Switches to [language].
  void choose(AppLanguage language) => save(language);
}

/// Whether the first-run pages (board ZxsOnboarding) were seen or skipped:
/// they show once.
final NotifierProvider<OnboardedNotifier, bool> onboardedProvider =
    NotifierProvider<OnboardedNotifier, bool>(OnboardedNotifier.new);

/// Holds whether onboarding is done.
class OnboardedNotifier extends StoredNotifier<bool> {
  OnboardedNotifier() : super('onboarded', false);

  @override
  bool decode(Object json) => json as bool;

  @override
  Object encode(bool value) => value;

  /// Onboarding was finished or skipped.
  void finish() => save(true);
}

/// Whether the place of each scan is kept: Place in Settings › Privacy,
/// off until the user turns it on.
final Provider<bool> placeProvider = Provider<bool>(
  (Ref ref) =>
      ref.watch(privacyProvider.select((PrivacySettings p) => p.place)),
);

/// Whether a picture of each code is kept with it: Pictures of the codes in
/// Settings › Privacy, on until the user turns it off.
final Provider<bool> picturesProvider = Provider<bool>(
  (Ref ref) =>
      ref.watch(privacyProvider.select((PrivacySettings p) => p.images)),
);
