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

  /// Section of the Create tab: the user's own codes shown full screen in one tap.
  ///
  /// In en, this message translates to:
  /// **'My codes'**
  String get createMyCodes;

  /// First-run card of My codes: title.
  ///
  /// In en, this message translates to:
  /// **'Your Wi‑Fi or card, one tap away'**
  String get createMyCodesFirstTitle;

  /// First-run card of My codes: detail.
  ///
  /// In en, this message translates to:
  /// **'Show it full screen for guests, or from a widget on the Home Screen.'**
  String get createMyCodesFirstDetail;

  /// Button of the first-run card of My codes.
  ///
  /// In en, this message translates to:
  /// **'Add a code'**
  String get createAddCode;

  /// Section of the Create tab with the frequent kinds.
  ///
  /// In en, this message translates to:
  /// **'New code'**
  String get createNewCode;

  /// Link to and title of the page with every kind of code.
  ///
  /// In en, this message translates to:
  /// **'All kinds'**
  String get createAllKinds;

  /// Section of the Create tab with the codes made lately.
  ///
  /// In en, this message translates to:
  /// **'Made lately'**
  String get createMadeLately;

  /// Link from "Made lately" to History.
  ///
  /// In en, this message translates to:
  /// **'In History'**
  String get createInHistory;

  /// Hint of the search field on the page of all kinds.
  ///
  /// In en, this message translates to:
  /// **'Search kinds and services'**
  String get createSearchKinds;

  /// Button that clears the search field.
  ///
  /// In en, this message translates to:
  /// **'Clear the search'**
  String get createClearSearch;

  /// The search of kinds found nothing.
  ///
  /// In en, this message translates to:
  /// **'No kind matches the search'**
  String get createNoKind;

  /// Chip that shows the rest of the services.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String createMore(int count);

  /// Note under the list of kinds.
  ///
  /// In en, this message translates to:
  /// **'Boarding passes, driver’s licences and smart home setup codes are read, not made: airlines, states and device makers issue them.'**
  String get createReadOnlyKinds;

  /// Group of kinds.
  ///
  /// In en, this message translates to:
  /// **'Everyday'**
  String get createGroupEveryday;

  /// Group of kinds: links to apps and services.
  ///
  /// In en, this message translates to:
  /// **'Apps and services'**
  String get createGroupServices;

  /// Group of kinds.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get createGroupPayments;

  /// Group of kinds.
  ///
  /// In en, this message translates to:
  /// **'Accounts and devices'**
  String get createGroupAccounts;

  /// Group of kinds.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get createGroupProducts;

  /// Group of kinds.
  ///
  /// In en, this message translates to:
  /// **'Any data'**
  String get createGroupAnyData;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get createKindLink;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get createKindText;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'Wi‑Fi'**
  String get createKindWifi;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get createKindContact;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get createKindEmail;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get createKindPhone;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get createKindSms;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get createKindGeo;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get createKindEvent;

  /// Tile of the payment kinds and title of their form.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get createKindPayment;

  /// Kind of code: an EPC payment.
  ///
  /// In en, this message translates to:
  /// **'SEPA transfer'**
  String get createKindSepa;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'Swiss QR-bill'**
  String get createKindSwiss;

  /// Kind of code: Indian payment.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get createKindUpi;

  /// Kind of code: Brazilian payment.
  ///
  /// In en, this message translates to:
  /// **'PIX and EMV'**
  String get createKindPix;

  /// Kind of code: Czech payment.
  ///
  /// In en, this message translates to:
  /// **'SPAYD'**
  String get createKindSpayd;

  /// Kind of code: Russian payment, GOST R 56042.
  ///
  /// In en, this message translates to:
  /// **'GOST'**
  String get createKindGost;

  /// Kind of code: a one-time password account.
  ///
  /// In en, this message translates to:
  /// **'2FA account'**
  String get createKindOtp;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'eSIM'**
  String get createKindEsim;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'Crypto address'**
  String get createKindCrypto;

  /// Kind of code: a device to join Wi-Fi.
  ///
  /// In en, this message translates to:
  /// **'Wi‑Fi Easy Connect'**
  String get createKindWifiDpp;

  /// Kind of code: EAN, UPC, ISBN.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get createKindProduct;

  /// Kind of code: GS1 element strings.
  ///
  /// In en, this message translates to:
  /// **'GS1 with data'**
  String get createKindGs1;

  /// Kind of code: vehicle identification number.
  ///
  /// In en, this message translates to:
  /// **'VIN'**
  String get createKindVin;

  /// Kind of code.
  ///
  /// In en, this message translates to:
  /// **'Text in any format'**
  String get createKindAnyFormat;

  /// Kind of code: the bytes of a file.
  ///
  /// In en, this message translates to:
  /// **'From a file'**
  String get createKindFile;

  /// Screen reader label of the live code on the form.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get createPreview;

  /// Screen reader label of the picture of the code.
  ///
  /// In en, this message translates to:
  /// **'The code'**
  String get createPreviewLabel;

  /// Label of the format picker of the code.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get createFormat;

  /// Preview while the form is empty.
  ///
  /// In en, this message translates to:
  /// **'Fill in the form'**
  String get createFillIn;

  /// Preview while fields have problems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 field to fix} other{{count} fields to fix}}'**
  String createFieldsToFix(int count);

  /// Under createFillIn and createFieldsToFix.
  ///
  /// In en, this message translates to:
  /// **'The code appears when every field is right.'**
  String get createCodeAppears;

  /// Preview when the format cannot encode the value.
  ///
  /// In en, this message translates to:
  /// **'This format cannot hold it'**
  String get createCannotHold;

  /// Under createCannotHold.
  ///
  /// In en, this message translates to:
  /// **'Shorten the text or pick another format.'**
  String get createCannotHoldDetail;

  /// Saves the made code into History.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get createSave;

  /// Saves the made code into History and My codes.
  ///
  /// In en, this message translates to:
  /// **'Save to My codes'**
  String get createSaveToMine;

  /// Notice after saving a made code.
  ///
  /// In en, this message translates to:
  /// **'Saved to History'**
  String get createSaved;

  /// Notice after saving to My codes.
  ///
  /// In en, this message translates to:
  /// **'Added to My codes'**
  String get createAddedToMine;

  /// Label of a field that may stay empty.
  ///
  /// In en, this message translates to:
  /// **'{label} (optional)'**
  String createOptional(String label);

  /// Button in a password field.
  ///
  /// In en, this message translates to:
  /// **'Show the password'**
  String get createShowPassword;

  /// Button in a password field.
  ///
  /// In en, this message translates to:
  /// **'Hide the password'**
  String get createHidePassword;

  /// Button in the Wi-Fi password field.
  ///
  /// In en, this message translates to:
  /// **'Make a strong password'**
  String get createMakePassword;

  /// File field without a file.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get createChooseFile;

  /// Under createChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Its bytes go into the code: a few KB at most'**
  String get createFileDetail;

  /// Size of the chosen file.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 byte} other{{count} bytes}}'**
  String createFileBytes(int count);

  /// Button of the file field.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get createChoose;

  /// Button that replaces a file or a logo.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get createReplace;

  /// Label of the payment scheme picker.
  ///
  /// In en, this message translates to:
  /// **'Scheme'**
  String get createFieldScheme;

  /// A required field is empty.
  ///
  /// In en, this message translates to:
  /// **'Fill this in'**
  String get createProblemEmpty;

  /// A field is too long.
  ///
  /// In en, this message translates to:
  /// **'At most {limit} characters'**
  String createProblemTooLong(int limit);

  /// A field has a value of the wrong form.
  ///
  /// In en, this message translates to:
  /// **'Check this value'**
  String get createProblemInvalid;

  /// An IBAN, a reference or a product number has wrong check digits.
  ///
  /// In en, this message translates to:
  /// **'The check digits do not match. Look at the digits again.'**
  String get createProblemChecksum;

  /// A number is outside what the field allows.
  ///
  /// In en, this message translates to:
  /// **'Out of range'**
  String get createProblemOutOfRange;

  /// Two fields do not go together.
  ///
  /// In en, this message translates to:
  /// **'Does not go with another field'**
  String get createProblemConflict;

  /// A value that cannot be built.
  ///
  /// In en, this message translates to:
  /// **'Not supported'**
  String get createProblemUnsupported;

  /// A field needs a number.
  ///
  /// In en, this message translates to:
  /// **'Enter a number'**
  String get createProblemNumber;

  /// A date field has another form.
  ///
  /// In en, this message translates to:
  /// **'Write it as 2027-03-14 18:30'**
  String get createProblemDate;

  /// Choice of a link form: a website or an app.
  ///
  /// In en, this message translates to:
  /// **'Link to'**
  String get createFieldLinkTo;

  /// Choice of createFieldLinkTo.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get createLinkWebsite;

  /// Choice of createFieldLinkTo.
  ///
  /// In en, this message translates to:
  /// **'App or service'**
  String get createLinkService;

  /// Field: web address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get createFieldUrl;

  /// Field: which app or service a link opens.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get createFieldService;

  /// Field: what a service link takes.
  ///
  /// In en, this message translates to:
  /// **'Phone, user name or ID'**
  String get createFieldServiceValue;

  /// Field of a service link.
  ///
  /// In en, this message translates to:
  /// **'User name'**
  String get createFieldUsername;

  /// Field of a service link: an app id, an invite code.
  ///
  /// In en, this message translates to:
  /// **'ID or link'**
  String get createFieldServiceId;

  /// Field of a maps link.
  ///
  /// In en, this message translates to:
  /// **'Place or address'**
  String get createFieldPlace;

  /// Help under the WhatsApp message field.
  ///
  /// In en, this message translates to:
  /// **'The chat opens with this text typed in.'**
  String get createHelpWhatsAppMessage;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get createFieldText;

  /// Field: Wi-Fi SSID.
  ///
  /// In en, this message translates to:
  /// **'Network name'**
  String get createFieldNetwork;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get createFieldPassword;

  /// Field: Wi-Fi security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get createFieldSecurity;

  /// Wi-Fi without a password.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get createSecurityNone;

  /// Toggle of the Wi-Fi form.
  ///
  /// In en, this message translates to:
  /// **'Hidden network'**
  String get createFieldHidden;

  /// Under createFieldHidden.
  ///
  /// In en, this message translates to:
  /// **'The name is not broadcast'**
  String get createFieldHiddenDetail;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get createFieldName;

  /// Field of a contact.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get createFieldOrganization;

  /// Field of a contact.
  ///
  /// In en, this message translates to:
  /// **'Job title'**
  String get createFieldJobTitle;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get createFieldPhone;

  /// Field of a contact.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get createFieldEmail;

  /// Field of a contact.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get createFieldWebsite;

  /// Field: postal or wallet address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get createFieldAddress;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get createFieldNote;

  /// Choice of vCard or MECARD.
  ///
  /// In en, this message translates to:
  /// **'Card format'**
  String get createFieldCardFormat;

  /// Field: email address.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get createFieldEmailTo;

  /// Field of an email.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get createFieldSubject;

  /// Field.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get createFieldMessage;

  /// Choice of the call type.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get createFieldCallType;

  /// Call type: a plain phone call.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get createCallVoice;

  /// Call type.
  ///
  /// In en, this message translates to:
  /// **'FaceTime audio'**
  String get createCallFaceTimeAudio;

  /// Field of a location.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get createFieldLatitude;

  /// Field of a location.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get createFieldLongitude;

  /// Field of a location.
  ///
  /// In en, this message translates to:
  /// **'Place name'**
  String get createFieldPlaceName;

  /// Field of an event.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get createFieldEventTitle;

  /// Toggle of an event.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get createFieldAllDay;

  /// Field of an event.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get createFieldStart;

  /// Field of an event.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get createFieldEnd;

  /// Help under the start of an event.
  ///
  /// In en, this message translates to:
  /// **'Year-month-day and time, or the day only'**
  String get createHelpDateTime;

  /// Field of an event.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get createFieldLocation;

  /// Field of an event.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get createFieldDescription;

  /// Field of a payment.
  ///
  /// In en, this message translates to:
  /// **'Payee'**
  String get createFieldPayee;

  /// Field of a payment.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get createFieldAmount;

  /// Field of a payment: RF or QR reference.
  ///
  /// In en, this message translates to:
  /// **'Structured reference'**
  String get createFieldCreditorReference;

  /// Help under the structured reference of a SEPA payment.
  ///
  /// In en, this message translates to:
  /// **'An RF reference, or leave it empty and write a reference below.'**
  String get createHelpReferenceOrText;

  /// Field of a payment: free text.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get createFieldReference;

  /// Field of an address.
  ///
  /// In en, this message translates to:
  /// **'Street'**
  String get createFieldStreet;

  /// Field of an address.
  ///
  /// In en, this message translates to:
  /// **'Building'**
  String get createFieldBuilding;

  /// Field of an address.
  ///
  /// In en, this message translates to:
  /// **'Postal code'**
  String get createFieldPostalCode;

  /// Field of an address.
  ///
  /// In en, this message translates to:
  /// **'Town'**
  String get createFieldTown;

  /// Field of an address: two letters.
  ///
  /// In en, this message translates to:
  /// **'Country code'**
  String get createFieldCountry;

  /// Field of a payment.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get createFieldCurrency;

  /// Field of a UPI payment.
  ///
  /// In en, this message translates to:
  /// **'UPI ID'**
  String get createFieldUpiId;

  /// Field of a PIX payment.
  ///
  /// In en, this message translates to:
  /// **'PIX key'**
  String get createFieldPixKey;

  /// Field of a Czech payment.
  ///
  /// In en, this message translates to:
  /// **'Variable symbol'**
  String get createFieldVariableSymbol;

  /// Field of a GOST payment: account number.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get createFieldAccount;

  /// Field of a GOST payment.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get createFieldBank;

  /// Field of a GOST payment.
  ///
  /// In en, this message translates to:
  /// **'Correspondent account'**
  String get createFieldCorrespondentAccount;

  /// Field of a 2FA account: who issues it.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get createFieldIssuer;

  /// Field of a 2FA account: the user name.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get createFieldAccountName;

  /// Field of a 2FA account.
  ///
  /// In en, this message translates to:
  /// **'Secret key'**
  String get createFieldSecret;

  /// Help under the secret of a 2FA account.
  ///
  /// In en, this message translates to:
  /// **'Base32: letters A–Z and digits 2–7'**
  String get createHelpSecret;

  /// Choice of a 2FA account.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get createFieldOtpType;

  /// Type of one-time password.
  ///
  /// In en, this message translates to:
  /// **'Time-based'**
  String get createOtpTime;

  /// Type of one-time password.
  ///
  /// In en, this message translates to:
  /// **'Counter-based'**
  String get createOtpCounter;

  /// Choice of a 2FA account.
  ///
  /// In en, this message translates to:
  /// **'Digits'**
  String get createFieldDigits;

  /// Field of a 2FA account, in seconds.
  ///
  /// In en, this message translates to:
  /// **'New code every'**
  String get createFieldPeriod;

  /// Field of a 2FA account.
  ///
  /// In en, this message translates to:
  /// **'Counter'**
  String get createFieldCounter;

  /// Field of an eSIM.
  ///
  /// In en, this message translates to:
  /// **'SM-DP+ address'**
  String get createFieldSmdp;

  /// Field of an eSIM: matching ID.
  ///
  /// In en, this message translates to:
  /// **'Activation code'**
  String get createFieldMatchingId;

  /// Toggle of an eSIM.
  ///
  /// In en, this message translates to:
  /// **'Asks for a confirmation code'**
  String get createFieldConfirmationCode;

  /// Field of Wi-Fi Easy Connect.
  ///
  /// In en, this message translates to:
  /// **'Public key'**
  String get createFieldPublicKey;

  /// Field of Wi-Fi Easy Connect.
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get createFieldChannels;

  /// Field of Wi-Fi Easy Connect.
  ///
  /// In en, this message translates to:
  /// **'Device information'**
  String get createFieldDeviceInfo;

  /// Field of a product code.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get createFieldNumber;

  /// Help under the product number.
  ///
  /// In en, this message translates to:
  /// **'Without the last digit, it is worked out for you.'**
  String get createHelpCheckDigit;

  /// Field of GS1 data.
  ///
  /// In en, this message translates to:
  /// **'Expiry date (17)'**
  String get createFieldExpiry;

  /// Help under the GS1 expiry date.
  ///
  /// In en, this message translates to:
  /// **'Year, month and day: YYMMDD'**
  String get createHelpExpiry;

  /// Field of GS1 data.
  ///
  /// In en, this message translates to:
  /// **'Batch (10)'**
  String get createFieldBatch;

  /// Field of GS1 data.
  ///
  /// In en, this message translates to:
  /// **'Serial (21)'**
  String get createFieldSerial;

  /// Help under the VIN.
  ///
  /// In en, this message translates to:
  /// **'17 letters and digits, no I, O or Q'**
  String get createHelpVin;

  /// Field of a code in any format.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get createFieldData;

  /// Field of a code from a file.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get createFieldFile;

  /// Title of the style editor; button in the preview that opens it.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get createStyle;

  /// Button that closes a page without keeping changes.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get createClose;

  /// Button of the style editor: back to the classic style.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get createReset;

  /// Button of the style editor that keeps the style.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get createDone;

  /// Button that closes a dialog without doing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get createCancel;

  /// Last tile of the row of styles: saves the current one.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get createSaveStyleShort;

  /// Part of the style editor.
  ///
  /// In en, this message translates to:
  /// **'Shape'**
  String get createStyleShape;

  /// Part of the style editor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get createStyleColour;

  /// Part of the style editor.
  ///
  /// In en, this message translates to:
  /// **'Logo'**
  String get createStyleLogo;

  /// Part of the style editor: text and card around the code.
  ///
  /// In en, this message translates to:
  /// **'Frame'**
  String get createStyleFrame;

  /// Label of the shape of the small squares of a code.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get createModules;

  /// Label of the shape of the three big corner squares of a QR code.
  ///
  /// In en, this message translates to:
  /// **'Eyes'**
  String get createEyes;

  /// Shape choice.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get createShapeSquare;

  /// Shape choice.
  ///
  /// In en, this message translates to:
  /// **'Rounded'**
  String get createShapeRounded;

  /// Shape choice of the modules.
  ///
  /// In en, this message translates to:
  /// **'Dots'**
  String get createShapeDots;

  /// Shape choice of the eyes.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get createShapeCircle;

  /// Toggle: empty margin around the code.
  ///
  /// In en, this message translates to:
  /// **'Quiet zone'**
  String get createQuietZone;

  /// Detail of the quiet zone toggle.
  ///
  /// In en, this message translates to:
  /// **'An empty margin that helps cameras find the code'**
  String get createQuietZoneDetail;

  /// Label of the colour choice.
  ///
  /// In en, this message translates to:
  /// **'Code colour'**
  String get createCodeColour;

  /// Colour choice: one colour.
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get createSolid;

  /// Colour choice: two colours.
  ///
  /// In en, this message translates to:
  /// **'Gradient'**
  String get createGradient;

  /// Screen reader label of a colour swatch.
  ///
  /// In en, this message translates to:
  /// **'Colour {colour}'**
  String createColourLabel(String colour);

  /// Label of the gradient direction.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get createDirection;

  /// Gradient direction.
  ///
  /// In en, this message translates to:
  /// **'Diagonal'**
  String get createDiagonal;

  /// Gradient direction: left to right.
  ///
  /// In en, this message translates to:
  /// **'Across'**
  String get createAcross;

  /// Gradient direction: top to bottom.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get createDown;

  /// Label of the background colour.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get createBackground;

  /// Background choice.
  ///
  /// In en, this message translates to:
  /// **'Transparent'**
  String get createTransparent;

  /// Contrast of the code colour with the background.
  ///
  /// In en, this message translates to:
  /// **'Contrast {ratio}:1.'**
  String createContrastOne(String ratio);

  /// Contrast of the two gradient colours with the background.
  ///
  /// In en, this message translates to:
  /// **'Contrast {light}:1 at the light end, {dark}:1 at the dark end.'**
  String createContrastTwo(String light, String dark);

  /// Advice under the contrast.
  ///
  /// In en, this message translates to:
  /// **'Keep the code darker than the background, 3:1 or more, so every camera reads it.'**
  String get createContrastAdvice;

  /// Label of the built-in logos.
  ///
  /// In en, this message translates to:
  /// **'Built in'**
  String get createBuiltIn;

  /// Logo choice: no logo.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get createNoLogo;

  /// Logo choice: picks an image.
  ///
  /// In en, this message translates to:
  /// **'Your image'**
  String get createYourImage;

  /// Label of the logo size, in percent of the code.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get createLogoSize;

  /// Toggle: no modules behind the logo.
  ///
  /// In en, this message translates to:
  /// **'Clear behind the logo'**
  String get createClearBehind;

  /// Detail of the clear behind toggle.
  ///
  /// In en, this message translates to:
  /// **'The logo sits on the background, not on the modules'**
  String get createClearBehindDetail;

  /// Note under the logo controls. level is a QR error correction level letter.
  ///
  /// In en, this message translates to:
  /// **'The logo hides part of the code: error correction rises to {level} so it still reads.'**
  String createLogoNote(String level);

  /// Field: text above the code.
  ///
  /// In en, this message translates to:
  /// **'Above'**
  String get createAbove;

  /// Field: text below the code.
  ///
  /// In en, this message translates to:
  /// **'Below'**
  String get createBelow;

  /// Hint of the text above the code.
  ///
  /// In en, this message translates to:
  /// **'Scan me'**
  String get createScanMe;

  /// Label of the frame text size.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get createTextSize;

  /// Toggle: a rounded card behind the code and text.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get createCard;

  /// Detail of the card toggle.
  ///
  /// In en, this message translates to:
  /// **'A rounded card behind the code and its text'**
  String get createCardDetail;

  /// Label of the card colour.
  ///
  /// In en, this message translates to:
  /// **'Card colour'**
  String get createCardColour;

  /// Label of the card corners.
  ///
  /// In en, this message translates to:
  /// **'Corners'**
  String get createCorners;

  /// Corner choice.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get createSmall;

  /// Corner choice.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get createLarge;

  /// Title of the sheet that saves a style.
  ///
  /// In en, this message translates to:
  /// **'Save as a style'**
  String get createSaveStyle;

  /// Toggle of the save style sheet.
  ///
  /// In en, this message translates to:
  /// **'Keep the logo'**
  String get createKeepLogo;

  /// Toggle of the save style sheet.
  ///
  /// In en, this message translates to:
  /// **'Keep the text'**
  String get createKeepText;

  /// Detail of the keep text toggle.
  ///
  /// In en, this message translates to:
  /// **'Usually the text belongs to one code'**
  String get createKeepTextDetail;

  /// Toggle of the save style sheet.
  ///
  /// In en, this message translates to:
  /// **'Use for every new code'**
  String get createUseForNew;

  /// Detail of the use for new toggle.
  ///
  /// In en, this message translates to:
  /// **'New codes start in this style'**
  String get createUseForNewDetail;

  /// Main button of the save style sheet.
  ///
  /// In en, this message translates to:
  /// **'Save style'**
  String get createSaveStyleButton;

  /// Notice after a style is saved.
  ///
  /// In en, this message translates to:
  /// **'Style saved'**
  String get createStyleSaved;

  /// Dialog before a saved style is deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete the style “{name}”?'**
  String createDeleteStyleTitle(String name);

  /// Button that deletes a saved style.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get createDeleteStyle;

  /// Name of the plain style in the preview.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get createStyleClassic;

  /// Button under the row of styles that deletes the saved style picked.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”'**
  String createDeleteStyleNamed(String name);

  /// Main button of a Create form and title of the export sheet.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get createExport;

  /// Title of the sheet that checks a code before export.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get createCheck;

  /// Verdict of the check: the code reads well.
  ///
  /// In en, this message translates to:
  /// **'Ready to print'**
  String get createCheckOk;

  /// Verdict of the check: the code reads, with a warning.
  ///
  /// In en, this message translates to:
  /// **'Reads, but not everywhere'**
  String get createCheckWarn;

  /// Verdict of the check: the code does not read back.
  ///
  /// In en, this message translates to:
  /// **'Does not read'**
  String get createCheckBad;

  /// Point of the check.
  ///
  /// In en, this message translates to:
  /// **'Reads back'**
  String get createCheckReads;

  /// Detail of the read back point. flutter_zxing is the name of the reading engine.
  ///
  /// In en, this message translates to:
  /// **'flutter_zxing read it and got the same data'**
  String get createCheckReadsDetail;

  /// Point of the check.
  ///
  /// In en, this message translates to:
  /// **'Does not read back'**
  String get createCheckNotReads;

  /// Detail when the code does not read back.
  ///
  /// In en, this message translates to:
  /// **'Try a plainer style or more contrast'**
  String get createCheckNotReadsDetail;

  /// Why the code does not read.
  ///
  /// In en, this message translates to:
  /// **'The logo hides {hides} % of the code; error correction restores at most {restores} %'**
  String createCheckLogoTooBig(String hides, String restores);

  /// Point of the check.
  ///
  /// In en, this message translates to:
  /// **'Contrast {ratio} : 1 at the lightest point'**
  String createCheckContrast(String ratio);

  /// Detail of a good contrast.
  ///
  /// In en, this message translates to:
  /// **'Above 3 : 1, so phone cameras read it'**
  String get createCheckContrastOk;

  /// Detail of a low contrast.
  ///
  /// In en, this message translates to:
  /// **'Below 3 : 1: older phones and dim light may miss it'**
  String get createCheckContrastLow;

  /// Detail of an inverted code.
  ///
  /// In en, this message translates to:
  /// **'A light code on a dark ground: some readers miss it'**
  String get createCheckInverted;

  /// Point of the check.
  ///
  /// In en, this message translates to:
  /// **'The logo hides {hides} % of the code'**
  String createCheckLogo(String hides);

  /// Detail of the logo point.
  ///
  /// In en, this message translates to:
  /// **'Error correction restores up to {restores} %'**
  String createCheckLogoRestores(String restores);

  /// Detail of the logo point for formats other than QR.
  ///
  /// In en, this message translates to:
  /// **'This format does not say how much it restores'**
  String get createCheckLogoUnknown;

  /// Point of the check: the smallest print size.
  ///
  /// In en, this message translates to:
  /// **'Prints from {cm} cm wide'**
  String createCheckSize(String cm);

  /// Detail of the size point.
  ///
  /// In en, this message translates to:
  /// **'At arm’s length; {px} px on a screen'**
  String createCheckSizeDetail(int px);

  /// Summary of the check at the top of the export sheet.
  ///
  /// In en, this message translates to:
  /// **'Reads back · contrast {ratio} : 1 · from {cm} cm'**
  String createCheckSummary(String ratio, String cm);

  /// Fix of the check: darkens the code.
  ///
  /// In en, this message translates to:
  /// **'Use darker colours'**
  String get createFixContrast;

  /// Fix of the check.
  ///
  /// In en, this message translates to:
  /// **'Make the logo smaller'**
  String get createFixLogoSmaller;

  /// Fix of the check.
  ///
  /// In en, this message translates to:
  /// **'Remove the logo'**
  String get createFixLogoRemove;

  /// Fix of the check.
  ///
  /// In en, this message translates to:
  /// **'Back to the classic style'**
  String get createFixClassic;

  /// Button of the check that ignores a warning.
  ///
  /// In en, this message translates to:
  /// **'Export as it is'**
  String get createExportAnyway;

  /// Note under the fixes of an unreadable code.
  ///
  /// In en, this message translates to:
  /// **'Export stays off until the code reads.'**
  String get createExportOff;

  /// Label of the PNG size.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get createImageSize;

  /// Background choice of an export: the style's own background.
  ///
  /// In en, this message translates to:
  /// **'As styled'**
  String get createBackgroundAsStyled;

  /// Toggle of an export.
  ///
  /// In en, this message translates to:
  /// **'Frame and text'**
  String get createFrameAndText;

  /// Field of an export.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get createFileName;

  /// Note of the SVG export.
  ///
  /// In en, this message translates to:
  /// **'Vector: sharp at any size, for designers and print shops.'**
  String get createSvgNote;

  /// Label of the PDF paper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get createPaper;

  /// Paper choice of a PDF: the page is as big as the code.
  ///
  /// In en, this message translates to:
  /// **'The code’s own size'**
  String get createPaperCode;

  /// Row of the PDF export: the width of the code.
  ///
  /// In en, this message translates to:
  /// **'Code size'**
  String get createCodeSize;

  /// Detail of the code size.
  ///
  /// In en, this message translates to:
  /// **'{cm} cm is the smallest that reads'**
  String createCodeSizeDetail(String cm);

  /// Button of a stepper.
  ///
  /// In en, this message translates to:
  /// **'Smaller'**
  String get createLess;

  /// Button of a stepper.
  ///
  /// In en, this message translates to:
  /// **'Larger'**
  String get createMore2;

  /// Export action.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get createShare;

  /// Export action: saves to the photo library.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get createPhotos;

  /// Export action: saves a file.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get createFiles;

  /// Export action.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get createCopy;

  /// Export action.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get createPrint;

  /// Notice after an export is saved.
  ///
  /// In en, this message translates to:
  /// **'File saved'**
  String get createFileSaved;

  /// Notice after a PNG is copied.
  ///
  /// In en, this message translates to:
  /// **'Image copied'**
  String get createImageCopied;

  /// Notice after an SVG is copied as text.
  ///
  /// In en, this message translates to:
  /// **'SVG copied'**
  String get createSvgCopied;

  /// Notice when an export fails.
  ///
  /// In en, this message translates to:
  /// **'Could not make the file'**
  String get createExportFailed;

  /// Button of the My codes page.
  ///
  /// In en, this message translates to:
  /// **'Remove from My codes'**
  String get createRemoveFromMine;

  /// Note under the remove button.
  ///
  /// In en, this message translates to:
  /// **'The code stays in History.'**
  String get createRemoveFromMineDetail;

  /// Tooltip of the button that opens more actions.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get createMoreActions;

  /// Screen reader label of the page dots of My codes.
  ///
  /// In en, this message translates to:
  /// **'Code {index} of {count}'**
  String createCodeOf(int index, int count);

  /// Button that opens the form of a made code.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get createEdit;

  /// Note at the bottom of the My codes page.
  ///
  /// In en, this message translates to:
  /// **'Brightness is up while this is open'**
  String get createBrightnessUp;

  /// Shown instead of a 2FA code, which is saved without its secret.
  ///
  /// In en, this message translates to:
  /// **'This code keeps no secret, so it cannot be drawn again.'**
  String get createCannotRedraw;

  /// Button beside a Wi-Fi password.
  ///
  /// In en, this message translates to:
  /// **'Copy the password'**
  String get createCopyPassword;

  /// Notice after the password is copied.
  ///
  /// In en, this message translates to:
  /// **'Password copied'**
  String get createPasswordCopied;

  /// Label of the list of what a code holds.
  ///
  /// In en, this message translates to:
  /// **'In the code'**
  String get createInTheCode;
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
