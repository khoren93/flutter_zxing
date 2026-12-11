import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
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

  /// Title of the sheet of sources over the camera.
  ///
  /// In en, this message translates to:
  /// **'Read codes from'**
  String get importReadFrom;

  /// Source: the photo library.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get importPhotos;

  /// Second line of Photos.
  ///
  /// In en, this message translates to:
  /// **'One or several at once'**
  String get importPhotosDetail;

  /// Source: the file picker.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get importFiles;

  /// Second line of Files.
  ///
  /// In en, this message translates to:
  /// **'Images and PDF, every page'**
  String get importFilesDetail;

  /// Source: the clipboard; also the name of what came from it.
  ///
  /// In en, this message translates to:
  /// **'Clipboard'**
  String get importClipboard;

  /// Second line of Clipboard.
  ///
  /// In en, this message translates to:
  /// **'An image or text you copied'**
  String get importClipboardDetail;

  /// Note under the sources.
  ///
  /// In en, this message translates to:
  /// **'On a tablet or a computer, drop files anywhere in the app.'**
  String get importDropHint;

  /// Shown when Paste finds nothing to read.
  ///
  /// In en, this message translates to:
  /// **'The clipboard has no image or text'**
  String get importClipboardEmpty;

  /// Button on the Scan page of computers.
  ///
  /// In en, this message translates to:
  /// **'Open files'**
  String get importOpenFiles;

  /// Button on the Scan page of computers: reads the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get importPaste;

  /// Stops reading; what was found is kept.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get importStop;

  /// Section over the codes found while reading.
  ///
  /// In en, this message translates to:
  /// **'Found so far'**
  String get importFoundSoFar;

  /// Copies the text of every code found.
  ///
  /// In en, this message translates to:
  /// **'Copy all'**
  String get importCopyAll;

  /// Shares the text of every code found.
  ///
  /// In en, this message translates to:
  /// **'Share all'**
  String get importShareAll;

  /// Shown once the codes were copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get importCopied;

  /// Note under the codes found.
  ///
  /// In en, this message translates to:
  /// **'Saved to History.'**
  String get importSaved;

  /// Column of the table of codes found.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get importColCode;

  /// Column of the table of codes found.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get importColKind;

  /// Column of the table of codes found.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get importColFormat;

  /// Column of the table of codes found: file and page.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get importColWhere;

  /// Shown after Stop.
  ///
  /// In en, this message translates to:
  /// **'Stopped: the codes found are kept.'**
  String get importStopped;

  /// Filter of the pages of a PDF.
  ///
  /// In en, this message translates to:
  /// **'All pages'**
  String get importAllPages;

  /// Filter of the pages of a PDF.
  ///
  /// In en, this message translates to:
  /// **'With codes'**
  String get importWithCodes;

  /// Title when a photo has no code.
  ///
  /// In en, this message translates to:
  /// **'No code found in this photo'**
  String get importNoCodePhoto;

  /// Under the title.
  ///
  /// In en, this message translates to:
  /// **'If there is one, it may be too small, blurred or cut off.'**
  String get importNoCodePhotoWhy;

  /// Title when files have no code.
  ///
  /// In en, this message translates to:
  /// **'No codes found'**
  String get importNoCodes;

  /// Tip for a better photo.
  ///
  /// In en, this message translates to:
  /// **'Sharper'**
  String get importTipSharper;

  /// Tip for a better photo.
  ///
  /// In en, this message translates to:
  /// **'Hold still, or tap the code before the photo'**
  String get importTipSharperDetail;

  /// Tip for a better photo.
  ///
  /// In en, this message translates to:
  /// **'Closer'**
  String get importTipCloser;

  /// Tip for a better photo.
  ///
  /// In en, this message translates to:
  /// **'The code should fill about a third of the photo'**
  String get importTipCloserDetail;

  /// Tip for a better photo.
  ///
  /// In en, this message translates to:
  /// **'Even light'**
  String get importTipLight;

  /// Tip for a better photo.
  ///
  /// In en, this message translates to:
  /// **'No glare on glossy paper or screens'**
  String get importTipLightDetail;

  /// Picks another photo.
  ///
  /// In en, this message translates to:
  /// **'Another photo'**
  String get importAnotherPhoto;

  /// Picks other files.
  ///
  /// In en, this message translates to:
  /// **'Other files'**
  String get importOtherFiles;

  /// Field of the password of a PDF.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get importPassword;

  /// Body of the password dialog.
  ///
  /// In en, this message translates to:
  /// **'Type it to read the codes inside. It is used once and not kept.'**
  String get importPasswordBody;

  /// Under the password field.
  ///
  /// In en, this message translates to:
  /// **'Wrong password. Try again.'**
  String get importPasswordWrong;

  /// Opens the PDF with the password.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get importOpen;

  /// Goes on without the locked PDF.
  ///
  /// In en, this message translates to:
  /// **'Skip this file'**
  String get importSkipFile;

  /// Shown while files are dragged over the app.
  ///
  /// In en, this message translates to:
  /// **'Release to read the files'**
  String get importDropRelease;

  /// Title while a file is read.
  ///
  /// In en, this message translates to:
  /// **'Reading {file}'**
  String importReading(String file);

  /// Progress in a PDF.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String importReadingPage(int page, int count);

  /// The time left.
  ///
  /// In en, this message translates to:
  /// **'About {duration}'**
  String importAbout(String duration);

  /// How many codes were found while reading.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No codes yet} one{1 code so far} other{{count} codes so far}}'**
  String importSoFar(int count);

  /// A number of codes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 code} other{{count} codes}}'**
  String importCodes(int count);

  /// A number of files.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 file} other{{count} files}}'**
  String importFileCount(int count);

  /// A number of pages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 page} other{{count} pages}}'**
  String importPageCount(int count);

  /// Codes and the pages they are on, as in "5 codes on 3 pages".
  ///
  /// In en, this message translates to:
  /// **'{codes} on {pages}'**
  String importCodesOnPages(String codes, String pages);

  /// Codes and their files, as in "6 codes in 2 files".
  ///
  /// In en, this message translates to:
  /// **'{codes} in {files}'**
  String importCodesInFiles(String codes, String files);

  /// A page of a PDF.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String importPage(int page);

  /// Where a code was found: its file and page.
  ///
  /// In en, this message translates to:
  /// **'{file} · p. {page}'**
  String importWhere(String file, int page);

  /// Button under the pages of a PDF.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Show 1 code} other{Show {count} codes}}'**
  String importShowCodes(int count);

  /// Note under the codes found.
  ///
  /// In en, this message translates to:
  /// **'Saved to History in the folder “{folder}”.'**
  String importSavedFolder(String folder);

  /// Shown when a file has no codes.
  ///
  /// In en, this message translates to:
  /// **'Nothing was found in {file}.'**
  String importNoCodesIn(String file);

  /// A file that could not be read.
  ///
  /// In en, this message translates to:
  /// **'{file} is not a picture or a PDF the app can read.'**
  String importUnreadable(String file);

  /// A PDF skipped without its password.
  ///
  /// In en, this message translates to:
  /// **'{file} was skipped: it has a password.'**
  String importLocked(String file);

  /// Title of the password dialog.
  ///
  /// In en, this message translates to:
  /// **'{file} has a password'**
  String importPasswordTitle(String file);

  /// Name of the History folder of codes from several files.
  ///
  /// In en, this message translates to:
  /// **'Files, {date}'**
  String importFolderFiles(String date);

  /// The title of the page of one photo without a code.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get importPhoto;

  /// Opens the photo to choose the part with the code, and the title of that screen.
  ///
  /// In en, this message translates to:
  /// **'Crop to the code'**
  String get importCrop;

  /// Under the photo on the crop screen.
  ///
  /// In en, this message translates to:
  /// **'Drag the frame onto the code; drag a corner to change its size'**
  String get importCropHint;

  /// Reads the part of the photo in the frame.
  ///
  /// In en, this message translates to:
  /// **'Read this part'**
  String get importCropRead;

  /// What a screen reader says for the frame on the photo.
  ///
  /// In en, this message translates to:
  /// **'The part to read'**
  String get importCropFrame;

  /// How to move the frame from the keyboard.
  ///
  /// In en, this message translates to:
  /// **'Arrows move it; Shift with arrows changes its size'**
  String get importCropFrameHint;

  /// The part of the photo had no code.
  ///
  /// In en, this message translates to:
  /// **'No code in this part'**
  String get importCropNothing;

  /// Under importCropNothing.
  ///
  /// In en, this message translates to:
  /// **'Move the frame onto the code and read again.'**
  String get importCropNothingDetail;

  /// Where a code was found: a part of a photo.
  ///
  /// In en, this message translates to:
  /// **'{file} · part'**
  String importPart(String file);

  /// Opens the kinds of code the camera reads.
  ///
  /// In en, this message translates to:
  /// **'Codes to read'**
  String get settingsCodesToRead;

  /// The value of settingsCodesToRead when every kind is read.
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String settingsCodesAll(int count);

  /// How many kinds of code are read, of all of them.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total}'**
  String settingsCodesSome(int count, int total);

  /// The theme picker in Appearance.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// The theme follows the system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// The light theme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// The dark theme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// The accent colour picker in Appearance.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get settingsAccent;

  /// An accent colour, read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'Mint'**
  String get settingsAccentMint;

  /// An accent colour, read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get settingsAccentBlue;

  /// An accent colour, read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get settingsAccentViolet;

  /// An accent colour, read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'Coral'**
  String get settingsAccentCoral;

  /// An accent colour, read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get settingsAccentPink;

  /// Section label in Settings: online features and privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy and data'**
  String get settingsPrivacyData;

  /// The page and row of the features that use the internet.
  ///
  /// In en, this message translates to:
  /// **'Online features'**
  String get settingsOnline;

  /// The value of settingsOnline when no online feature is on.
  ///
  /// In en, this message translates to:
  /// **'All off'**
  String get settingsOnlineAllOff;

  /// The value of settingsOnline: how many online features are on.
  ///
  /// In en, this message translates to:
  /// **'{count} on'**
  String settingsOnlineSomeOn(int count);

  /// The page and row of what History keeps. Becomes 'Privacy and lock' with the History lock (C3-04).
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacy;

  /// Section label and the title of the About page.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAboutApp;

  /// Under the app's name in Settings. Placeholder text, final in R-02.
  ///
  /// In en, this message translates to:
  /// **'{version} · free and open source'**
  String settingsAboutVersionLine(String version);

  /// Opens flutter_zxing on pub.dev. Placeholder text, final in R-02.
  ///
  /// In en, this message translates to:
  /// **'Made with flutter_zxing'**
  String get settingsMadeWith;

  /// Under settingsMadeWith in Settings. Placeholder text, final in R-02.
  ///
  /// In en, this message translates to:
  /// **'The open-source package that reads and makes the codes'**
  String get settingsMadeWithDetail;

  /// Screen reader label of the All / Only these switch.
  ///
  /// In en, this message translates to:
  /// **'Which codes'**
  String get settingsFormatsWhich;

  /// Read every kind of code.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get settingsFormatsAll;

  /// Read only the chosen kinds of code.
  ///
  /// In en, this message translates to:
  /// **'Only these'**
  String get settingsFormatsOnly;

  /// Label of the 2D code kinds.
  ///
  /// In en, this message translates to:
  /// **'2D codes'**
  String get settingsFormats2d;

  /// Label of the linear barcode kinds.
  ///
  /// In en, this message translates to:
  /// **'Barcodes'**
  String get settingsFormats1d;

  /// Label of more reading options.
  ///
  /// In en, this message translates to:
  /// **'Also'**
  String get settingsFormatsAlso;

  /// Reads codes printed light on a dark ground.
  ///
  /// In en, this message translates to:
  /// **'Light codes on dark'**
  String get settingsFormatsInverted;

  /// Under settingsFormatsInverted.
  ///
  /// In en, this message translates to:
  /// **'Reads codes printed in reverse colours'**
  String get settingsFormatsInvertedDetail;

  /// Reads codes seen in a mirror.
  ///
  /// In en, this message translates to:
  /// **'Mirrored codes'**
  String get settingsFormatsMirrored;

  /// Under settingsFormatsMirrored.
  ///
  /// In en, this message translates to:
  /// **'Seen through glass or in a mirror'**
  String get settingsFormatsMirroredDetail;

  /// Note at the end of Codes to read.
  ///
  /// In en, this message translates to:
  /// **'Fewer kinds read a little faster and give fewer false reads from printed text. Photos and files always try every kind.'**
  String get settingsFormatsNote;

  /// Heading of the Online features page.
  ///
  /// In en, this message translates to:
  /// **'Off until you turn them on'**
  String get settingsOnlineHeadline;

  /// Under settingsOnlineHeadline.
  ///
  /// In en, this message translates to:
  /// **'With one off, its result page shows a button that asks once. ZXScanner has no servers of its own.'**
  String get settingsOnlineIntro;

  /// Label of the online checks of links.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get settingsOnlineLinks;

  /// Checks a link with Google Safe Browsing.
  ///
  /// In en, this message translates to:
  /// **'Check with Safe Browsing'**
  String get settingsOnlineSafeBrowsing;

  /// Under settingsOnlineSafeBrowsing: what goes where.
  ///
  /// In en, this message translates to:
  /// **'Sends the link to Google before you open it'**
  String get settingsOnlineSafeBrowsingDetail;

  /// Follows short links.
  ///
  /// In en, this message translates to:
  /// **'See where short links lead'**
  String get settingsOnlineShortLinks;

  /// Under settingsOnlineShortLinks: what goes where.
  ///
  /// In en, this message translates to:
  /// **'Follows bit.ly and similar links without opening them'**
  String get settingsOnlineShortLinksDetail;

  /// Label of the online facts about products, books and vehicles.
  ///
  /// In en, this message translates to:
  /// **'Facts by number'**
  String get settingsOnlineFacts;

  /// Product facts by barcode.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get settingsOnlineProducts;

  /// Under settingsOnlineProducts: the service.
  ///
  /// In en, this message translates to:
  /// **'Open Food Facts, by barcode'**
  String get settingsOnlineProductsDetail;

  /// Book facts by ISBN.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get settingsOnlineBooks;

  /// Under settingsOnlineBooks: the service.
  ///
  /// In en, this message translates to:
  /// **'Open Library, by ISBN'**
  String get settingsOnlineBooksDetail;

  /// Vehicle facts by VIN.
  ///
  /// In en, this message translates to:
  /// **'Vehicles'**
  String get settingsOnlineVehicles;

  /// Under settingsOnlineVehicles: the service.
  ///
  /// In en, this message translates to:
  /// **'NHTSA vPIC, by VIN'**
  String get settingsOnlineVehiclesDetail;

  /// At the end of the Online features page.
  ///
  /// In en, this message translates to:
  /// **'Scanning, History and Create never need the internet.'**
  String get settingsOnlineFoot;

  /// Label of what History keeps.
  ///
  /// In en, this message translates to:
  /// **'What History keeps'**
  String get settingsPrivacyKeeps;

  /// How long History keeps codes.
  ///
  /// In en, this message translates to:
  /// **'Keep codes'**
  String get settingsKeep;

  /// Under settingsKeep.
  ///
  /// In en, this message translates to:
  /// **'Older codes go; favourites and My codes stay'**
  String get settingsKeepDetail;

  /// History keeps codes forever.
  ///
  /// In en, this message translates to:
  /// **'Forever'**
  String get settingsKeepForever;

  /// History keeps codes for a year.
  ///
  /// In en, this message translates to:
  /// **'1 year'**
  String get settingsKeepYear;

  /// History keeps codes for 3 months.
  ///
  /// In en, this message translates to:
  /// **'3 months'**
  String get settingsKeepMonths3;

  /// History keeps codes for a month.
  ///
  /// In en, this message translates to:
  /// **'1 month'**
  String get settingsKeepMonth;

  /// History keeps codes for a week.
  ///
  /// In en, this message translates to:
  /// **'1 week'**
  String get settingsKeepWeek;

  /// Keeps a picture of each code with it.
  ///
  /// In en, this message translates to:
  /// **'Pictures of the codes'**
  String get settingsImages;

  /// Keeps where each code was scanned.
  ///
  /// In en, this message translates to:
  /// **'Save the place'**
  String get settingsPlace;

  /// Under settingsPlace.
  ///
  /// In en, this message translates to:
  /// **'Asks for your location only when on'**
  String get settingsPlaceDetail;

  /// Deletes every code in History.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get settingsClear;

  /// Title of the confirmation before clearing History.
  ///
  /// In en, this message translates to:
  /// **'Clear History?'**
  String get settingsClearTitle;

  /// Body of the confirmation before clearing History.
  ///
  /// In en, this message translates to:
  /// **'Every scanned and created code goes from History on this device.'**
  String get settingsClearBody;

  /// Confirms clearing History.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get settingsClearConfirm;

  /// Closes a confirmation without doing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsCancel;

  /// Shown after History was cleared.
  ///
  /// In en, this message translates to:
  /// **'History is clear'**
  String get settingsCleared;

  /// Note at the end of the Privacy page.
  ///
  /// In en, this message translates to:
  /// **'No accounts, no ads, no tracking. Nothing leaves this device unless you turn on an online feature or sync.'**
  String get settingsPrivacyNote;

  /// Under the app's name on the About page. Placeholder text, final in R-02.
  ///
  /// In en, this message translates to:
  /// **'Scan and make codes. Free, without ads, accounts or tracking. Open source.'**
  String get settingsAboutDescription;

  /// Under settingsMadeWith on the About page. Placeholder text, final in R-02.
  ///
  /// In en, this message translates to:
  /// **'The open-source Flutter package that reads and makes every code here'**
  String get settingsMadeWithAbout;

  /// Opens the app's source code. Placeholder text, final in R-02.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get settingsSourceCode;

  /// Under settingsSourceCode: where the code is.
  ///
  /// In en, this message translates to:
  /// **'GitHub'**
  String get settingsSourceCodeDetail;

  /// Opens the licences of the app's packages and fonts.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get settingsLicences;

  /// Skips the first-run pages.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get settingsOnboardingSkip;

  /// Goes to the next first-run page.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get settingsOnboardingContinue;

  /// Ends the first-run pages where there is no camera step.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get settingsOnboardingStart;

  /// Screen reader text of the step dots.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String settingsOnboardingStep(int step, int total);

  /// Title of the first first-run page. Placeholder text, final in R-02.
  ///
  /// In en, this message translates to:
  /// **'Scan and make any code'**
  String get settingsOnboardingWelcome;

  /// Under settingsOnboardingWelcome. Placeholder text, final in R-02.
  ///
  /// In en, this message translates to:
  /// **'QR, barcodes, tickets, payments and Wi‑Fi. Free, without ads or an account.'**
  String get settingsOnboardingWelcomeBody;

  /// Title of the second first-run page. Placeholder text, final in R-02.
  ///
  /// In en, this message translates to:
  /// **'Your codes are yours'**
  String get settingsOnboardingPrivate;

  /// Under settingsOnboardingPrivate. Placeholder text, final in R-02.
  ///
  /// In en, this message translates to:
  /// **'What you scan and make stays with you.'**
  String get settingsOnboardingPrivateBody;

  /// A promise on the second first-run page.
  ///
  /// In en, this message translates to:
  /// **'History stays on this device'**
  String get settingsOnboardingDevice;

  /// Under settingsOnboardingDevice.
  ///
  /// In en, this message translates to:
  /// **'Sync only to your own iCloud or Google Drive, if you want'**
  String get settingsOnboardingDeviceDetail;

  /// A promise on the second first-run page.
  ///
  /// In en, this message translates to:
  /// **'Offline unless you say so'**
  String get settingsOnboardingOffline;

  /// Under settingsOnboardingOffline.
  ///
  /// In en, this message translates to:
  /// **'Each online check is off until you turn it on'**
  String get settingsOnboardingOfflineDetail;

  /// A promise on the second first-run page.
  ///
  /// In en, this message translates to:
  /// **'Nothing is tracked'**
  String get settingsOnboardingTracking;

  /// Under settingsOnboardingTracking.
  ///
  /// In en, this message translates to:
  /// **'No accounts, no ads, no analytics'**
  String get settingsOnboardingTrackingDetail;

  /// Title of the camera first-run page, and its button.
  ///
  /// In en, this message translates to:
  /// **'Allow the camera'**
  String get settingsOnboardingCamera;

  /// Under settingsOnboardingCamera. Placeholder text, final in R-02.
  ///
  /// In en, this message translates to:
  /// **'Only to read codes. Nothing is recorded or saved unless you keep a picture with a code.'**
  String get settingsOnboardingCameraBody;

  /// Ends the first-run pages without the camera and offers photos and files.
  ///
  /// In en, this message translates to:
  /// **'Not now: use photos and files'**
  String get settingsOnboardingNotNow;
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
