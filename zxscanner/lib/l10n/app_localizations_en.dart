// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get sectionScan => 'Scan';

  @override
  String get sectionHistory => 'History';

  @override
  String get sectionCreate => 'Create';

  @override
  String get settings => 'Settings';

  @override
  String get scanDesktopHint =>
      'Drop, paste, open files, screen area or webcam';

  @override
  String get scanDesktopHintNoScreen => 'Drop, paste, open files or webcam';

  @override
  String get scanCamera => 'Camera';

  @override
  String get scanWithWebcam => 'Scan with the webcam';

  @override
  String get webcamTitle => 'Webcam';

  @override
  String get webcamMirror => 'Mirror';

  @override
  String get webcamFront => 'Front camera';

  @override
  String get webcamBack => 'Back camera';

  @override
  String webcamNumbered(int number) {
    return 'Camera $number';
  }

  @override
  String get webcamSession => 'This session';

  @override
  String get webcamSessionEmpty =>
      'Hold a code up to the camera: it shows here.';

  @override
  String get webcamClear => 'Clear the session';

  @override
  String get webcamAdded => 'Added';

  @override
  String get scanMode => 'Mode';

  @override
  String get scanModeSingle => 'Single';

  @override
  String get scanModeBatch => 'Batch';

  @override
  String batchFolder(String date) {
    return 'Batch, $date';
  }

  @override
  String batchSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes saved to History',
      one: '$count code saved to History',
    );
    return '$_temp0';
  }

  @override
  String get back => 'Back';

  @override
  String get resultTitle => 'Result';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsLanguage => 'Language';

  @override
  String languageSystem(String language) {
    return 'System · $language';
  }

  @override
  String get settingsDebug => 'Debug';

  @override
  String get settingsComponents => 'Components';

  @override
  String get settingsComponentsDetail =>
      'Every component, to check against the canvas';

  @override
  String get settingsScanning => 'Scanning';

  @override
  String get settingsSound => 'Sound';

  @override
  String get settingsVibration => 'Vibration';

  @override
  String get settingsNoVibration => 'This device does not vibrate';

  @override
  String get settingsAfterScan => 'After a scan';

  @override
  String get afterScanResult => 'Show the result';

  @override
  String get afterScanOpenLinks => 'Open links at once';

  @override
  String get settingsRepeat => 'Same code again';

  @override
  String get settingsCopy => 'Copy each code';

  @override
  String get settingsCopyDetail => 'As soon as it is read';

  @override
  String repeatSkip(String duration) {
    return 'Skip for $duration';
  }

  @override
  String durationSeconds(int count) {
    return '$count s';
  }

  @override
  String durationMinutes(int count) {
    return '$count min';
  }
}
