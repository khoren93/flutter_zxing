import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hy.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hy'),
    Locale('ru'),
  ];

  /// The Scan section: tab and side bar.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get sectionScan;

  /// The History section: scanned and created codes.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get sectionHistory;

  /// The Create section, where codes are made.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get sectionCreate;

  /// The Settings page, its button and side bar item.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// The ways to scan on a computer that can read an area of the screen.
  ///
  /// In en, this message translates to:
  /// **'Drop, paste, open files, screen area or webcam'**
  String get scanDesktopHint;

  /// The ways to scan on a computer without the screen area.
  ///
  /// In en, this message translates to:
  /// **'Drop, paste, open files or webcam'**
  String get scanDesktopHintNoScreen;

  /// The camera picker on the webcam page, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get scanCamera;

  /// The button on a computer's Scan page that opens the webcam.
  ///
  /// In en, this message translates to:
  /// **'Scan with the webcam'**
  String get scanWithWebcam;

  /// The title of the webcam page.
  ///
  /// In en, this message translates to:
  /// **'Webcam'**
  String get webcamTitle;

  /// A switch on the webcam page: shows the camera picture as a mirror image.
  ///
  /// In en, this message translates to:
  /// **'Mirror'**
  String get webcamMirror;

  /// A camera without a name that looks at the user.
  ///
  /// In en, this message translates to:
  /// **'Front camera'**
  String get webcamFront;

  /// A camera without a name that looks away from the user.
  ///
  /// In en, this message translates to:
  /// **'Back camera'**
  String get webcamBack;

  /// A camera the system gives no name, numbered in the camera picker.
  ///
  /// In en, this message translates to:
  /// **'Camera {number}'**
  String webcamNumbered(int number);

  /// The list beside the webcam of the codes read since the page opened.
  ///
  /// In en, this message translates to:
  /// **'This session'**
  String get webcamSession;

  /// The empty list of the session.
  ///
  /// In en, this message translates to:
  /// **'Hold a code up to the camera: it shows here.'**
  String get webcamSessionEmpty;

  /// The button that empties the session list.
  ///
  /// In en, this message translates to:
  /// **'Clear the session'**
  String get webcamClear;

  /// Shown on the webcam under the code just read, which went into the session list.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get webcamAdded;

  /// The mode picker at the top of the camera, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get scanMode;

  /// A mode of the camera: one code at a time, with its result.
  ///
  /// In en, this message translates to:
  /// **'Single'**
  String get scanModeSingle;

  /// A mode of the camera: every code goes into a list with counts; Done saves the list.
  ///
  /// In en, this message translates to:
  /// **'Batch'**
  String get scanModeBatch;

  /// The name of the History folder a batch is saved in.
  ///
  /// In en, this message translates to:
  /// **'Batch, {date}'**
  String batchFolder(String date);

  /// Shown over the camera once Done saved a batch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} code saved to History} other{{count} codes saved to History}}'**
  String batchSaved(int count);

  /// The button that goes back to the previous page.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// The title of the page of one code.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get resultTitle;

  /// Settings section: language, theme and accent.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// Settings row that picks the app's language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// The language choice that follows the system, with the language it gives now in its own name, such as 'English'.
  ///
  /// In en, this message translates to:
  /// **'System · {language}'**
  String languageSystem(String language);

  /// Settings section seen only in debug builds.
  ///
  /// In en, this message translates to:
  /// **'Debug'**
  String get settingsDebug;

  /// Debug page with every component of the app.
  ///
  /// In en, this message translates to:
  /// **'Components'**
  String get settingsComponents;

  /// Second line of the Components row.
  ///
  /// In en, this message translates to:
  /// **'Every component, to check against the canvas'**
  String get settingsComponentsDetail;

  /// Settings section: what happens when a code is read.
  ///
  /// In en, this message translates to:
  /// **'Scanning'**
  String get settingsScanning;

  /// Settings switch: a sound when a code is read.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get settingsSound;

  /// Settings switch: the phone vibrates when a code is read.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get settingsVibration;

  /// Second line of the Vibration row on computers and in browsers, where it is off.
  ///
  /// In en, this message translates to:
  /// **'This device does not vibrate'**
  String get settingsNoVibration;

  /// Settings row that picks what happens once a code is read.
  ///
  /// In en, this message translates to:
  /// **'After a scan'**
  String get settingsAfterScan;

  /// After a scan: the result of the code shows.
  ///
  /// In en, this message translates to:
  /// **'Show the result'**
  String get afterScanResult;

  /// After a scan: a web link opens in the browser at once.
  ///
  /// In en, this message translates to:
  /// **'Open links at once'**
  String get afterScanOpenLinks;

  /// Settings row: how long a code just read is not read again.
  ///
  /// In en, this message translates to:
  /// **'Same code again'**
  String get settingsRepeat;

  /// Settings switch: every code read goes to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy each code'**
  String get settingsCopy;

  /// Second line of the Copy each code row.
  ///
  /// In en, this message translates to:
  /// **'As soon as it is read'**
  String get settingsCopyDetail;

  /// A choice of Same code again: the code is not read again for this long.
  ///
  /// In en, this message translates to:
  /// **'Skip for {duration}'**
  String repeatSkip(String duration);

  /// A short length of time in seconds.
  ///
  /// In en, this message translates to:
  /// **'{count} s'**
  String durationSeconds(int count);

  /// A short length of time in minutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String durationMinutes(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hy', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hy':
      return AppLocalizationsHy();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
