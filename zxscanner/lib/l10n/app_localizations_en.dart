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

  @override
  String get importReadFrom => 'Read codes from';

  @override
  String get importPhotos => 'Photos';

  @override
  String get importPhotosDetail => 'One or several at once';

  @override
  String get importFiles => 'Files';

  @override
  String get importFilesDetail => 'Images and PDF, every page';

  @override
  String get importClipboard => 'Clipboard';

  @override
  String get importClipboardDetail => 'An image or text you copied';

  @override
  String get importDropHint =>
      'On a tablet or a computer, drop files anywhere in the app.';

  @override
  String get importClipboardEmpty => 'The clipboard has no image or text';

  @override
  String get importOpenFiles => 'Open files';

  @override
  String get importPaste => 'Paste';

  @override
  String get importStop => 'Stop';

  @override
  String get importFoundSoFar => 'Found so far';

  @override
  String get importCopyAll => 'Copy all';

  @override
  String get importShareAll => 'Share all';

  @override
  String get importCopied => 'Copied';

  @override
  String get importSaved => 'Saved to History.';

  @override
  String get importColCode => 'Code';

  @override
  String get importColKind => 'Kind';

  @override
  String get importColFormat => 'Format';

  @override
  String get importColWhere => 'Where';

  @override
  String get importStopped => 'Stopped: the codes found are kept.';

  @override
  String get importAllPages => 'All pages';

  @override
  String get importWithCodes => 'With codes';

  @override
  String get importNoCodePhoto => 'No code found in this photo';

  @override
  String get importNoCodePhotoWhy =>
      'If there is one, it may be too small, blurred or cut off.';

  @override
  String get importNoCodes => 'No codes found';

  @override
  String get importTipSharper => 'Sharper';

  @override
  String get importTipSharperDetail =>
      'Hold still, or tap the code before the photo';

  @override
  String get importTipCloser => 'Closer';

  @override
  String get importTipCloserDetail =>
      'The code should fill about a third of the photo';

  @override
  String get importTipLight => 'Even light';

  @override
  String get importTipLightDetail => 'No glare on glossy paper or screens';

  @override
  String get importAnotherPhoto => 'Another photo';

  @override
  String get importOtherFiles => 'Other files';

  @override
  String get importPassword => 'Password';

  @override
  String get importPasswordBody =>
      'Type it to read the codes inside. It is used once and not kept.';

  @override
  String get importPasswordWrong => 'Wrong password. Try again.';

  @override
  String get importOpen => 'Open';

  @override
  String get importSkipFile => 'Skip this file';

  @override
  String get importDropRelease => 'Release to read the files';

  @override
  String importReading(String file) {
    return 'Reading $file';
  }

  @override
  String importReadingPage(int page, int count) {
    return 'Page $page of $count';
  }

  @override
  String importAbout(String duration) {
    return 'About $duration';
  }

  @override
  String importSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes so far',
      one: '1 code so far',
      zero: 'No codes yet',
    );
    return '$_temp0';
  }

  @override
  String importCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes',
      one: '1 code',
    );
    return '$_temp0';
  }

  @override
  String importFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String importPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String importCodesOnPages(String codes, String pages) {
    return '$codes on $pages';
  }

  @override
  String importCodesInFiles(String codes, String files) {
    return '$codes in $files';
  }

  @override
  String importPage(int page) {
    return 'Page $page';
  }

  @override
  String importWhere(String file, int page) {
    return '$file · p. $page';
  }

  @override
  String importShowCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count codes',
      one: 'Show 1 code',
    );
    return '$_temp0';
  }

  @override
  String importSavedFolder(String folder) {
    return 'Saved to History in the folder “$folder”.';
  }

  @override
  String importNoCodesIn(String file) {
    return 'Nothing was found in $file.';
  }

  @override
  String importUnreadable(String file) {
    return '$file is not a picture or a PDF the app can read.';
  }

  @override
  String importLocked(String file) {
    return '$file was skipped: it has a password.';
  }

  @override
  String importPasswordTitle(String file) {
    return '$file has a password';
  }

  @override
  String importFolderFiles(String date) {
    return 'Files, $date';
  }

  @override
  String get importPhoto => 'Photo';

  @override
  String get importCrop => 'Crop to the code';

  @override
  String get importCropHint =>
      'Drag the frame onto the code; drag a corner to change its size';

  @override
  String get importCropRead => 'Read this part';

  @override
  String get importCropFrame => 'The part to read';

  @override
  String get importCropFrameHint =>
      'Arrows move it; Shift with arrows changes its size';

  @override
  String get importCropNothing => 'No code in this part';

  @override
  String get importCropNothingDetail =>
      'Move the frame onto the code and read again.';

  @override
  String importPart(String file) {
    return '$file · part';
  }

  @override
  String get settingsCodesToRead => 'Codes to read';

  @override
  String settingsCodesAll(int count) {
    return 'All $count';
  }

  @override
  String settingsCodesSome(int count, int total) {
    return '$count of $total';
  }

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsAccent => 'Accent';

  @override
  String get settingsAccentMint => 'Mint';

  @override
  String get settingsAccentBlue => 'Blue';

  @override
  String get settingsAccentViolet => 'Violet';

  @override
  String get settingsAccentCoral => 'Coral';

  @override
  String get settingsAccentPink => 'Pink';

  @override
  String get settingsPrivacyData => 'Privacy and data';

  @override
  String get settingsOnline => 'Online features';

  @override
  String get settingsOnlineAllOff => 'All off';

  @override
  String settingsOnlineSomeOn(int count) {
    return '$count on';
  }

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get settingsAboutApp => 'About';

  @override
  String settingsAboutVersionLine(String version) {
    return '$version · free and open source';
  }

  @override
  String get settingsMadeWith => 'Made with flutter_zxing';

  @override
  String get settingsMadeWithDetail =>
      'The open-source package that reads and makes the codes';

  @override
  String get settingsFormatsWhich => 'Which codes';

  @override
  String get settingsFormatsAll => 'All';

  @override
  String get settingsFormatsOnly => 'Only these';

  @override
  String get settingsFormats2d => '2D codes';

  @override
  String get settingsFormats1d => 'Barcodes';

  @override
  String get settingsFormatsAlso => 'Also';

  @override
  String get settingsFormatsInverted => 'Light codes on dark';

  @override
  String get settingsFormatsInvertedDetail =>
      'Reads codes printed in reverse colours';

  @override
  String get settingsFormatsMirrored => 'Mirrored codes';

  @override
  String get settingsFormatsMirroredDetail =>
      'Seen through glass or in a mirror';

  @override
  String get settingsFormatsNote =>
      'Fewer kinds read a little faster and give fewer false reads from printed text. Photos and files always try every kind.';

  @override
  String get settingsOnlineHeadline => 'Off until you turn them on';

  @override
  String get settingsOnlineIntro =>
      'With one off, its result page shows a button that asks once. ZXScanner has no servers of its own.';

  @override
  String get settingsOnlineLinks => 'Links';

  @override
  String get settingsOnlineSafeBrowsing => 'Check with Safe Browsing';

  @override
  String get settingsOnlineSafeBrowsingDetail =>
      'Sends the link to Google before you open it';

  @override
  String get settingsOnlineShortLinks => 'See where short links lead';

  @override
  String get settingsOnlineShortLinksDetail =>
      'Follows bit.ly and similar links without opening them';

  @override
  String get settingsOnlineFacts => 'Facts by number';

  @override
  String get settingsOnlineProducts => 'Products';

  @override
  String get settingsOnlineProductsDetail => 'Open Food Facts, by barcode';

  @override
  String get settingsOnlineBooks => 'Books';

  @override
  String get settingsOnlineBooksDetail => 'Open Library, by ISBN';

  @override
  String get settingsOnlineVehicles => 'Vehicles';

  @override
  String get settingsOnlineVehiclesDetail => 'NHTSA vPIC, by VIN';

  @override
  String get settingsOnlineFoot =>
      'Scanning, History and Create never need the internet.';

  @override
  String get settingsPrivacyKeeps => 'What History keeps';

  @override
  String get settingsKeep => 'Keep codes';

  @override
  String get settingsKeepDetail =>
      'Older codes go; favourites and My codes stay';

  @override
  String get settingsKeepForever => 'Forever';

  @override
  String get settingsKeepYear => '1 year';

  @override
  String get settingsKeepMonths3 => '3 months';

  @override
  String get settingsKeepMonth => '1 month';

  @override
  String get settingsKeepWeek => '1 week';

  @override
  String get settingsImages => 'Pictures of the codes';

  @override
  String get settingsPlace => 'Save the place';

  @override
  String get settingsPlaceDetail => 'Asks for your location only when on';

  @override
  String get settingsClear => 'Clear History';

  @override
  String get settingsClearTitle => 'Clear History?';

  @override
  String get settingsClearBody =>
      'Every scanned and created code goes from History on this device.';

  @override
  String get settingsClearConfirm => 'Clear';

  @override
  String get settingsCancel => 'Cancel';

  @override
  String get settingsCleared => 'History is clear';

  @override
  String get settingsPrivacyNote =>
      'No accounts, no ads, no tracking. Nothing leaves this device unless you turn on an online feature or sync.';

  @override
  String get settingsAboutDescription =>
      'Scan and make codes. Free, without ads, accounts or tracking. Open source.';

  @override
  String get settingsMadeWithAbout =>
      'The open-source Flutter package that reads and makes every code here';

  @override
  String get settingsSourceCode => 'Source code';

  @override
  String get settingsSourceCodeDetail => 'GitHub';

  @override
  String get settingsLicences => 'Open-source licences';

  @override
  String get settingsOnboardingSkip => 'Skip';

  @override
  String get settingsOnboardingContinue => 'Continue';

  @override
  String get settingsOnboardingStart => 'Start';

  @override
  String settingsOnboardingStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get settingsOnboardingWelcome => 'Scan and make any code';

  @override
  String get settingsOnboardingWelcomeBody =>
      'QR, barcodes, tickets, payments and Wi‑Fi. Free, without ads or an account.';

  @override
  String get settingsOnboardingPrivate => 'Your codes are yours';

  @override
  String get settingsOnboardingPrivateBody =>
      'What you scan and make stays with you.';

  @override
  String get settingsOnboardingDevice => 'History stays on this device';

  @override
  String get settingsOnboardingDeviceDetail =>
      'Sync only to your own iCloud or Google Drive, if you want';

  @override
  String get settingsOnboardingOffline => 'Offline unless you say so';

  @override
  String get settingsOnboardingOfflineDetail =>
      'Each online check is off until you turn it on';

  @override
  String get settingsOnboardingTracking => 'Nothing is tracked';

  @override
  String get settingsOnboardingTrackingDetail =>
      'No accounts, no ads, no analytics';

  @override
  String get settingsOnboardingCamera => 'Allow the camera';

  @override
  String get settingsOnboardingCameraBody =>
      'Only to read codes. Nothing is recorded or saved unless you keep a picture with a code.';

  @override
  String get settingsOnboardingNotNow => 'Not now: use photos and files';
}
