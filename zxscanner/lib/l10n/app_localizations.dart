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

  /// The button that lets the user select an area of the screen and reads the codes in it; also the name of that picture in the import.
  ///
  /// In en, this message translates to:
  /// **'Screen area'**
  String get scanScreenArea;

  /// Shown on Linux when no screenshot tool that can select an area is installed.
  ///
  /// In en, this message translates to:
  /// **'To read an area of the screen, install a screenshot tool: grim and slurp, Spectacle, GNOME Screenshot, Flameshot, maim or scrot.'**
  String get scanScreenAreaUnavailable;

  /// Menu bar item (macOS): select an area of the screen and read its codes. Title case, as macOS menus write.
  ///
  /// In en, this message translates to:
  /// **'Scan Screen Area'**
  String get menuScanArea;

  /// Menu bar item: read the codes in the picture on the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Read Clipboard'**
  String get menuReadClipboard;

  /// Menu bar item: open the webcam page.
  ///
  /// In en, this message translates to:
  /// **'Webcam…'**
  String get menuWebcam;

  /// Menu bar item: bring the app's window to the front.
  ///
  /// In en, this message translates to:
  /// **'Open ZXScanner'**
  String get menuOpen;

  /// Menu bar item: quit the app.
  ///
  /// In en, this message translates to:
  /// **'Quit ZXScanner'**
  String get menuQuit;

  /// Title of the notification after a scan from the menu bar that found nothing.
  ///
  /// In en, this message translates to:
  /// **'No code found'**
  String get menuNothingFound;

  /// Text of the notification after a scan from the menu bar that found nothing.
  ///
  /// In en, this message translates to:
  /// **'Select the code with a little margin and try again.'**
  String get menuNothingFoundBody;

  /// Text of the notification when Read Clipboard finds no picture.
  ///
  /// In en, this message translates to:
  /// **'The clipboard has no picture.'**
  String get menuNoPicture;

  /// Text of the notification after a scan from the menu bar: how many codes went to History and whether the first one was copied.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Saved to History} other{{count} codes saved to History}}{copied, select, true{ · copied} other{}}'**
  String menuFound(int count, String copied);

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

  /// Copies a value of the result.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get resultCopy;

  /// Shares the result.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get resultShare;

  /// Shows the code large, to scan it from the screen.
  ///
  /// In en, this message translates to:
  /// **'Show as code'**
  String get resultShowAsCode;

  /// Searches the web for a text.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get resultSearch;

  /// Searches the web for a product number.
  ///
  /// In en, this message translates to:
  /// **'Search the web'**
  String get resultSearchWeb;

  /// Opens a link.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get resultOpen;

  /// Opens a link in the app of a known service.
  ///
  /// In en, this message translates to:
  /// **'Open in {service}'**
  String resultOpenIn(String service);

  /// Opens a link the check found deceptive.
  ///
  /// In en, this message translates to:
  /// **'Open anyway'**
  String get resultOpenAnyway;

  /// No app could open the link.
  ///
  /// In en, this message translates to:
  /// **'Nothing here can open this'**
  String get resultOpenFailed;

  /// Copies a link or a wallet address.
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get resultCopyAddress;

  /// Headline of the link check when nothing was found.
  ///
  /// In en, this message translates to:
  /// **'Looks safe to open'**
  String get resultLinkSafe;

  /// The link uses https.
  ///
  /// In en, this message translates to:
  /// **'Encrypted connection'**
  String get resultLinkEncrypted;

  /// Under resultLinkEncrypted.
  ///
  /// In en, this message translates to:
  /// **'The address starts with https'**
  String get resultLinkHttps;

  /// Under resultLinkEncrypted when the link deceives.
  ///
  /// In en, this message translates to:
  /// **'Encryption says nothing about who runs the site'**
  String get resultLinkEncryptedNotWho;

  /// The link uses http.
  ///
  /// In en, this message translates to:
  /// **'Opens without https'**
  String get resultLinkHttp;

  /// Under resultLinkHttp.
  ///
  /// In en, this message translates to:
  /// **'Others on the same network can see what you type'**
  String get resultLinkHttpDetail;

  /// Headline of the link check for an http link.
  ///
  /// In en, this message translates to:
  /// **'Not encrypted'**
  String get resultLinkNotEncrypted;

  /// The host has only ASCII letters.
  ///
  /// In en, this message translates to:
  /// **'Plain letters in the address'**
  String get resultLinkPlainLetters;

  /// Under resultLinkPlainLetters.
  ///
  /// In en, this message translates to:
  /// **'Nothing that only looks like another letter'**
  String get resultLinkPlainLettersDetail;

  /// The host has letters of one alphabet other than Latin, none of them pretending to be Latin.
  ///
  /// In en, this message translates to:
  /// **'No look-alike letters'**
  String get resultLinkOneAlphabet;

  /// Under resultLinkOneAlphabet: the Punycode form of the host.
  ///
  /// In en, this message translates to:
  /// **'The browser opens it as {address}'**
  String resultLinkOpensAs(String address);

  /// An online check of a short link, off by default.
  ///
  /// In en, this message translates to:
  /// **'Find out where it leads'**
  String get resultLinkUnshorten;

  /// Under resultLinkUnshorten.
  ///
  /// In en, this message translates to:
  /// **'Asks {host} without opening the page'**
  String resultLinkUnshortenDetail(String host);

  /// An online check of a link, off by default. A product name.
  ///
  /// In en, this message translates to:
  /// **'Google Safe Browsing'**
  String get resultLinkSafeBrowsing;

  /// Under resultLinkSafeBrowsing.
  ///
  /// In en, this message translates to:
  /// **'Not checked: it sends the address to Google'**
  String get resultLinkSafeBrowsingDetail;

  /// Headline of the link check for a link shortener.
  ///
  /// In en, this message translates to:
  /// **'A short link hides where it leads'**
  String get resultLinkShort;

  /// Headline of the link check when the address deceives.
  ///
  /// In en, this message translates to:
  /// **'Not the address it seems'**
  String get resultLinkDeceptive;

  /// An alphabet, as an adjective before "letter" in resultLinkLookalikeLetter.
  ///
  /// In en, this message translates to:
  /// **'Cyrillic'**
  String get resultScriptCyrillic;

  /// An alphabet, as resultScriptCyrillic.
  ///
  /// In en, this message translates to:
  /// **'Greek'**
  String get resultScriptGreek;

  /// An alphabet, as resultScriptCyrillic.
  ///
  /// In en, this message translates to:
  /// **'Armenian'**
  String get resultScriptArmenian;

  /// An alphabet not named, as resultScriptCyrillic.
  ///
  /// In en, this message translates to:
  /// **'foreign'**
  String get resultScriptOther;

  /// A letter of the host only looks Latin.
  ///
  /// In en, this message translates to:
  /// **'«{letter}» is a {script} letter, not Latin «{latin}»'**
  String resultLinkLookalikeLetter(String letter, String script, String latin);

  /// A letter of another alphabet among Latin letters.
  ///
  /// In en, this message translates to:
  /// **'«{letter}» is a {script} letter among Latin ones'**
  String resultLinkMixedLetter(String letter, String script);

  /// A part of the host is all in another alphabet whose letters look Latin.
  ///
  /// In en, this message translates to:
  /// **'Every letter of «{word}» is {script}, not Latin'**
  String resultLinkLookalikeWord(String word, String script);

  /// Under a look-alike letter: the Punycode host.
  ///
  /// In en, this message translates to:
  /// **'The real address is {address}'**
  String resultLinkRealAddress(String address);

  /// A name before @ in the link hides the real host.
  ///
  /// In en, this message translates to:
  /// **'Opens {host}, not {name}'**
  String resultLinkUserInfo(String host, String name);

  /// Under resultLinkUserInfo.
  ///
  /// In en, this message translates to:
  /// **'What stands before @ in an address is only a name'**
  String get resultLinkUserInfoDetail;

  /// Copies a Wi-Fi password.
  ///
  /// In en, this message translates to:
  /// **'Copy password'**
  String get resultCopyPassword;

  /// Copies the name of an open Wi-Fi network.
  ///
  /// In en, this message translates to:
  /// **'Copy network name'**
  String get resultCopyNetwork;

  /// Joins the Wi-Fi network.
  ///
  /// In en, this message translates to:
  /// **'Join network'**
  String get resultWifiJoin;

  /// The Wi-Fi network was joined.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get resultWifiConnected;

  /// The Wi-Fi network was joined.
  ///
  /// In en, this message translates to:
  /// **'Connected to {network}'**
  String resultWifiConnectedTo(String network);

  /// The text shared for a Wi-Fi network.
  ///
  /// In en, this message translates to:
  /// **'Wi‑Fi {network}, password {password}'**
  String resultWifiShareText(String network, String password);

  /// Joining the Wi-Fi network failed.
  ///
  /// In en, this message translates to:
  /// **'Could not join the network. Copy the password and join in the system\'s settings.'**
  String get resultWifiJoinFailed;

  /// In a browser, under a Wi-Fi network.
  ///
  /// In en, this message translates to:
  /// **'A browser cannot join a network. Copy the password, or scan the code with the phone app.'**
  String get resultWifiWeb;

  /// Where the app cannot join a Wi-Fi network itself.
  ///
  /// In en, this message translates to:
  /// **'Join it in the system\'s Wi‑Fi settings: copy the password first.'**
  String get resultWifiManual;

  /// Field: the name of a Wi-Fi network.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get resultNetwork;

  /// Field: a Wi-Fi password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get resultPassword;

  /// Field: how a Wi-Fi network is secured.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get resultSecurity;

  /// Field: whether a Wi-Fi network hides its name.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get resultHidden;

  /// A yes-or-no field.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get resultYes;

  /// A yes-or-no field.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get resultNo;

  /// Hands a contact to the system.
  ///
  /// In en, this message translates to:
  /// **'Add to contacts'**
  String get resultAddContact;

  /// Calls a phone number.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get resultCall;

  /// Writes a text message to a contact; a short button.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get resultMessage;

  /// Under a contact.
  ///
  /// In en, this message translates to:
  /// **'Nothing is added until you tap Add: the card opens in Contacts for a last look.'**
  String get resultContactNote;

  /// Hands an event to the system.
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get resultAddEvent;

  /// Opens the e-mail app.
  ///
  /// In en, this message translates to:
  /// **'Write email'**
  String get resultWriteEmail;

  /// Field: the recipient of an e-mail or a text message.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get resultTo;

  /// Field: the subject of an e-mail.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get resultSubject;

  /// Field: the text of a message or a payment.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get resultMessageText;

  /// Opens the messages app.
  ///
  /// In en, this message translates to:
  /// **'Write message'**
  String get resultWriteMessage;

  /// Opens a place in a map app.
  ///
  /// In en, this message translates to:
  /// **'Open in Maps'**
  String get resultOpenMaps;

  /// Field of a place.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get resultLatitude;

  /// Field of a place.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get resultLongitude;

  /// Field of a place.
  ///
  /// In en, this message translates to:
  /// **'Altitude'**
  String get resultAltitude;

  /// An altitude in metres.
  ///
  /// In en, this message translates to:
  /// **'{value} m'**
  String resultMetres(String value);

  /// Field: what a place link searches for.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get resultQuery;

  /// Under a place.
  ///
  /// In en, this message translates to:
  /// **'No map is loaded until you ask.'**
  String get resultGeoNote;

  /// Copies the amount of a payment.
  ///
  /// In en, this message translates to:
  /// **'Copy amount'**
  String get resultCopyAmount;

  /// Copies the reference of a Swiss QR-bill.
  ///
  /// In en, this message translates to:
  /// **'Copy reference'**
  String get resultCopyReference;

  /// Field of a Russian payment (ГОСТ).
  ///
  /// In en, this message translates to:
  /// **'Correspondent account'**
  String get resultCorrespondentAccount;

  /// Field: the amount of a payment.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get resultAmount;

  /// Field: the currency of a payment.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get resultCurrency;

  /// Copies all the details of a payment.
  ///
  /// In en, this message translates to:
  /// **'Copy details'**
  String get resultCopyDetails;

  /// Hands a UPI payment to a payment app.
  ///
  /// In en, this message translates to:
  /// **'Pay with UPI'**
  String get resultPayUpi;

  /// Copies a Pix copy-and-paste code.
  ///
  /// In en, this message translates to:
  /// **'Copy Pix code'**
  String get resultCopyPix;

  /// Field: when a payment is due.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get resultDue;

  /// Under a payment.
  ///
  /// In en, this message translates to:
  /// **'ZXScanner never pays. It reads the details and hands them to your bank’s app.'**
  String get resultPaymentNote;

  /// Headline of the payment check when it found problems.
  ///
  /// In en, this message translates to:
  /// **'Check the details before paying'**
  String get resultPaymentProblems;

  /// Headline of the payment check when nothing was found.
  ///
  /// In en, this message translates to:
  /// **'The details add up'**
  String get resultPaymentAddsUp;

  /// A finding of the payment check.
  ///
  /// In en, this message translates to:
  /// **'IBAN checksum is right'**
  String get resultIbanRight;

  /// A finding of the payment check.
  ///
  /// In en, this message translates to:
  /// **'UPI ID is well formed'**
  String get resultUpiRight;

  /// A finding of the payment check.
  ///
  /// In en, this message translates to:
  /// **'Amount and currency are read'**
  String get resultAmountRead;

  /// A problem of a payment: a field is missing.
  ///
  /// In en, this message translates to:
  /// **'{field} is missing'**
  String resultIssueEmpty(String field);

  /// A problem of a payment.
  ///
  /// In en, this message translates to:
  /// **'{field}: the check digits do not add up'**
  String resultIssueChecksum(String field);

  /// A problem of a payment.
  ///
  /// In en, this message translates to:
  /// **'{field} is too long'**
  String resultIssueTooLong(String field);

  /// A problem of a payment.
  ///
  /// In en, this message translates to:
  /// **'{field} is out of range'**
  String resultIssueRange(String field);

  /// A problem of a payment.
  ///
  /// In en, this message translates to:
  /// **'{field} does not fit the other details'**
  String resultIssueConflict(String field);

  /// A problem of a payment.
  ///
  /// In en, this message translates to:
  /// **'{field} is not valid'**
  String resultIssueInvalid(String field);

  /// Hands a one-time password to an authenticator app.
  ///
  /// In en, this message translates to:
  /// **'Add to authenticator'**
  String get resultAddAuthenticator;

  /// Field of a one-time password.
  ///
  /// In en, this message translates to:
  /// **'Algorithm'**
  String get resultAlgorithm;

  /// Under a one-time password just read.
  ///
  /// In en, this message translates to:
  /// **'A secret: History keeps only {who} and the account, never the secret itself.'**
  String resultOtpNote(String who);

  /// A one-time password opened from History.
  ///
  /// In en, this message translates to:
  /// **'History keeps only who this code is for, never its secret. Scan the code again to add it to an authenticator.'**
  String get resultOtpNotKept;

  /// Copies an activation or setup code.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get resultCopyCode;

  /// Field of an eSIM: the server that holds it.
  ///
  /// In en, this message translates to:
  /// **'SM-DP+ address'**
  String get resultSmdp;

  /// The label of an eSIM code as read.
  ///
  /// In en, this message translates to:
  /// **'Activation code'**
  String get resultActivationCode;

  /// Under an eSIM.
  ///
  /// In en, this message translates to:
  /// **'To add it, open the eSIM settings of the phone and paste or scan this code there.'**
  String get resultEsimNote;

  /// Hands a crypto payment to a wallet app.
  ///
  /// In en, this message translates to:
  /// **'Open wallet'**
  String get resultOpenWallet;

  /// Field of a crypto payment.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get resultLabel;

  /// Under a crypto payment.
  ///
  /// In en, this message translates to:
  /// **'Check the address again in the wallet: a payment cannot be undone.'**
  String get resultCryptoNote;

  /// Under a Wi-Fi Easy Connect device.
  ///
  /// In en, this message translates to:
  /// **'Add the device from the system\'s Wi‑Fi settings: they scan this code themselves.'**
  String get resultDppNote;

  /// Under a smart home device.
  ///
  /// In en, this message translates to:
  /// **'Add the device in your smart home app: it scans this code itself.'**
  String get resultSmartHomeNote;

  /// Copies the booking reference of a boarding pass.
  ///
  /// In en, this message translates to:
  /// **'Copy booking'**
  String get resultCopyBooking;

  /// Searches the web for a flight.
  ///
  /// In en, this message translates to:
  /// **'Flight status'**
  String get resultFlightStatus;

  /// Field of a boarding pass.
  ///
  /// In en, this message translates to:
  /// **'Flight'**
  String get resultFlight;

  /// Under a driver's license before Show all.
  ///
  /// In en, this message translates to:
  /// **'Name and birth date stay hidden until you ask; never kept in History'**
  String get resultLicenseHidden;

  /// Shows the hidden fields of a driver's license.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get resultShowAll;

  /// Field: a person's name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get resultName;

  /// Field: when a document was issued.
  ///
  /// In en, this message translates to:
  /// **'Issued'**
  String get resultIssued;

  /// Under a driver's license.
  ///
  /// In en, this message translates to:
  /// **'A driver’s license is never kept in History.'**
  String get resultLicenseNotKept;

  /// Field of a vehicle: where it was made.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get resultRegion;

  /// The check digit of a VIN.
  ///
  /// In en, this message translates to:
  /// **'Does not add up: often unused outside North America'**
  String get resultCheckDigitUnused;

  /// The check digit of a product number.
  ///
  /// In en, this message translates to:
  /// **'Wrong'**
  String get resultCheckDigitWrong;

  /// A product, book or vehicle: details from the internet are not looked up.
  ///
  /// In en, this message translates to:
  /// **'Online details are off'**
  String get resultOnlineOff;

  /// Under resultOnlineOff.
  ///
  /// In en, this message translates to:
  /// **'When they are on, only the number is sent, to {service}.'**
  String resultOnlineSends(String service);

  /// Field of a product number: the country of its GS1 office.
  ///
  /// In en, this message translates to:
  /// **'Prefix'**
  String get resultPrefix;

  /// Under resultPrefix.
  ///
  /// In en, this message translates to:
  /// **'Where the number was issued, not where it was made'**
  String get resultPrefixDetail;

  /// GS1: the expiry date has passed.
  ///
  /// In en, this message translates to:
  /// **'Expired on {date}'**
  String resultExpiredOn(String date);

  /// Under resultExpiredOn.
  ///
  /// In en, this message translates to:
  /// **'The use-by date has passed: check before you use it.'**
  String get resultExpiredDetail;

  /// Copies the fields of GS1 data.
  ///
  /// In en, this message translates to:
  /// **'Copy fields'**
  String get resultCopyFields;

  /// Copies bytes as hex.
  ///
  /// In en, this message translates to:
  /// **'Copy bytes'**
  String get resultCopyBytes;

  /// Saves binary data as a file.
  ///
  /// In en, this message translates to:
  /// **'Save file'**
  String get resultSaveFile;

  /// Label of the text as the code holds it.
  ///
  /// In en, this message translates to:
  /// **'As read'**
  String get resultAsRead;

  /// Marks the code a favourite.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get resultFavouriteAdd;

  /// Unmarks a favourite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get resultFavouriteRemove;

  /// Tag of a code that was read, not made.
  ///
  /// In en, this message translates to:
  /// **'Scanned'**
  String get resultScanned;

  /// Tag of a code made in Create.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get resultCreated;

  /// Mark of something that sends data to the internet.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get resultOnline;

  /// How a code was read.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get resultFromCamera;

  /// How a code was read: from a photo or file.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get resultFromImage;

  /// How a code was read.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get resultFromPdf;

  /// How a code was read.
  ///
  /// In en, this message translates to:
  /// **'Screen area'**
  String get resultFromScreen;

  /// How a code came.
  ///
  /// In en, this message translates to:
  /// **'Shared to the app'**
  String get resultFromShared;

  /// How a code came.
  ///
  /// In en, this message translates to:
  /// **'Made in Create'**
  String get resultFromCreated;

  /// How a code came.
  ///
  /// In en, this message translates to:
  /// **'From an export file'**
  String get resultFromImported;

  /// The folder of a code in History.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get resultFolder;

  /// The tags of a code in History.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get resultTags;

  /// Opens the technical details of a code.
  ///
  /// In en, this message translates to:
  /// **'Technical details'**
  String get resultDetails;

  /// Under resultDetails.
  ///
  /// In en, this message translates to:
  /// **'Format, error correction, bytes'**
  String get resultDetailsHint;

  /// The result page of a deleted code.
  ///
  /// In en, this message translates to:
  /// **'This code is no longer in History.'**
  String get resultMissing;

  /// Technical details: the kind of content.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get resultContent;

  /// Technical details: the symbol version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get resultVersion;

  /// Technical details: the error correction level.
  ///
  /// In en, this message translates to:
  /// **'Error correction'**
  String get resultEcLevel;

  /// Technical details: how far the code was rotated.
  ///
  /// In en, this message translates to:
  /// **'Turned'**
  String get resultTurned;

  /// Technical details: whether the code was mirrored.
  ///
  /// In en, this message translates to:
  /// **'Mirrored'**
  String get resultMirrored;

  /// Technical details: light on dark.
  ///
  /// In en, this message translates to:
  /// **'Inverted colours'**
  String get resultInverted;

  /// Technical details: a part of a message in several codes.
  ///
  /// In en, this message translates to:
  /// **'Structured append'**
  String get resultSequence;

  /// Technical details: which part.
  ///
  /// In en, this message translates to:
  /// **'Part {index} of {count}'**
  String resultSequencePart(int index, int count);

  /// Technical details: the symbology identifier.
  ///
  /// In en, this message translates to:
  /// **'AIM ID'**
  String get resultAimId;

  /// Under resultAimId.
  ///
  /// In en, this message translates to:
  /// **'Read by scanners and PLCs to tell formats apart'**
  String get resultAimDetail;

  /// Technical details: how and when the code was read.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get resultRead;

  /// Technical details of a code from History.
  ///
  /// In en, this message translates to:
  /// **'History keeps the format and the text: the version and error correction are known only right after a scan.'**
  String get resultDetailsNotKept;

  /// Copies the text of a code.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get resultCopyText;

  /// A batch without codes.
  ///
  /// In en, this message translates to:
  /// **'No codes in this folder.'**
  String get resultBatchEmpty;

  /// Under the codes of a batch.
  ///
  /// In en, this message translates to:
  /// **'Tap a code to open its page'**
  String get resultBatchFoot;

  /// Closes the code shown large.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get resultClose;

  /// When a code was read.
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String resultToday(String time);

  /// When a code was read.
  ///
  /// In en, this message translates to:
  /// **'Yesterday, {time}'**
  String resultYesterday(String time);

  /// Label of the bytes of a code.
  ///
  /// In en, this message translates to:
  /// **'Bytes · {count}'**
  String resultBytes(int count);

  /// GS1: the expiry date is close.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Expires today} =1{Expires tomorrow} other{Expires in {count} days}}'**
  String resultExpiresIn(int count);

  /// How many different codes a batch has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} code} other{{count} codes}}'**
  String resultCodes(int count);

  /// How many scans a batch has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} scan} other{{count} scans}}'**
  String resultScans(int count);

  /// Hint in the search field of History.
  ///
  /// In en, this message translates to:
  /// **'Search codes, notes and tags'**
  String get historySearchHint;

  /// Button that empties the search field.
  ///
  /// In en, this message translates to:
  /// **'Clear the search'**
  String get historyClearSearch;

  /// Leaves the search of History.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get historyCancel;

  /// Starts selecting several codes.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get historySelect;

  /// Selects every code shown.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get historySelectAll;

  /// Ends selecting, or closes a sheet.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get historyDone;

  /// Title while selecting codes.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String historySelected(int count);

  /// Button that unselects every code.
  ///
  /// In en, this message translates to:
  /// **'Clear the selection'**
  String get historyClearSelection;

  /// Section of the codes added today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get historyToday;

  /// Section of the codes added yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get historyYesterday;

  /// Chip that opens the folders, and their heading.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get historyFolders;

  /// Chip that shows the favourites only.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get historyFavourites;

  /// Chip that shows links only.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get historyLinks;

  /// Chip that shows Wi‑Fi networks only.
  ///
  /// In en, this message translates to:
  /// **'Wi‑Fi'**
  String get historyWifi;

  /// Chip that shows products only.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get historyProducts;

  /// Chip that shows the codes made in Create, and their mark in the list.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get historyCreated;

  /// Chip that shows every kind.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get historyAll;

  /// Button that opens the filters, and their heading.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get historyFilters;

  /// After historyFilters, what a screen reader says for the filters button: “Filters, 2 on”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{none on} one{1 on} other{{count} on}}'**
  String historyFiltersOn(int count);

  /// What a screen reader says for ×3 next to a code scanned several times.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Scanned once} other{Scanned {count} times}}'**
  String historyRepeats(int count);

  /// What a screen reader says for the star of a favourite.
  ///
  /// In en, this message translates to:
  /// **'Favourite'**
  String get historyFavourite;

  /// Heading of the kinds in the filters, and a column.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get historyKind;

  /// Chip that shows every other kind in the filters.
  ///
  /// In en, this message translates to:
  /// **'More kinds'**
  String get historyMoreKinds;

  /// Heading of where codes came from, in the filters.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get historySource;

  /// Any source.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get historySourceAny;

  /// Codes from the camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get historySourceCamera;

  /// Codes from photos, files, PDFs and the clipboard.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get historySourceFile;

  /// Heading of the time filter, and a column.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get historyWhen;

  /// No time filter.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get historyAnyTime;

  /// Time filter.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get historyLast7Days;

  /// Time filter.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get historyLast30Days;

  /// Heading of the folder filter and field, and a column.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get historyFolder;

  /// No folder filter.
  ///
  /// In en, this message translates to:
  /// **'Any folder'**
  String get historyAnyFolder;

  /// A code out of any folder.
  ///
  /// In en, this message translates to:
  /// **'No folder'**
  String get historyNoFolder;

  /// Switch in the filters.
  ///
  /// In en, this message translates to:
  /// **'Favourites only'**
  String get historyFavouritesOnly;

  /// Switch in the filters.
  ///
  /// In en, this message translates to:
  /// **'With a note'**
  String get historyWithNote;

  /// Turns every filter off.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get historyReset;

  /// Button that applies the filters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No codes} one{Show 1 code} other{Show {count} codes}}'**
  String historyShowCodes(int count);

  /// Exports the selected codes.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get historyExport;

  /// Shown for Export until it is built.
  ///
  /// In en, this message translates to:
  /// **'Export comes in a later version.'**
  String get historyExportSoon;

  /// Moves the selected codes to a folder.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get historyMove;

  /// Puts a tag on the selected codes.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get historyTag;

  /// Deletes codes.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get historyDelete;

  /// Snack bar after a code was deleted.
  ///
  /// In en, this message translates to:
  /// **'{title} deleted'**
  String historyDeleted(String title);

  /// Snack bar after codes were deleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 code deleted} other{{count} codes deleted}}'**
  String historyDeletedCount(int count);

  /// Brings deleted codes back.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get historyUndo;

  /// Action on a code.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get historyAddFavourite;

  /// Action on a code.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get historyRemoveFavourite;

  /// Snack bar after codes were moved.
  ///
  /// In en, this message translates to:
  /// **'Moved to “{folder}”'**
  String historyMovedTo(String folder);

  /// Snack bar after codes were taken out of their folder.
  ///
  /// In en, this message translates to:
  /// **'Taken out of the folder'**
  String get historyMovedOut;

  /// Snack bar after a tag was put on codes.
  ///
  /// In en, this message translates to:
  /// **'Tagged #{tag}'**
  String historyTagged(String tag);

  /// Title of an empty History.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get historyEmptyTitle;

  /// Under historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Codes you scan or create show up here, newest first. They stay on this device.'**
  String get historyEmptyBody;

  /// Opens the scanner from an empty History.
  ///
  /// In en, this message translates to:
  /// **'Scan a code'**
  String get historyScanCode;

  /// Opens Create from an empty History.
  ///
  /// In en, this message translates to:
  /// **'Create one'**
  String get historyCreateOne;

  /// Title when a search finds nothing.
  ///
  /// In en, this message translates to:
  /// **'No codes match “{query}”'**
  String historyNoMatch(String query);

  /// Title when the filters let nothing through.
  ///
  /// In en, this message translates to:
  /// **'No codes match the filters'**
  String get historyNoMatchFilters;

  /// Under historyNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Search looks in codes, notes and tags.'**
  String get historyNoMatchBody;

  /// Under historyNoMatch: which filters hide codes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{One filter is on: {filters}.} other{{count} filters are on: {filters}.}}'**
  String historyFiltersAreOn(int count, String filters);

  /// Turns the filters and the search off.
  ///
  /// In en, this message translates to:
  /// **'Clear the filters'**
  String get historyClearFilters;

  /// Title of the page of folders and tags.
  ///
  /// In en, this message translates to:
  /// **'Folders and tags'**
  String get historyFoldersAndTags;

  /// Heading of the tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get historyTags;

  /// Makes a folder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get historyNewFolder;

  /// Makes a tag.
  ///
  /// In en, this message translates to:
  /// **'New tag'**
  String get historyNewTag;

  /// Label of the name field of a folder or a tag.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get historyName;

  /// Makes the folder or the tag named.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get historyCreate;

  /// Keeps a new name.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get historySave;

  /// Renames a folder or a tag.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get historyRename;

  /// Under Delete for a folder.
  ///
  /// In en, this message translates to:
  /// **'Its codes stay in History, out of any folder.'**
  String get historyDeleteFolderDetail;

  /// Under Delete for a tag.
  ///
  /// In en, this message translates to:
  /// **'The codes stay; only the tag goes.'**
  String get historyDeleteTagDetail;

  /// Note under the folders and tags.
  ///
  /// In en, this message translates to:
  /// **'A code sits in one folder and can carry any number of tags. A check-in list is a folder whose codes are the tickets.'**
  String get historyFoldersNote;

  /// Shown when there are no tags.
  ///
  /// In en, this message translates to:
  /// **'No tags yet: add them to a code in its note.'**
  String get historyNoTags;

  /// How many codes a folder or a tag has, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 code} other{{count} codes}}'**
  String historyCodeCount(int count);

  /// Title of the sheet of one code’s note, folder and tags.
  ///
  /// In en, this message translates to:
  /// **'Note, folder and tags'**
  String get historyNoteTitle;

  /// Label of the note field.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get historyNote;

  /// Hint in the empty note field.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get historyNoteHint;

  /// Adds a tag to a code.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get historyAddTag;

  /// Takes a tag off a code.
  ///
  /// In en, this message translates to:
  /// **'Remove {tag}'**
  String historyRemoveTag(String tag);

  /// Switch that keeps where a code was scanned.
  ///
  /// In en, this message translates to:
  /// **'Keep the place'**
  String get historyKeepPlace;

  /// Under the place of a code.
  ///
  /// In en, this message translates to:
  /// **'Saved because Place is on in Settings'**
  String get historyPlaceSaved;

  /// Where a code came from.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get historyOriginCamera;

  /// Where a code came from: a photo, a file or the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get historyOriginImage;

  /// Where a code came from.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get historyOriginPdf;

  /// Where a code came from.
  ///
  /// In en, this message translates to:
  /// **'Screen area'**
  String get historyOriginScreen;

  /// Where a code came from.
  ///
  /// In en, this message translates to:
  /// **'Shared to the app'**
  String get historyOriginShared;

  /// Where a code came from: made in Create.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get historyOriginCreated;

  /// Where a code came from: an export file.
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get historyOriginImported;

  /// When a code was added: “Today, 14:22”.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String historyDayTime(String day, String time);

  /// Column of the code.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get historyCode;

  /// Column of the format.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get historyFormat;

  /// Title of the menu of one code.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get historyActions;

  /// Title of the sheet that moves codes to a folder.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get historyMoveTo;

  /// Title of the sheet that puts a tag on codes.
  ///
  /// In en, this message translates to:
  /// **'Put a tag'**
  String get historyTagWith;

  /// Hint for screen readers on a row of History.
  ///
  /// In en, this message translates to:
  /// **'Swipe left to delete, right to add to favourites'**
  String get historySwipeHint;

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
