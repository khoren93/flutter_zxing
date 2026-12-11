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
