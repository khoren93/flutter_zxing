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

  /// Settings dropdown under Sound: which sound plays when a code is read.
  ///
  /// In en, this message translates to:
  /// **'Beep'**
  String get settingsTone;

  /// Scan sound: a shop scanner's high beep.
  ///
  /// In en, this message translates to:
  /// **'Classic scanner'**
  String get toneClassic;

  /// Scan sound: a lower, round beep.
  ///
  /// In en, this message translates to:
  /// **'Soft'**
  String get toneSoft;

  /// Scan sound: a tone gliding up.
  ///
  /// In en, this message translates to:
  /// **'Rising chirp'**
  String get toneChirp;

  /// Scan sound: two short beeps.
  ///
  /// In en, this message translates to:
  /// **'Double beep'**
  String get toneTwice;

  /// Scan sound: a very short beep.
  ///
  /// In en, this message translates to:
  /// **'Short blip'**
  String get toneBlip;

  /// Scan sound: the low buzz of a refused code.
  ///
  /// In en, this message translates to:
  /// **'Error buzz'**
  String get toneBuzz;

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

  /// After a scan: a card with the code shows over the camera.
  ///
  /// In en, this message translates to:
  /// **'Show a card'**
  String get afterScanResult;

  /// After a scan: the code's full page opens at once, as from History, instead of the card.
  ///
  /// In en, this message translates to:
  /// **'Open the code\'s page'**
  String get afterScanOpenPage;

  /// After a scan: a web link opens in the browser at once.
  ///
  /// In en, this message translates to:
  /// **'Open web links at once'**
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

  /// Read by screen readers for a value that is hidden, such as a Wi-Fi password before Show.
  ///
  /// In en, this message translates to:
  /// **'hidden'**
  String get resultValueHidden;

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

  /// Opens Create with the kind and content of this code filled in, to make a new code from it; the code itself stays as it is.
  ///
  /// In en, this message translates to:
  /// **'Edit a copy'**
  String get resultEditCopy;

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

  /// Under the place of a code on its result page; a tap opens it in a map.
  ///
  /// In en, this message translates to:
  /// **'Where it was scanned'**
  String get resultPlace;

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

  /// Technical details: the mask of a QR code, a number 0 to 7.
  ///
  /// In en, this message translates to:
  /// **'Mask'**
  String get resultMask;

  /// Technical details: under the mask number, what the mask is.
  ///
  /// In en, this message translates to:
  /// **'The pattern over the modules, 0–7: each maker picks its own, so one text can look different'**
  String get resultMaskDetail;

  /// Create, the QR mask picker.
  ///
  /// In en, this message translates to:
  /// **'Mask'**
  String get createMask;

  /// Create, the QR mask picker.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get createMaskAuto;

  /// Create, the QR mask picker.
  ///
  /// In en, this message translates to:
  /// **'Mask {number}'**
  String createMaskNumber(int number);

  /// Create, the QR mask picker.
  ///
  /// In en, this message translates to:
  /// **'The pattern laid over the modules. The code reads the same with any of them'**
  String get createMaskDetail;

  /// Create, the QR mask picker.
  ///
  /// In en, this message translates to:
  /// **'Auto picked mask {number}, the one with the most even modules'**
  String createMaskAutoChose(int number);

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

  /// Technical details of a code from History saved without the engine's details: made in Create, imported from a table, or saved by an older version.
  ///
  /// In en, this message translates to:
  /// **'History has only the format and the text of this code: its version and error correction were not kept.'**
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

  /// Folder menu: show the folder's codes as one batch, with export and check-in
  ///
  /// In en, this message translates to:
  /// **'Open as a batch'**
  String get historyOpenBatch;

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

  /// Time filter: opens a calendar to pick the first and the last day.
  ///
  /// In en, this message translates to:
  /// **'Pick dates…'**
  String get historyPickDates;

  /// Button under the time filter: picks other days.
  ///
  /// In en, this message translates to:
  /// **'Change dates'**
  String get historyChangeDates;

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
  /// **'Saved while Save the place was on in Settings'**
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

  /// The page and row of what History keeps and the History lock.
  ///
  /// In en, this message translates to:
  /// **'Privacy and lock'**
  String get settingsPrivacy;

  /// Section label and the title of the About page.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAboutApp;

  /// Under the app's name in Settings.
  ///
  /// In en, this message translates to:
  /// **'{version} · free and open source'**
  String settingsAboutVersionLine(String version);

  /// Opens flutter_zxing on pub.dev.
  ///
  /// In en, this message translates to:
  /// **'Made with flutter_zxing'**
  String get settingsMadeWith;

  /// Under settingsMadeWith in Settings.
  ///
  /// In en, this message translates to:
  /// **'Reads and makes the codes, on the zxing-cpp engine'**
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

  /// Under the All / Only these switch of Codes to read: how many kinds of code are read, and how many formats they include (a kind like EAN / UPC includes EAN-13, EAN-8, UPC-A, UPC-E and ISBN).
  ///
  /// In en, this message translates to:
  /// **'Reads {kinds, plural, =1{1 kind} other{{kinds} kinds}}, {formats, plural, =1{1 format} other{{formats} formats}}'**
  String settingsFormatsTotal(int kinds, int formats);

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
  /// **'Open Food Facts and Open Beauty Facts, by barcode'**
  String get settingsOnlineProductsDetail;

  /// Book facts by ISBN.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get settingsOnlineBooks;

  /// Under settingsOnlineBooks: the service.
  ///
  /// In en, this message translates to:
  /// **'Open Library, then Google Books, by ISBN'**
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

  /// Label of the online download of the PDF font.
  ///
  /// In en, this message translates to:
  /// **'PDFs'**
  String get settingsOnlinePdf;

  /// A font downloaded for the Cyrillic and Armenian letters of PDFs.
  ///
  /// In en, this message translates to:
  /// **'Font for PDFs'**
  String get pdfFontTitle;

  /// Under pdfFontTitle before the download: what it is for, its size in kilobytes and where it comes from.
  ///
  /// In en, this message translates to:
  /// **'Cyrillic and Armenian letters in PDFs. About {kb} KB from khoren.dev'**
  String pdfFontMissing(int kb);

  /// Under pdfFontTitle once the font is on the device; kb is its size in kilobytes.
  ///
  /// In en, this message translates to:
  /// **'Downloaded, {kb} KB: PDFs show Cyrillic and Armenian letters'**
  String pdfFontSaved(int kb);

  /// Under pdfFontTitle while the font downloads.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get pdfFontDownloading;

  /// Downloads the PDF font.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get pdfFontDownload;

  /// Deletes the downloaded PDF font.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get pdfFontDelete;

  /// Asks before the PDF font is downloaded.
  ///
  /// In en, this message translates to:
  /// **'Download a font for PDFs?'**
  String get pdfFontAskTitle;

  /// Explains what the PDF font download asks for; kb is its size in kilobytes.
  ///
  /// In en, this message translates to:
  /// **'The fonts built into PDFs have no Cyrillic or Armenian letters, so they print as ?. ZXScanner can download a font for them ({kb} KB) from khoren.dev, the site of its library, and keep it on this device. Only the font is requested: nothing about you or your codes is sent.'**
  String pdfFontAskBody(int kb);

  /// The PDF font download failed; a PDF is made without it.
  ///
  /// In en, this message translates to:
  /// **'The font could not be downloaded'**
  String get pdfFontFailed;

  /// Label of what History keeps.
  ///
  /// In en, this message translates to:
  /// **'What History keeps'**
  String get settingsPrivacyKeeps;

  /// Label of the app's system permissions in Privacy and lock.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get accessSection;

  /// The camera permission row.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get accessCamera;

  /// The photo library permission row.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get accessPhotos;

  /// The location permission row.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get accessLocation;

  /// Under the location permission: when the system asks for it.
  ///
  /// In en, this message translates to:
  /// **'Asked only when Save the place is on'**
  String get accessLocationDetail;

  /// Under the photo permission on iOS: it is for adding codes only.
  ///
  /// In en, this message translates to:
  /// **'Only to save codes to Photos; picking photos needs no access'**
  String get accessPhotosSave;

  /// Under the photo permission where the system picker needs none.
  ///
  /// In en, this message translates to:
  /// **'The app sees only the photos you pick'**
  String get accessPhotosPicker;

  /// Under a permission in the browser, which keeps it.
  ///
  /// In en, this message translates to:
  /// **'Set in the browser\'s site settings'**
  String get accessInBrowser;

  /// A permission the app has.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get accessAllowed;

  /// A permission the system has not asked about yet.
  ///
  /// In en, this message translates to:
  /// **'Not asked'**
  String get accessNotAsked;

  /// A permission refused to the app.
  ///
  /// In en, this message translates to:
  /// **'Not allowed'**
  String get accessNotAllowed;

  /// Location services are off on the whole device.
  ///
  /// In en, this message translates to:
  /// **'Off on this device'**
  String get accessServiceOff;

  /// No permission is needed: the system picker gives only what is picked.
  ///
  /// In en, this message translates to:
  /// **'Not needed'**
  String get accessNotNeeded;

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

  /// Under settingsKeep while sync is on: the period is not used.
  ///
  /// In en, this message translates to:
  /// **'Sync is on: codes stay until you delete them'**
  String get settingsKeepSynced;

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

  /// Under settingsImages: the picture is the code alone, never the surroundings; turning the switch off deletes the pictures kept.
  ///
  /// In en, this message translates to:
  /// **'Only the code, as scanned; off deletes them'**
  String get settingsImagesDetail;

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

  /// Title: the user refused location access while turning on Save the place.
  ///
  /// In en, this message translates to:
  /// **'Location is not allowed'**
  String get placeDeniedTitle;

  /// Under placeDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'ZXScanner may not use your location, so Save the place stays off. You can allow it in Settings, only while the app is in use.'**
  String get placeDeniedBody;

  /// Title: location is off on the whole device.
  ///
  /// In en, this message translates to:
  /// **'Location services are off'**
  String get placeServiceOffTitle;

  /// Under placeServiceOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on location services in Settings to save the place of each scan.'**
  String get placeServiceOffBody;

  /// Notice: there is no location service on this device.
  ///
  /// In en, this message translates to:
  /// **'This device cannot tell where it is'**
  String get placeUnavailable;

  /// Notice after a scan: location access was withdrawn in the system settings.
  ///
  /// In en, this message translates to:
  /// **'Save the place is off: ZXScanner may no longer use your location'**
  String get placeTurnedOff;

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

  /// Under the app's name on the About page.
  ///
  /// In en, this message translates to:
  /// **'A free barcode and QR code scanner and generator. No ads, no account, no tracking.'**
  String get settingsAboutDescription;

  /// Under settingsMadeWith on the About page.
  ///
  /// In en, this message translates to:
  /// **'The open-source Flutter package that reads and makes every code here, built on the zxing-cpp engine'**
  String get settingsMadeWithAbout;

  /// Opens the app's source code.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get settingsSourceCode;

  /// Under settingsSourceCode: where the code is.
  ///
  /// In en, this message translates to:
  /// **'Open source on GitHub, MIT License'**
  String get settingsSourceCodeDetail;

  /// Opens the privacy policy on the About page.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settingsPrivacyPolicy;

  /// Under settingsPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'What stays on your device and what leaves it'**
  String get settingsPrivacyPolicyDetail;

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

  /// Title of the first first-run page.
  ///
  /// In en, this message translates to:
  /// **'Scan and make any code'**
  String get settingsOnboardingWelcome;

  /// Under settingsOnboardingWelcome.
  ///
  /// In en, this message translates to:
  /// **'QR, barcodes, tickets, payments and Wi‑Fi. Free, without ads or an account.'**
  String get settingsOnboardingWelcomeBody;

  /// Title of the second first-run page.
  ///
  /// In en, this message translates to:
  /// **'Your codes are yours'**
  String get settingsOnboardingPrivate;

  /// Under settingsOnboardingPrivate.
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

  /// Under settingsOnboardingCamera.
  ///
  /// In en, this message translates to:
  /// **'Only to read codes. The camera picture is not recorded, kept or sent.'**
  String get settingsOnboardingCameraBody;

  /// Ends the first-run pages without the camera and offers photos and files.
  ///
  /// In en, this message translates to:
  /// **'Not now: use photos and files'**
  String get settingsOnboardingNotNow;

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

  /// Tile of Create: a link to an app or service, such as Telegram.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get createKindApp;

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

  /// Last item of the format menu of a code: opens Any format with the same text.
  ///
  /// In en, this message translates to:
  /// **'More formats…'**
  String get createMoreFormats;

  /// Section at the bottom of the Create tab: a tile for every format the app makes.
  ///
  /// In en, this message translates to:
  /// **'By format'**
  String get createByFormat;

  /// Second line of the qrCode tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'Any text · links, Wi-Fi, payments'**
  String get createFormatHintQrCode;

  /// Second line of the microQrCode tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'Up to 35 digits · tiny parts'**
  String get createFormatHintMicroQrCode;

  /// Second line of the rmqrCode tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'Short text · narrow labels'**
  String get createFormatHintRmqrCode;

  /// Second line of the dataMatrix tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'Any text · parts, medicine'**
  String get createFormatHintDataMatrix;

  /// Second line of the aztec tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'Any text · tickets, boarding passes'**
  String get createFormatHintAztec;

  /// Second line of the aztecRune tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'A number 0–255 · sorting marks'**
  String get createFormatHintAztecRune;

  /// Second line of the pdf417 tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'Any text · IDs, shipping'**
  String get createFormatHintPdf417;

  /// Second line of the compactPdf417 tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'Any text · narrow labels'**
  String get createFormatHintCompactPdf417;

  /// Second line of the microPdf417 tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'Short text · small labels'**
  String get createFormatHintMicroPdf417;

  /// Second line of the code128 tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'Text · shipping, warehouses'**
  String get createFormatHintCode128;

  /// Second line of the code39 tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'Capitals, digits · industry, IDs'**
  String get createFormatHintCode39;

  /// Second line of the code39Extended tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'English text · industry'**
  String get createFormatHintCode39Extended;

  /// Second line of the code93 tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'English text · post, logistics'**
  String get createFormatHintCode93;

  /// Second line of the codabar tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'Digits between A–D · libraries, blood banks'**
  String get createFormatHintCodabar;

  /// Second line of the itf tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'Digits · cartons'**
  String get createFormatHintItf;

  /// Second line of the ean13 tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'12–13 digits · shop products'**
  String get createFormatHintEan13;

  /// Second line of the ean8 tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'7–8 digits · small products'**
  String get createFormatHintEan8;

  /// Second line of the upcA tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'11–12 digits · products in North America'**
  String get createFormatHintUpcA;

  /// Second line of the upcE tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'6–8 digits · small products in North America'**
  String get createFormatHintUpcE;

  /// Second line of the isbn tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'ISBN · books'**
  String get createFormatHintIsbn;

  /// Second line of the dataBarOmni tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'GTIN · fresh food'**
  String get createFormatHintDataBarOmni;

  /// Second line of the dataBarStacked tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'GTIN · small packs'**
  String get createFormatHintDataBarStacked;

  /// Second line of the dataBarStackedOmni tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'GTIN · fruit and vegetables'**
  String get createFormatHintDataBarStackedOmni;

  /// Second line of the dataBarLimited tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'GTIN · small items'**
  String get createFormatHintDataBarLimited;

  /// Second line of the dataBarExpanded tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'GS1 data · weighed food, coupons'**
  String get createFormatHintDataBarExpanded;

  /// Second line of the dataBarExpandedStacked tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'GS1 data · coupons'**
  String get createFormatHintDataBarExpandedStacked;

  /// Second line of the code32 tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'8 digits · medicine in Italy'**
  String get createFormatHintCode32;

  /// Second line of the pzn tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'7 digits · medicine in Germany'**
  String get createFormatHintPzn;

  /// Second line of the telepen tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'English text · libraries'**
  String get createFormatHintTelepen;

  /// Second line of the dxFilmEdge tile in By format of the Create tab: what goes in the code · where it is used. Short.
  ///
  /// In en, this message translates to:
  /// **'DX number · photo film'**
  String get createFormatHintDxFilmEdge;

  /// Next to a greyed-out format in the format menu: the text is too long for it.
  ///
  /// In en, this message translates to:
  /// **'Too long'**
  String get createFitTooLong;

  /// Next to a greyed-out format in the format menu: it holds digits only.
  ///
  /// In en, this message translates to:
  /// **'Digits only'**
  String get createFitDigits;

  /// Next to a greyed-out Code 39 in the format menu: the characters it holds.
  ///
  /// In en, this message translates to:
  /// **'Capitals, digits and - . \$ / + % only'**
  String get createFitCode39;

  /// Next to a greyed-out format in the format menu: it holds ASCII only (no accents, no other alphabets).
  ///
  /// In en, this message translates to:
  /// **'English letters, digits and signs only'**
  String get createFitAscii;

  /// Next to a greyed-out Code 128 in the format menu: it holds Latin-1 only (accented Latin letters too).
  ///
  /// In en, this message translates to:
  /// **'Latin letters, digits and signs only'**
  String get createFitLatin1;

  /// Next to a greyed-out Codabar in the format menu: what it holds.
  ///
  /// In en, this message translates to:
  /// **'A–D at both ends, digits and - \$ : / . + between'**
  String get createFitCodabar;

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

  /// Name of the country picker before a phone number, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Country code'**
  String get createPhoneCountry;

  /// Choice of the country picker of a phone number: the number is typed whole, with its + code.
  ///
  /// In en, this message translates to:
  /// **'No country'**
  String get createPhoneNoCountry;

  /// Detail of the No country choice.
  ///
  /// In en, this message translates to:
  /// **'Type the + code'**
  String get createPhoneNoCountryDetail;

  /// Search field at the top of the country list of a phone number.
  ///
  /// In en, this message translates to:
  /// **'Search countries'**
  String get createPhoneSearch;

  /// Shown in the country list when the search matches none.
  ///
  /// In en, this message translates to:
  /// **'No country found'**
  String get createPhoneNoMatches;

  /// Warning under a phone number that is not valid for the chosen country; the code is still made.
  ///
  /// In en, this message translates to:
  /// **'This doesn\'t look like a number of this country'**
  String get createPhoneCheck;

  /// Warning under a phone number typed without a country and without its + code.
  ///
  /// In en, this message translates to:
  /// **'Pick a country or type the number with its + code'**
  String get createPhoneCheckWhole;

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

  /// Margin around the code, in modules.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No margin} =1{1 module} other{{count} modules}}'**
  String createQuietZoneModules(int count);

  /// The quiet zone slider's value when it is the format's standard one.
  ///
  /// In en, this message translates to:
  /// **'{value}, standard'**
  String createQuietZoneStandard(String value);

  /// Label of the colour of a built-in logo.
  ///
  /// In en, this message translates to:
  /// **'Logo colour'**
  String get createLogoColour;

  /// Logo colour choice: follows the code's colour.
  ///
  /// In en, this message translates to:
  /// **'Same as the code'**
  String get createSameAsCode;

  /// The first colour of a gradient.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get createGradientStart;

  /// The second colour of a gradient.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get createGradientEnd;

  /// Built-in logo: a website.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get createLogoWeb;

  /// Built-in logo: a message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get createLogoMessage;

  /// Swatch that opens the colour picker.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get colourCustom;

  /// Title of the colour picker.
  ///
  /// In en, this message translates to:
  /// **'Custom colour'**
  String get colourTitle;

  /// Colour picker slider.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get colourHue;

  /// Colour picker slider.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get colourSaturation;

  /// Colour picker slider.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get colourBrightness;

  /// Label of the field of hex digits of a colour.
  ///
  /// In en, this message translates to:
  /// **'Hex code'**
  String get colourHex;

  /// Under a hex colour field that is not a colour.
  ///
  /// In en, this message translates to:
  /// **'Six hex digits, like 1F3A5F'**
  String get colourHexProblem;

  /// Label of the colours picked lately.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get colourRecent;

  /// Screen reader: the colour before.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get colourBefore;

  /// Screen reader: the colour picked.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get colourAfter;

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

  /// Toggle: the logo is cut into a circle, like a profile picture.
  ///
  /// In en, this message translates to:
  /// **'Round logo'**
  String get createRoundLogo;

  /// Detail of the round logo toggle.
  ///
  /// In en, this message translates to:
  /// **'Cut into a circle, like a profile picture'**
  String get createRoundLogoDetail;

  /// Label of the row of ready-made cards in the Frame tab.
  ///
  /// In en, this message translates to:
  /// **'Card style'**
  String get createCardStyle;

  /// Card style: no frame.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get createTemplateNone;

  /// Card style: a profile card like a messenger's, with a round logo and a handle under the code.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get createTemplateProfile;

  /// Card style: a dark label with large text under the code.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get createTemplateLabel;

  /// Sample handle a profile card puts under the code when it has no text.
  ///
  /// In en, this message translates to:
  /// **'@your_name'**
  String get createProfileSample;

  /// Sample text a label card puts under the code when it has no text.
  ///
  /// In en, this message translates to:
  /// **'Front desk'**
  String get createLabelSample;

  /// Label of how the frame text is set.
  ///
  /// In en, this message translates to:
  /// **'Text style'**
  String get createLettering;

  /// Text style choice.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get createTextBold;

  /// Text style choice.
  ///
  /// In en, this message translates to:
  /// **'Regular'**
  String get createTextRegular;

  /// Text style choice: bold with wide letter spacing.
  ///
  /// In en, this message translates to:
  /// **'Spaced'**
  String get createTextSpaced;

  /// Toggle: a soft shadow under the card.
  ///
  /// In en, this message translates to:
  /// **'Shadow'**
  String get createShadow;

  /// Detail of the shadow toggle.
  ///
  /// In en, this message translates to:
  /// **'A soft shadow under the card'**
  String get createShadowDetail;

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

  /// Button in a date field that opens a calendar.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get createPickDate;

  /// Button of a made code being edited: saves it in its place.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get createSaveChanges;

  /// Notice after an edited code is saved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get createChangesSaved;

  /// Option of a PDF on paper: one code or a page full of copies.
  ///
  /// In en, this message translates to:
  /// **'On the page'**
  String get createOnThePage;

  /// One code on the page of a PDF.
  ///
  /// In en, this message translates to:
  /// **'One'**
  String get createOnePerPage;

  /// A PDF page full of copies of the code.
  ///
  /// In en, this message translates to:
  /// **'Fill the page'**
  String get createFillPage;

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

  /// The menu of the code: note, folder, tags, delete
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get resultMore;

  /// The camera mode that checks guests in against a list
  ///
  /// In en, this message translates to:
  /// **'Check-in'**
  String get scanModeCheckIn;

  /// On the sheet of a code just scanned: opens the code's page, as History does.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get scanResultOpen;

  /// Screen reader label of the code just scanned: a tap opens its page.
  ///
  /// In en, this message translates to:
  /// **'Open the code\'s page'**
  String get scanResultOpenCode;

  /// Verdict: the guest is on the list and not in yet
  ///
  /// In en, this message translates to:
  /// **'Admitted'**
  String get checkInAdmitted;

  /// Under Admitted
  ///
  /// In en, this message translates to:
  /// **'On the list, first time'**
  String get checkInAdmittedSub;

  /// Verdict: the guest was let in before
  ///
  /// In en, this message translates to:
  /// **'Checked in before'**
  String get checkInAlready;

  /// When and where the guest was let in before
  ///
  /// In en, this message translates to:
  /// **'{time}, on this device'**
  String checkInAlreadyHere(String time);

  /// When and where the guest was let in before
  ///
  /// In en, this message translates to:
  /// **'{time}, on another device'**
  String checkInAlreadyElsewhere(String time);

  /// Verdict: the code is not on the list
  ///
  /// In en, this message translates to:
  /// **'Not on the list'**
  String get checkInNotOnList;

  /// Under Not on the list
  ///
  /// In en, this message translates to:
  /// **'No such code in {list}'**
  String checkInNotOnListSub(String list);

  /// How far the list is
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} checked in'**
  String checkInProgress(int done, int total);

  /// Scans the next guest
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get checkInNext;

  /// Takes the admission back
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get checkInUndo;

  /// Lets in a guest the list said no to
  ///
  /// In en, this message translates to:
  /// **'Admit anyway'**
  String get checkInAnyway;

  /// Shown when a code is read in check-in without a list
  ///
  /// In en, this message translates to:
  /// **'Pick a list first'**
  String get checkInNoList;

  /// Title of the sheet that picks the check-in list
  ///
  /// In en, this message translates to:
  /// **'Guest list'**
  String get checkInList;

  /// The button that picks another check-in list
  ///
  /// In en, this message translates to:
  /// **'Change the list'**
  String get checkInChangeList;

  /// On a batch: check guests in against it
  ///
  /// In en, this message translates to:
  /// **'Use as a check-in list'**
  String get checkInUseList;

  /// Button on a result: asks an online service about the number
  ///
  /// In en, this message translates to:
  /// **'Look up'**
  String get factsLookUp;

  /// Asks once before the first lookup; what is e.g. products
  ///
  /// In en, this message translates to:
  /// **'Look up {what} online?'**
  String factsAskTitle(String what);

  /// Explains what a lookup sends
  ///
  /// In en, this message translates to:
  /// **'ZXScanner sends only this number to {service} and keeps the answer on this device. You can turn it off in Settings › Online features.'**
  String factsAskBody(String service);

  /// Turns the online feature on
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get factsTurnOn;

  /// Leaves the feature off
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get factsNotNow;

  /// While a lookup runs
  ///
  /// In en, this message translates to:
  /// **'Asking {service}…'**
  String factsAsking(String service);

  /// No service knew the number
  ///
  /// In en, this message translates to:
  /// **'{service} knows nothing about this number'**
  String factsNothing(String service);

  /// The service could not be asked
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach {service} now'**
  String factsUnreachable(String service);

  /// Asks the service again
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get factsRetry;

  /// Opens the service's page for the number
  ///
  /// In en, this message translates to:
  /// **'Open on {service}'**
  String factsOpen(String service);

  /// Used in Look up {what} online?
  ///
  /// In en, this message translates to:
  /// **'products'**
  String get factsProducts;

  /// Used in Look up {what} online?
  ///
  /// In en, this message translates to:
  /// **'books'**
  String get factsBooks;

  /// Used in Look up {what} online?
  ///
  /// In en, this message translates to:
  /// **'vehicles'**
  String get factsVehicles;

  /// Row in the Create tab that opens Many codes.
  ///
  /// In en, this message translates to:
  /// **'Numbered, a list or a CSV'**
  String get labelsEntry;

  /// Second line of the Many codes row in the Create tab.
  ///
  /// In en, this message translates to:
  /// **'Label sheets for any printer paper'**
  String get labelsEntryDetail;

  /// Title of the page that makes many codes at once.
  ///
  /// In en, this message translates to:
  /// **'Many codes'**
  String get labelsManyTitle;

  /// Spoken name of the switch between numbered codes, a list and a CSV file.
  ///
  /// In en, this message translates to:
  /// **'Codes from'**
  String get labelsSourceLabel;

  /// Choice: codes numbered from a pattern.
  ///
  /// In en, this message translates to:
  /// **'Numbered'**
  String get labelsNumbered;

  /// Choice: codes typed or pasted one a line.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get labelsList;

  /// Spoken name of the barcode format menu.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get labelsFormat;

  /// Beside the preview of the first numbered code.
  ///
  /// In en, this message translates to:
  /// **'The first of {count}'**
  String labelsFirstOf(String count);

  /// While the codes are checked against the format.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get labelsChecking;

  /// Every code can be made in the format.
  ///
  /// In en, this message translates to:
  /// **'All {count} fit'**
  String labelsAllFit(String count);

  /// A numbered code cannot be made in the format.
  ///
  /// In en, this message translates to:
  /// **'“{item}” does not fit'**
  String labelsItemNotFit(String item);

  /// Label of the field with the pattern of numbered codes, such as AA{n:6}.
  ///
  /// In en, this message translates to:
  /// **'Pattern'**
  String get labelsPattern;

  /// Help under the pattern field.
  ///
  /// In en, this message translates to:
  /// **'{example} is the number with 6 digits; the text around it stays.'**
  String labelsPatternHelp(String example);

  /// The pattern has no place for the number, or two.
  ///
  /// In en, this message translates to:
  /// **'Put {n} or {padded} once where the number goes'**
  String labelsPatternProblem(String n, String padded);

  /// Field: the first number.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get labelsStart;

  /// Field: what each number adds.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get labelsStep;

  /// Field: how many codes.
  ///
  /// In en, this message translates to:
  /// **'How many'**
  String get labelsCount;

  /// The first number is not a whole number from 0.
  ///
  /// In en, this message translates to:
  /// **'A whole number from 0'**
  String get labelsStartProblem;

  /// The step is not a whole number or is 0.
  ///
  /// In en, this message translates to:
  /// **'A whole number other than 0'**
  String get labelsStepProblem;

  /// How many is not a whole number from 1, or counting down goes below 0.
  ///
  /// In en, this message translates to:
  /// **'From 1, and the numbers cannot go below 0'**
  String get labelsCountProblem;

  /// Too many codes for one batch.
  ///
  /// In en, this message translates to:
  /// **'At most {max}'**
  String labelsTooMany(String max);

  /// Label of the choice of a check digit added to each numbered code.
  ///
  /// In en, this message translates to:
  /// **'Check digit'**
  String get labelsCheckDigit;

  /// Choice: no check digit.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get labelsCheckDigitNone;

  /// The pattern has letters while a GS1 or Luhn check digit is on.
  ///
  /// In en, this message translates to:
  /// **'A check digit needs a pattern of digits only'**
  String get labelsCheckDigitProblem;

  /// Label of the field where a list of codes is typed or pasted.
  ///
  /// In en, this message translates to:
  /// **'One code per line'**
  String get labelsOnePerLine;

  /// How many codes the list has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No codes yet} one{1 code} other{{count} codes}}'**
  String labelsCodes(int count);

  /// Empty lines of the list that make no code.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 empty line left out} other{{count} empty lines left out}}'**
  String labelsEmptyLeftOut(int count);

  /// A code is in the list twice.
  ///
  /// In en, this message translates to:
  /// **'{item} is there twice'**
  String labelsTwice(String item);

  /// Several codes are in the list more than once.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 line repeats a code above it} other{{count} lines repeat codes above them}}'**
  String labelsRepeats(int count);

  /// Under a code that is in the list twice.
  ///
  /// In en, this message translates to:
  /// **'Keep both, or make one label for it'**
  String get labelsTwiceDetail;

  /// Button: keep the repeated codes.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get labelsKeepBoth;

  /// Button: make one label for each repeated code.
  ///
  /// In en, this message translates to:
  /// **'One label'**
  String get labelsOneLabel;

  /// Switch: print the code's text under it on the labels.
  ///
  /// In en, this message translates to:
  /// **'Text under each code'**
  String get labelsCaption;

  /// Under the switch of the text under each code in a list.
  ///
  /// In en, this message translates to:
  /// **'The line itself'**
  String get labelsCaptionDetail;

  /// A code of the list that does not fit the format, and why.
  ///
  /// In en, this message translates to:
  /// **'“{item}”: {problem}'**
  String labelsItemProblem(String item, String problem);

  /// A code of the CSV file that does not fit the format: its row, the code and why.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, “{item}”: {problem}'**
  String labelsRowProblem(int row, String item, String problem);

  /// Why a code cannot be made, in languages other than English.
  ///
  /// In en, this message translates to:
  /// **'it does not fit {format}'**
  String labelsNotFit(String format);

  /// Other codes that do not fit either.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 more like it} other{{count} more like it}}'**
  String labelsLikeIt(int count);

  /// Button: leave out the codes that do not fit.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Leave out 1 code} other{Leave out {count} codes}}'**
  String labelsLeaveOut(int count);

  /// Button: switch to Code 128, which holds letters.
  ///
  /// In en, this message translates to:
  /// **'Use Code 128'**
  String get labelsUseCode128;

  /// Row that opens a CSV file.
  ///
  /// In en, this message translates to:
  /// **'Choose a CSV file'**
  String get labelsCsvPick;

  /// Under the row that opens a CSV file.
  ///
  /// In en, this message translates to:
  /// **'Excel, Numbers and Google Sheets save one'**
  String get labelsCsvPickDetail;

  /// The CSV file picked is empty.
  ///
  /// In en, this message translates to:
  /// **'This file has no rows'**
  String get labelsCsvEmpty;

  /// How many rows the CSV file has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 row} other{{count} rows}}'**
  String labelsRows(int count);

  /// The character between the cells of the CSV file.
  ///
  /// In en, this message translates to:
  /// **'separated by {separator}'**
  String labelsSeparatedBy(String separator);

  /// On the row of the CSV file: pick another file.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get labelsReplace;

  /// Label over the columns of the CSV file to pick from.
  ///
  /// In en, this message translates to:
  /// **'Column with the codes'**
  String get labelsColumn;

  /// Switch: the first row of the CSV file names the columns.
  ///
  /// In en, this message translates to:
  /// **'Header row'**
  String get labelsHeaderRow;

  /// Button and page title: the codes on a sheet of labels to print.
  ///
  /// In en, this message translates to:
  /// **'Label sheet'**
  String get labelsSheet;

  /// The label sheet was opened without codes.
  ///
  /// In en, this message translates to:
  /// **'There are no codes for the sheet yet: make them in Many codes.'**
  String get labelsNoCodes;

  /// On the row of the label paper: pick another.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get labelsChange;

  /// Spoken text of the row of the label paper.
  ///
  /// In en, this message translates to:
  /// **'Paper: {name}. Change'**
  String labelsChangePaper(String name);

  /// Code size: as large as the label allows.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get labelsAuto;

  /// Label sheet: the label the first code goes on, to reuse a partly used sheet.
  ///
  /// In en, this message translates to:
  /// **'Start at label'**
  String get labelsStartAt;

  /// Under Start at label: the labels before it stay blank.
  ///
  /// In en, this message translates to:
  /// **'Skips labels already used on this sheet'**
  String get labelsStartAtDetail;

  /// Label of the order the codes fill the labels in.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get labelsOrder;

  /// Order: row by row.
  ///
  /// In en, this message translates to:
  /// **'Rows'**
  String get labelsOrderRows;

  /// Order: column by column.
  ///
  /// In en, this message translates to:
  /// **'Columns'**
  String get labelsOrderColumns;

  /// Note under the label sheet.
  ///
  /// In en, this message translates to:
  /// **'Print at 100 % (actual size), not “Fit to page”, or the codes miss the labels.'**
  String get labelsActualSize;

  /// Button that makes the PDF of the label sheet, with its pages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{PDF · 1 page} other{PDF · {count} pages}}'**
  String labelsPdfPages(int count);

  /// While the PDF of the label sheet is made.
  ///
  /// In en, this message translates to:
  /// **'Making… {percent} %'**
  String labelsMaking(int percent);

  /// The label sheet stopped at a code the format cannot hold.
  ///
  /// In en, this message translates to:
  /// **'A code could not be made: check the codes in Many codes'**
  String get labelsItemFailed;

  /// The labels are too small for a code.
  ///
  /// In en, this message translates to:
  /// **'The labels leave no room for a code'**
  String get labelsNoRoom;

  /// Button under the preview of the label sheet.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get labelsPreviousPage;

  /// Button under the preview of the label sheet.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get labelsNextPage;

  /// The page of the label sheet shown.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {pages}'**
  String labelsPageOf(int page, int pages);

  /// How many labels a sheet of paper has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 label} other{{count} labels}}'**
  String labelsPerSheet(int count);

  /// Millimetres, after a length.
  ///
  /// In en, this message translates to:
  /// **'mm'**
  String get labelsMm;

  /// Title of the catalogue of label paper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get labelsPaper;

  /// Hint of the search of label paper.
  ///
  /// In en, this message translates to:
  /// **'Number on the box: L7160, 5160, 4360'**
  String get labelsPaperSearch;

  /// Button that clears the search of label paper.
  ///
  /// In en, this message translates to:
  /// **'Clear the search'**
  String get labelsClearSearch;

  /// Filter: label paper of every maker.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get labelsFilterAll;

  /// Filter: the label paper the user added.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get labelsFilterMine;

  /// Spoken name of the A4 or Letter switch.
  ///
  /// In en, this message translates to:
  /// **'Paper size'**
  String get labelsPaperSize;

  /// Section of the label paper picked before.
  ///
  /// In en, this message translates to:
  /// **'Used before'**
  String get labelsUsedBefore;

  /// How many kinds of label paper the list shows, after A4 or Letter.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 kind} other{{count} kinds}}'**
  String labelsSheets(int count);

  /// How many kinds of label paper the search found.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing found} one{1 found} other{{count} found}}'**
  String labelsFound(int count);

  /// The catalogue has no label paper for the filters.
  ///
  /// In en, this message translates to:
  /// **'No paper here. Search by the number on the box, or add your own below.'**
  String get labelsNoPaper;

  /// Other product numbers of the same label paper.
  ///
  /// In en, this message translates to:
  /// **'Also {numbers}'**
  String labelsAlso(String numbers);

  /// Row that adds label paper the user measured.
  ///
  /// In en, this message translates to:
  /// **'My own paper'**
  String get labelsOwnPaper;

  /// Under the row that adds the user's own label paper.
  ///
  /// In en, this message translates to:
  /// **'Columns, rows, label size and margins'**
  String get labelsOwnPaperDetail;

  /// The name the user's own label paper starts with.
  ///
  /// In en, this message translates to:
  /// **'My labels'**
  String get labelsOwnPaperName;

  /// Field: the name of the user's own label paper.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get labelsPaperName;

  /// Label of the menu of the page size of the user's own label paper.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get labelsPage;

  /// Labels side by side on a sheet.
  ///
  /// In en, this message translates to:
  /// **'Across'**
  String get labelsAcross;

  /// Labels one above the other on a sheet.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get labelsDown;

  /// Field in millimetres.
  ///
  /// In en, this message translates to:
  /// **'Label width'**
  String get labelsLabelWidth;

  /// Field in millimetres.
  ///
  /// In en, this message translates to:
  /// **'Label height'**
  String get labelsLabelHeight;

  /// Field in millimetres: from the top of the page to the first row.
  ///
  /// In en, this message translates to:
  /// **'Top margin'**
  String get labelsTopMargin;

  /// Field in millimetres: from the left of the page to the first column.
  ///
  /// In en, this message translates to:
  /// **'Left margin'**
  String get labelsLeftMargin;

  /// Field in millimetres: between labels side by side.
  ///
  /// In en, this message translates to:
  /// **'Gap across'**
  String get labelsGapAcross;

  /// Field in millimetres: between labels one above the other.
  ///
  /// In en, this message translates to:
  /// **'Gap down'**
  String get labelsGapDown;

  /// A size of the user's own label paper is missing.
  ///
  /// In en, this message translates to:
  /// **'Fill in every size'**
  String get labelsFillIn;

  /// The labels fit the page: the space they take of the page's size.
  ///
  /// In en, this message translates to:
  /// **'Fits {page}: {used} of {size}'**
  String labelsFits(String page, String used, String size);

  /// The labels do not fit the page: the space they need of the page's size.
  ///
  /// In en, this message translates to:
  /// **'Too big for {page}: {used} of {size}'**
  String labelsTooBig(String page, String used, String size);

  /// Button that keeps the user's own label paper.
  ///
  /// In en, this message translates to:
  /// **'Save paper'**
  String get labelsSavePaper;

  /// Notice when no app on this system opens a link, a contact or an event: what it holds is put on the clipboard instead.
  ///
  /// In en, this message translates to:
  /// **'No app here opens it, so it is copied'**
  String get actionNoAppCopied;

  /// Notice when no authenticator app takes a two-factor code: its secret key is put on the clipboard to paste into one.
  ///
  /// In en, this message translates to:
  /// **'No authenticator app here: the setup key is copied'**
  String get actionOtpKeyCopied;

  /// Button on a place: opens the route to it in a maps app.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get actionDirections;

  /// Main button on an eSIM code: hands it to the system's eSIM setup.
  ///
  /// In en, this message translates to:
  /// **'Add eSIM'**
  String get actionAddEsim;

  /// Notice on Android after the eSIM settings open: the code is on the clipboard.
  ///
  /// In en, this message translates to:
  /// **'The activation code is copied: in the eSIM screen, choose to enter a code and paste it'**
  String get actionEsimPaste;

  /// Disabled main button after a Wi-Fi network is saved, to be joined once the user allows it.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get actionWifiSaved;

  /// Check after a Wi-Fi network is saved on Android 10: the system asks in a notification first.
  ///
  /// In en, this message translates to:
  /// **'{network} is saved: allow it in the notification and the phone joins it'**
  String actionWifiSavedTo(String network);

  /// Notice after a code image is put into the photo library.
  ///
  /// In en, this message translates to:
  /// **'Saved to Photos'**
  String get actionSavedToPhotos;

  /// Notice when the user keeps the photo library closed to the app.
  ///
  /// In en, this message translates to:
  /// **'The app may not add to Photos: allow it in Settings'**
  String get actionPhotosDenied;

  /// Title over the camera when another app started ZXScanner to scan a code for it; app is that app's name.
  ///
  /// In en, this message translates to:
  /// **'Scan for {app}'**
  String entryCallerTitle(String app);

  /// Title over the camera when another app, whose name is unknown, started ZXScanner to scan a code for it.
  ///
  /// In en, this message translates to:
  /// **'Scan for another app'**
  String get entryCallerTitleAny;

  /// Runs an online check of a link that is off
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get linkOnlineCheck;

  /// Asks once before following a short link
  ///
  /// In en, this message translates to:
  /// **'Follow short links?'**
  String get linkOnlineAskUnshortenTitle;

  /// What following a short link sends
  ///
  /// In en, this message translates to:
  /// **'ZXScanner asks {host} where the link leads, without opening the page. {host} sees the link. You can turn it off in Settings › Online features.'**
  String linkOnlineAskUnshortenBody(String host);

  /// Asks once before the first Safe Browsing check
  ///
  /// In en, this message translates to:
  /// **'Check links with Google?'**
  String get linkOnlineAskSafeTitle;

  /// What a Safe Browsing check sends
  ///
  /// In en, this message translates to:
  /// **'ZXScanner sends the address to Google Safe Browsing before you open it. You can turn it off in Settings › Online features.'**
  String get linkOnlineAskSafeBody;

  /// While an online check runs
  ///
  /// In en, this message translates to:
  /// **'Asking…'**
  String get linkOnlineAsking;

  /// An online check could not be made
  ///
  /// In en, this message translates to:
  /// **'Could not ask now'**
  String get linkOnlineUnreachable;

  /// Where a short link ends
  ///
  /// In en, this message translates to:
  /// **'Leads to {host}'**
  String linkOnlineLeadsTo(String host);

  /// A short link that does not redirect
  ///
  /// In en, this message translates to:
  /// **'It leads nowhere else'**
  String get linkOnlineNotShort;

  /// Safe Browsing found nothing
  ///
  /// In en, this message translates to:
  /// **'Not on Google\'s lists of dangerous sites'**
  String get linkOnlineSafeClean;

  /// Safe Browsing listed the address
  ///
  /// In en, this message translates to:
  /// **'Google lists it as dangerous'**
  String get linkOnlineSafeListed;

  /// Safe Browsing has no key in this build
  ///
  /// In en, this message translates to:
  /// **'Not set up in this build'**
  String get linkOnlineSafeNoKey;

  /// A Safe Browsing threat
  ///
  /// In en, this message translates to:
  /// **'malware'**
  String get linkOnlineMalware;

  /// A Safe Browsing threat
  ///
  /// In en, this message translates to:
  /// **'phishing'**
  String get linkOnlinePhishing;

  /// A Safe Browsing threat
  ///
  /// In en, this message translates to:
  /// **'unwanted software'**
  String get linkOnlineUnwanted;

  /// A Safe Browsing threat
  ///
  /// In en, this message translates to:
  /// **'harmful apps'**
  String get linkOnlineHarmful;

  /// Title of the page that exports History to a file and imports files into it; also its row in Settings
  ///
  /// In en, this message translates to:
  /// **'Export and import'**
  String get transferTitle;

  /// The switch to the export part of the page
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get transferExport;

  /// The switch to the import part of the page; also the Import button above History on a computer
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get transferImport;

  /// What a screen reader says for the Export / Import switch
  ///
  /// In en, this message translates to:
  /// **'Export or import'**
  String get transferMode;

  /// Label over the choice of codes to export
  ///
  /// In en, this message translates to:
  /// **'Which codes'**
  String get transferWhich;

  /// Export every code of History
  ///
  /// In en, this message translates to:
  /// **'All of History'**
  String get transferAll;

  /// Export the codes History shows with its search and filters
  ///
  /// In en, this message translates to:
  /// **'What is shown now'**
  String get transferShown;

  /// Export the codes selected in History
  ///
  /// In en, this message translates to:
  /// **'The selected ones'**
  String get transferSelected;

  /// Export the codes of the batch (a folder) the page was opened from
  ///
  /// In en, this message translates to:
  /// **'This batch'**
  String get transferBatch;

  /// How many codes a choice holds
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no codes} one{1 code} other{{count} codes}}'**
  String transferCodes(int count);

  /// Under What is shown now, when History is not filtered
  ///
  /// In en, this message translates to:
  /// **'No filters on'**
  String get transferNoFilter;

  /// Under What is shown now: the words searched for, in quotes
  ///
  /// In en, this message translates to:
  /// **'“{text}”'**
  String transferSearched(String text);

  /// Label over the choice of file format; also the format column when matching columns
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get transferFormat;

  /// Under CSV
  ///
  /// In en, this message translates to:
  /// **'For any spreadsheet'**
  String get transferCsvDetail;

  /// Under Excel
  ///
  /// In en, this message translates to:
  /// **'A table for Excel and Numbers'**
  String get transferExcelDetail;

  /// Under JSON
  ///
  /// In en, this message translates to:
  /// **'For developers'**
  String get transferJsonDetail;

  /// The file format that holds everything of History
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get transferBackup;

  /// Under Backup
  ///
  /// In en, this message translates to:
  /// **'Everything, for another device'**
  String get transferBackupDetail;

  /// Under PDF
  ///
  /// In en, this message translates to:
  /// **'A list to print, with the codes'**
  String get transferPdfDetail;

  /// Label over the switches of what the file holds
  ///
  /// In en, this message translates to:
  /// **'Include'**
  String get transferInclude;

  /// Switch: put pictures of the codes into the file
  ///
  /// In en, this message translates to:
  /// **'Pictures of the codes'**
  String get transferPictures;

  /// Why the pictures switch is off and cannot be turned on
  ///
  /// In en, this message translates to:
  /// **'History keeps no pictures yet'**
  String get transferPicturesNone;

  /// Switch: put notes, folders and tags into the file
  ///
  /// In en, this message translates to:
  /// **'Notes, folders and tags'**
  String get transferNotes;

  /// Switch: put where codes were scanned into the file
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get transferPlaces;

  /// Under Places
  ///
  /// In en, this message translates to:
  /// **'Only codes saved with a place'**
  String get transferPlacesDetail;

  /// Shown instead of the switches when Backup is chosen
  ///
  /// In en, this message translates to:
  /// **'A backup holds everything: codes, notes, folders, tags, places, My codes and styles.'**
  String get transferBackupHolds;

  /// The main button of export
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to export} one{Export 1 code} other{Export {count} codes}}'**
  String transferExportButton(int count);

  /// Under the export button
  ///
  /// In en, this message translates to:
  /// **'The file is made on this device; you choose where it goes.'**
  String get transferExportFoot;

  /// On the export button while the file is made
  ///
  /// In en, this message translates to:
  /// **'Making the file…'**
  String get transferMaking;

  /// Shown once the export file is saved
  ///
  /// In en, this message translates to:
  /// **'The file is saved'**
  String get transferSaved;

  /// Shown when making the export file failed
  ///
  /// In en, this message translates to:
  /// **'The file could not be made'**
  String get transferFailed;

  /// The box that picks a file to import
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get transferChoose;

  /// Under Choose a file
  ///
  /// In en, this message translates to:
  /// **'Or drop it here on a tablet or a computer'**
  String get transferDrop;

  /// Label over the list of files import reads
  ///
  /// In en, this message translates to:
  /// **'Reads'**
  String get transferReads;

  /// A file import reads
  ///
  /// In en, this message translates to:
  /// **'A ZXScanner backup'**
  String get transferReadsBackup;

  /// Under A ZXScanner backup
  ///
  /// In en, this message translates to:
  /// **'Everything: codes, notes, folders, tags, My codes and styles'**
  String get transferReadsBackupDetail;

  /// A file import reads
  ///
  /// In en, this message translates to:
  /// **'CSV, Excel or JSON from ZXScanner'**
  String get transferReadsOwn;

  /// Under CSV, Excel or JSON from ZXScanner
  ///
  /// In en, this message translates to:
  /// **'Codes, notes and tags'**
  String get transferReadsOwnDetail;

  /// A file import reads
  ///
  /// In en, this message translates to:
  /// **'CSV or Excel from another scanner app'**
  String get transferReadsOther;

  /// Under CSV or Excel from another scanner app
  ///
  /// In en, this message translates to:
  /// **'You match its columns once'**
  String get transferReadsOtherDetail;

  /// Note at the end of the import part
  ///
  /// In en, this message translates to:
  /// **'Codes already in History are skipped, so importing the same file twice is safe.'**
  String get transferSkipNote;

  /// Shown while an import file is read
  ///
  /// In en, this message translates to:
  /// **'Reading the file…'**
  String get transferReading;

  /// Shown when an import file is of no kind import reads
  ///
  /// In en, this message translates to:
  /// **'This file can\'t be read. Choose a ZXScanner export, or a CSV or Excel table.'**
  String get transferUnreadable;

  /// After an import: how many codes it added
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new codes} one{1 code added} other{{count} codes added}}'**
  String transferAdded(int count);

  /// After an import: how many codes it skipped as History had them
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{nothing skipped} one{1 already in History} other{{count} already in History}}'**
  String transferSkipped(int count);

  /// Button after an import
  ///
  /// In en, this message translates to:
  /// **'Open History'**
  String get transferOpenHistory;

  /// Title of the sheet that matches another app's columns
  ///
  /// In en, this message translates to:
  /// **'Match the columns'**
  String get transferColumnsTitle;

  /// Text of the column matching sheet
  ///
  /// In en, this message translates to:
  /// **'Show which column holds what. Files with the same columns are read this way from now on.'**
  String get transferColumnsBody;

  /// The column that holds what the code says
  ///
  /// In en, this message translates to:
  /// **'Text of the code'**
  String get transferColumnText;

  /// The column that holds when the code was scanned
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get transferColumnDate;

  /// The column that holds a note
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get transferColumnNote;

  /// No column holds this
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get transferColumnNone;

  /// A column of a table without names: Column A
  ///
  /// In en, this message translates to:
  /// **'Column {name}'**
  String transferColumn(String name);

  /// Switch on the column matching sheet
  ///
  /// In en, this message translates to:
  /// **'The first row holds column names'**
  String get transferHeaderRow;

  /// The main button of the column matching sheet
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to import} one{Import 1 code} other{Import {count} codes}}'**
  String transferImportButton(int count);

  /// Shown for Export until it is built.
  ///
  /// In en, this message translates to:
  /// **'Export comes in a later version.'**
  String get historyExportSoon;

  /// Tray menu item (Windows, Linux): select an area of the screen and read its codes. Sentence case, as these menus write.
  ///
  /// In en, this message translates to:
  /// **'Scan an area of the screen'**
  String get trayScanArea;

  /// Tray menu item: read the codes in the picture on the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Read the clipboard'**
  String get trayReadClipboard;

  /// Tray menu item: open the webcam page.
  ///
  /// In en, this message translates to:
  /// **'Scan with the webcam'**
  String get trayWebcam;

  /// Heading over the last three codes in the menu bar item and the tray menu; a click on one copies it.
  ///
  /// In en, this message translates to:
  /// **'Recent · click to copy'**
  String get trayRecent;

  /// Tray menu item: quit the app.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get trayQuit;

  /// Disabled line in the tray menu on Linux under Wayland, where an app cannot take system-wide keys.
  ///
  /// In en, this message translates to:
  /// **'Ctrl+Alt+S and Ctrl+Alt+V work only in an X11 session'**
  String get trayNoKeys;

  /// Title of the lock screen over History.
  ///
  /// In en, this message translates to:
  /// **'History is locked'**
  String get lockTitle;

  /// Text under the lock screen's title.
  ///
  /// In en, this message translates to:
  /// **'Unlock to see your codes. Scanning works without it, and new codes still land here.'**
  String get lockBody;

  /// Lock screen button on an iPhone or iPad with Face ID.
  ///
  /// In en, this message translates to:
  /// **'Unlock with Face ID'**
  String get lockWithFaceId;

  /// Lock screen button on a device with Touch ID.
  ///
  /// In en, this message translates to:
  /// **'Unlock with Touch ID'**
  String get lockWithTouchId;

  /// Lock screen button on an Android phone with a fingerprint sensor.
  ///
  /// In en, this message translates to:
  /// **'Unlock with fingerprint'**
  String get lockWithFingerprint;

  /// Lock screen button on an Android phone with face unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock with face'**
  String get lockWithFace;

  /// Lock screen button on Windows.
  ///
  /// In en, this message translates to:
  /// **'Unlock with Windows Hello'**
  String get lockWithHello;

  /// Lock screen button where the device's passcode or several kinds of biometrics unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get lockUnlock;

  /// Second lock screen button: the system's prompt, to enter the passcode instead.
  ///
  /// In en, this message translates to:
  /// **'Use the device passcode'**
  String get lockUsePasscode;

  /// Second lock screen button on a Mac: the system's prompt, to enter the password instead.
  ///
  /// In en, this message translates to:
  /// **'Use your password'**
  String get lockUsePassword;

  /// Shown when the face, the finger or the passcode was not recognised.
  ///
  /// In en, this message translates to:
  /// **'Not recognised. Try again.'**
  String get lockFailed;

  /// Shown when the system stops asking after too many failed tries.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Unlock the device, then try again.'**
  String get lockLockedOut;

  /// Why the app asks, in the system's Face ID, Touch ID, fingerprint or Windows Hello prompt.
  ///
  /// In en, this message translates to:
  /// **'Unlock to see your History'**
  String get lockReason;

  /// Title of the system's fingerprint prompt on Android.
  ///
  /// In en, this message translates to:
  /// **'Unlock History'**
  String get lockPromptTitle;

  /// Section of Settings › Privacy and lock with the History lock.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get lockSection;

  /// Switch: History asks for Face ID, Touch ID, a fingerprint, Windows Hello or the passcode.
  ///
  /// In en, this message translates to:
  /// **'Lock History'**
  String get lockHistory;

  /// Line under Lock History with Face ID.
  ///
  /// In en, this message translates to:
  /// **'With Face ID. Scanning works without it'**
  String get lockDetailFaceId;

  /// Line under Lock History with Touch ID.
  ///
  /// In en, this message translates to:
  /// **'With Touch ID. Scanning works without it'**
  String get lockDetailTouchId;

  /// Line under Lock History on Android with a fingerprint sensor.
  ///
  /// In en, this message translates to:
  /// **'With your fingerprint. Scanning works without it'**
  String get lockDetailFingerprint;

  /// Line under Lock History on Android with face unlock.
  ///
  /// In en, this message translates to:
  /// **'With your face. Scanning works without it'**
  String get lockDetailFace;

  /// Line under Lock History on Android with several kinds of biometrics.
  ///
  /// In en, this message translates to:
  /// **'With biometrics or the passcode. Scanning works without it'**
  String get lockDetailBiometrics;

  /// Line under Lock History on Windows.
  ///
  /// In en, this message translates to:
  /// **'With Windows Hello. Scanning works without it'**
  String get lockDetailHello;

  /// Line under Lock History on a device without biometrics.
  ///
  /// In en, this message translates to:
  /// **'With the device passcode. Scanning works without it'**
  String get lockDetailPasscode;

  /// Line under Lock History on Linux and in the browser, where the app cannot ask for biometrics.
  ///
  /// In en, this message translates to:
  /// **'Not available on this system'**
  String get lockUnavailableSystem;

  /// Line under Lock History on a device without a passcode or biometrics.
  ///
  /// In en, this message translates to:
  /// **'Set a screen lock on this device to use it'**
  String get lockUnavailableDevice;

  /// Dropdown: how long the app may be away before History locks again.
  ///
  /// In en, this message translates to:
  /// **'Lock after'**
  String get lockAfter;

  /// Lock after: as soon as the app is left.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get lockAfterImmediately;

  /// Lock after: minutes away.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} minute} other{{count} minutes}}'**
  String lockAfterMinutes(int count);

  /// Lock after: an hour away.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get lockAfterHour;

  /// Value of the Privacy and lock row while History is locked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get lockLocked;

  /// Value of the Privacy and lock row while History is unlocked.
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get lockUnlocked;

  /// The page and row of syncing History between the user's devices.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get settingsSync;

  /// The value of settingsSync while sync is off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsSyncOff;

  /// The headline of the Sync page while sync is off.
  ///
  /// In en, this message translates to:
  /// **'Keep History on all your devices'**
  String get syncHeadline;

  /// Under syncHeadline.
  ///
  /// In en, this message translates to:
  /// **'Codes, notes, folders and tags go to your own cloud storage. They pass through no server of ours.'**
  String get syncIntro;

  /// Section label: where History syncs to.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get syncWhere;

  /// Apple's cloud storage, a place to sync to.
  ///
  /// In en, this message translates to:
  /// **'iCloud'**
  String get syncICloud;

  /// Under syncICloud: the devices iCloud syncs between.
  ///
  /// In en, this message translates to:
  /// **'iPhone, iPad and Mac'**
  String get syncICloudDetail;

  /// Google's cloud storage, a place to sync to.
  ///
  /// In en, this message translates to:
  /// **'Google Drive'**
  String get syncDrive;

  /// Under syncDrive: the devices Google Drive syncs between.
  ///
  /// In en, this message translates to:
  /// **'Any device, the web too'**
  String get syncDriveDetail;

  /// A place to sync to that this build of the app cannot use yet.
  ///
  /// In en, this message translates to:
  /// **'Not set up in this build'**
  String get syncNotSetUp;

  /// What sync sends to Google Drive and where it keeps it; shown before sync is turned on.
  ///
  /// In en, this message translates to:
  /// **'Your codes with their notes, folders and tags, your styles, My codes and check-ins go to a hidden folder of your Google Drive that only ZXScanner can open. Settings stay on this device.'**
  String get syncWhatDrive;

  /// What sync sends to iCloud and where it keeps it; shown before sync is turned on.
  ///
  /// In en, this message translates to:
  /// **'Your codes with their notes, folders and tags, your styles, My codes and check-ins go to ZXScanner\'s own space in your iCloud. Settings stay on this device.'**
  String get syncWhatICloud;

  /// Button: signs in when needed and turns sync on.
  ///
  /// In en, this message translates to:
  /// **'Turn on sync'**
  String get syncTurnOn;

  /// Button: stops syncing; what was synced stays.
  ///
  /// In en, this message translates to:
  /// **'Turn off sync'**
  String get syncTurnOff;

  /// When History last synced.
  ///
  /// In en, this message translates to:
  /// **'Last sync: {when}'**
  String syncLast(String when);

  /// Sync is on but has not finished once.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get syncNever;

  /// A sync is going on.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncRunning;

  /// Button: syncs at once.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// How many codes History holds, and where they sync.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 code} other{{count} codes}} in {place}'**
  String syncCodesIn(int count, String place);

  /// A sync that finished less than a minute ago.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get syncJustNow;

  /// A sync that finished minutes ago.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute ago} other{{count} minutes ago}}'**
  String syncMinutesAgo(int count);

  /// Section label: the Google account sync uses.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get syncAccount;

  /// The account row when its address is not known.
  ///
  /// In en, this message translates to:
  /// **'Google account'**
  String get syncGoogleAccount;

  /// Button: signs in to the account again.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get syncSignIn;

  /// Button: signs out of the account and stops syncing.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get syncSignOut;

  /// Button: syncs again after a problem.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get syncTryAgain;

  /// Section label: the devices that sync.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get syncDevices;

  /// The device the app runs on, in the list of devices.
  ///
  /// In en, this message translates to:
  /// **'{name} · this device'**
  String syncThisDevice(String name);

  /// A device that syncs from the web app.
  ///
  /// In en, this message translates to:
  /// **'Web browser'**
  String get syncDeviceWeb;

  /// Sync stopped: the account must sign in again.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to sync'**
  String get syncProblemSignedOut;

  /// Sync stopped: the system's keychain or keyring (the Secret Service on Linux) could not keep or give the Google sign-in; the user must sign in again.
  ///
  /// In en, this message translates to:
  /// **'The system\'s password store could not keep the sign-in: check that it is available and unlocked, then sign in again'**
  String get syncProblemSecretStore;

  /// Sync stopped: no connection to the place.
  ///
  /// In en, this message translates to:
  /// **'{place} could not be reached'**
  String syncProblemOffline(String place);

  /// Sync stopped: the user's storage is full.
  ///
  /// In en, this message translates to:
  /// **'{place} is full'**
  String syncProblemFull(String place);

  /// Sync stopped: another device writes a newer format.
  ///
  /// In en, this message translates to:
  /// **'Another device has a newer ZXScanner: update the app to sync'**
  String get syncProblemTooNew;

  /// Sync stopped: other devices' changes are not all there yet.
  ///
  /// In en, this message translates to:
  /// **'Some changes have not arrived yet: sync again later'**
  String get syncProblemIncomplete;

  /// Sync stopped for another reason.
  ///
  /// In en, this message translates to:
  /// **'Sync did not finish'**
  String get syncProblemFailed;

  /// A switch of the History lock
  ///
  /// In en, this message translates to:
  /// **'Hide in the app switcher'**
  String get lockHideInSwitcher;

  /// What the switch does
  ///
  /// In en, this message translates to:
  /// **'While the lock is on, the switcher shows the app covered'**
  String get lockHideInSwitcherDetail;

  /// Row of Settings › About and the title of its page: the highlights of version 2.0.
  ///
  /// In en, this message translates to:
  /// **'What’s new in 2.0'**
  String get settingsWhatsNew;

  /// Row of Settings › About: opens the app's page in the store it came from.
  ///
  /// In en, this message translates to:
  /// **'Rate ZXScanner'**
  String get settingsRate;

  /// Row of Settings › About: shares a short text about the app.
  ///
  /// In en, this message translates to:
  /// **'Tell a friend'**
  String get settingsTellFriend;

  /// The text Tell a friend shares; link is the app's page.
  ///
  /// In en, this message translates to:
  /// **'ZXScanner scans and makes QR codes and barcodes. Free, without ads, accounts or tracking, and open source: {link}'**
  String settingsTellFriendText(String link);

  /// First line of What's new in 2.0.
  ///
  /// In en, this message translates to:
  /// **'ZXScanner 2.0 is rebuilt from the ground up.'**
  String get whatsNewIntro;

  /// What's new in 2.0: reading.
  ///
  /// In en, this message translates to:
  /// **'Reads 17 kinds of codes'**
  String get whatsNewReads;

  /// What's new in 2.0: reading, the line under it.
  ///
  /// In en, this message translates to:
  /// **'From the camera, photos, PDFs and the clipboard, one at a time or in batches'**
  String get whatsNewReadsDetail;

  /// What's new in 2.0: understanding the contents.
  ///
  /// In en, this message translates to:
  /// **'Understands what a code holds'**
  String get whatsNewKnows;

  /// What's new in 2.0: understanding the contents, the line under it.
  ///
  /// In en, this message translates to:
  /// **'Links, Wi‑Fi, contacts, events, payments, 2FA, eSIMs and more'**
  String get whatsNewKnowsDetail;

  /// What's new in 2.0: History.
  ///
  /// In en, this message translates to:
  /// **'History kept in order'**
  String get whatsNewHistory;

  /// What's new in 2.0: History, the line under it.
  ///
  /// In en, this message translates to:
  /// **'Search, folders, tags, notes, a lock, export and import'**
  String get whatsNewHistoryDetail;

  /// What's new in 2.0: making codes.
  ///
  /// In en, this message translates to:
  /// **'Makes codes in your style'**
  String get whatsNewMakes;

  /// What's new in 2.0: making codes, the line under it.
  ///
  /// In en, this message translates to:
  /// **'More than 20 kinds of codes, with print and labels'**
  String get whatsNewMakesDetail;

  /// What's new in 2.0: widgets, shortcuts and sync.
  ///
  /// In en, this message translates to:
  /// **'Widgets, shortcuts and sync'**
  String get whatsNewWidgets;

  /// What's new in 2.0: widgets, shortcuts and sync, the line under it.
  ///
  /// In en, this message translates to:
  /// **'Sync through your own Google Drive or iCloud, only if you turn it on'**
  String get whatsNewWidgetsDetail;

  /// What's new in 2.0: still free.
  ///
  /// In en, this message translates to:
  /// **'Still free'**
  String get whatsNewFree;

  /// What's new in 2.0: still free, the line under it.
  ///
  /// In en, this message translates to:
  /// **'No ads, no account and no tracking'**
  String get whatsNewFreeDetail;

  /// Screen reader label of the card on Scan before the camera is started.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get scanCameraRegion;

  /// Title on Scan when the camera waits for the user (after Not now on the first run).
  ///
  /// In en, this message translates to:
  /// **'Let ZXScanner use the camera'**
  String get scanCameraAskTitle;

  /// Text under the title on Scan when the camera waits for the user.
  ///
  /// In en, this message translates to:
  /// **'Codes are read on this device. The camera picture is not recorded or sent.'**
  String get scanCameraAskBody;

  /// Button on Scan that starts the camera; the system may ask for access.
  ///
  /// In en, this message translates to:
  /// **'Allow camera'**
  String get scanCameraAllow;

  /// Label over the other ways to read a code when the camera is not started.
  ///
  /// In en, this message translates to:
  /// **'Or read a code from'**
  String get scanOrReadFrom;

  /// Button: read a code from a photo or a file.
  ///
  /// In en, this message translates to:
  /// **'Photo or file'**
  String get scanPhotoOrFile;

  /// Submenu of the macOS menu bar item with My codes; a click opens one full screen. Title case, as macOS menus.
  ///
  /// In en, this message translates to:
  /// **'My Codes'**
  String get menuMyCodes;

  /// A file larger than the app reads; size is the limit in megabytes.
  ///
  /// In en, this message translates to:
  /// **'{file} is larger than {size} MB, the most ZXScanner reads.'**
  String fileTooLarge(String file, int size);

  /// Settings section on macOS: the app's icon in the menu bar and opening at login.
  ///
  /// In en, this message translates to:
  /// **'Menu bar'**
  String get settingsMenuBar;

  /// Settings section on Windows and Linux: the app's icon in the tray (notification area) and opening at login.
  ///
  /// In en, this message translates to:
  /// **'Tray'**
  String get settingsTray;

  /// Settings switch (macOS): the app's icon in the menu bar. On, closing the window keeps the app running there.
  ///
  /// In en, this message translates to:
  /// **'Icon in the menu bar'**
  String get settingsMenuBarIcon;

  /// Settings switch (Windows, Linux): the app's icon in the tray. On, closing the window keeps the app running there.
  ///
  /// In en, this message translates to:
  /// **'Icon in the tray'**
  String get settingsTrayIcon;

  /// Line under the menu bar or tray icon switch.
  ///
  /// In en, this message translates to:
  /// **'Scan an area or the clipboard from it'**
  String get settingsMenuBarIconDetail;

  /// Settings switch: the app starts when the user logs in to the computer.
  ///
  /// In en, this message translates to:
  /// **'Open at login'**
  String get settingsOpenAtLogin;

  /// Line under Open at login (macOS) while the menu bar icon is on: no window at login, only the icon.
  ///
  /// In en, this message translates to:
  /// **'Starts quietly in the menu bar'**
  String get settingsOpenAtLoginMenuBar;

  /// Line under Open at login (Windows, Linux) while the tray icon is on: no window at login, only the icon.
  ///
  /// In en, this message translates to:
  /// **'Starts quietly in the tray'**
  String get settingsOpenAtLoginTray;

  /// Line under Open at login while the menu bar or tray icon is off: the window opens at login.
  ///
  /// In en, this message translates to:
  /// **'Opens its window when you log in'**
  String get settingsOpenAtLoginWindow;

  /// Line under Open at login (macOS) when the system waits for the user to allow it; a tap opens that place.
  ///
  /// In en, this message translates to:
  /// **'Allow it in System Settings › Login Items'**
  String get settingsOpenAtLoginApproval;

  /// Line under Open at login on Windows (Store package), where Windows itself turns it on; a tap opens that page of Windows Settings.
  ///
  /// In en, this message translates to:
  /// **'Turn it on in Settings › Apps › Startup'**
  String get settingsOpenAtLoginSystem;

  /// Create, error correction: the level Auto picked.
  ///
  /// In en, this message translates to:
  /// **'Auto picked {level}: recommended'**
  String createEccAutoChose(String level);

  /// Create, error correction: the level Auto picked.
  ///
  /// In en, this message translates to:
  /// **'Auto picked {level}: what the logo needs'**
  String createEccAutoChoseLogo(String level);

  /// Row title in Create's style controls: the QR error correction level.
  ///
  /// In en, this message translates to:
  /// **'Error correction'**
  String get createEcc;

  /// The Auto choice of the error correction menu, with the level it picks (a letter such as M, or a percentage for Aztec).
  ///
  /// In en, this message translates to:
  /// **'Auto · {level}'**
  String createEccAuto(String level);

  /// Second line of a QR error correction level in its menu.
  ///
  /// In en, this message translates to:
  /// **'Restores {percent} % of the code'**
  String createEccRestores(int percent);

  /// A greyed-out error correction level in the menu: the logo needs more.
  ///
  /// In en, this message translates to:
  /// **'Too little for this logo'**
  String get createEccTooLittle;

  /// Line under the Error correction row.
  ///
  /// In en, this message translates to:
  /// **'More reads when scratched or under a logo; less keeps the code sparse'**
  String get createEccDetail;

  /// Line under the Error correction row when the chosen level is below what the logo needs. chosen and level are level letters.
  ///
  /// In en, this message translates to:
  /// **'{chosen} is too little for this logo: {level} is used'**
  String createEccTooLow(String chosen, String level);

  /// Line under the Error correction row of a SEPA or Swiss QR-bill code, whose level is fixed.
  ///
  /// In en, this message translates to:
  /// **'{level}, as the payment standard asks'**
  String createEccFixed(String level);

  /// The Auto choice of the error correction menu for formats whose level the app does not know in advance (Aztec, PDF417).
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get createEccAutoPlain;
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
