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
  String get historySearchHint => 'Search codes, notes and tags';

  @override
  String get historyClearSearch => 'Clear the search';

  @override
  String get historyCancel => 'Cancel';

  @override
  String get historySelect => 'Select';

  @override
  String get historySelectAll => 'Select all';

  @override
  String get historyDone => 'Done';

  @override
  String historySelected(int count) {
    return '$count selected';
  }

  @override
  String get historyClearSelection => 'Clear the selection';

  @override
  String get historyToday => 'Today';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String get historyFolders => 'Folders';

  @override
  String get historyFavourites => 'Favourites';

  @override
  String get historyLinks => 'Links';

  @override
  String get historyWifi => 'Wi‑Fi';

  @override
  String get historyProducts => 'Products';

  @override
  String get historyCreated => 'Created';

  @override
  String get historyAll => 'All';

  @override
  String get historyFilters => 'Filters';

  @override
  String historyFiltersOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count on',
      one: '1 on',
      zero: 'none on',
    );
    return '$_temp0';
  }

  @override
  String historyRepeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Scanned $count times',
      one: 'Scanned once',
    );
    return '$_temp0';
  }

  @override
  String get historyFavourite => 'Favourite';

  @override
  String get historyKind => 'Kind';

  @override
  String get historyMoreKinds => 'More kinds';

  @override
  String get historySource => 'Source';

  @override
  String get historySourceAny => 'Any';

  @override
  String get historySourceCamera => 'Camera';

  @override
  String get historySourceFile => 'File';

  @override
  String get historyWhen => 'When';

  @override
  String get historyAnyTime => 'Any time';

  @override
  String get historyLast7Days => 'Last 7 days';

  @override
  String get historyLast30Days => 'Last 30 days';

  @override
  String get historyFolder => 'Folder';

  @override
  String get historyAnyFolder => 'Any folder';

  @override
  String get historyNoFolder => 'No folder';

  @override
  String get historyFavouritesOnly => 'Favourites only';

  @override
  String get historyWithNote => 'With a note';

  @override
  String get historyReset => 'Reset';

  @override
  String historyShowCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count codes',
      one: 'Show 1 code',
      zero: 'No codes',
    );
    return '$_temp0';
  }

  @override
  String get historyExport => 'Export';

  @override
  String get historyExportSoon => 'Export comes in a later version.';

  @override
  String get historyMove => 'Move';

  @override
  String get historyTag => 'Tag';

  @override
  String get historyDelete => 'Delete';

  @override
  String historyDeleted(String title) {
    return '$title deleted';
  }

  @override
  String historyDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes deleted',
      one: '1 code deleted',
    );
    return '$_temp0';
  }

  @override
  String get historyUndo => 'Undo';

  @override
  String get historyAddFavourite => 'Add to favourites';

  @override
  String get historyRemoveFavourite => 'Remove from favourites';

  @override
  String historyMovedTo(String folder) {
    return 'Moved to “$folder”';
  }

  @override
  String get historyMovedOut => 'Taken out of the folder';

  @override
  String historyTagged(String tag) {
    return 'Tagged #$tag';
  }

  @override
  String get historyEmptyTitle => 'Nothing here yet';

  @override
  String get historyEmptyBody =>
      'Codes you scan or create show up here, newest first. They stay on this device.';

  @override
  String get historyScanCode => 'Scan a code';

  @override
  String get historyCreateOne => 'Create one';

  @override
  String historyNoMatch(String query) {
    return 'No codes match “$query”';
  }

  @override
  String get historyNoMatchFilters => 'No codes match the filters';

  @override
  String get historyNoMatchBody => 'Search looks in codes, notes and tags.';

  @override
  String historyFiltersAreOn(int count, String filters) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filters are on: $filters.',
      one: 'One filter is on: $filters.',
    );
    return '$_temp0';
  }

  @override
  String get historyClearFilters => 'Clear the filters';

  @override
  String get historyFoldersAndTags => 'Folders and tags';

  @override
  String get historyTags => 'Tags';

  @override
  String get historyNewFolder => 'New folder';

  @override
  String get historyNewTag => 'New tag';

  @override
  String get historyName => 'Name';

  @override
  String get historyCreate => 'Create';

  @override
  String get historySave => 'Save';

  @override
  String get historyRename => 'Rename';

  @override
  String get historyDeleteFolderDetail =>
      'Its codes stay in History, out of any folder.';

  @override
  String get historyDeleteTagDetail => 'The codes stay; only the tag goes.';

  @override
  String get historyFoldersNote =>
      'A code sits in one folder and can carry any number of tags. A check-in list is a folder whose codes are the tickets.';

  @override
  String get historyNoTags => 'No tags yet: add them to a code in its note.';

  @override
  String historyCodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes',
      one: '1 code',
    );
    return '$_temp0';
  }

  @override
  String get historyNoteTitle => 'Note, folder and tags';

  @override
  String get historyNote => 'Note';

  @override
  String get historyNoteHint => 'Add a note';

  @override
  String get historyAddTag => 'Add tag';

  @override
  String historyRemoveTag(String tag) {
    return 'Remove $tag';
  }

  @override
  String get historyKeepPlace => 'Keep the place';

  @override
  String get historyPlaceSaved => 'Saved because Place is on in Settings';

  @override
  String get historyOriginCamera => 'Camera';

  @override
  String get historyOriginImage => 'Picture';

  @override
  String get historyOriginPdf => 'PDF';

  @override
  String get historyOriginScreen => 'Screen area';

  @override
  String get historyOriginShared => 'Shared to the app';

  @override
  String get historyOriginCreated => 'Created';

  @override
  String get historyOriginImported => 'Imported';

  @override
  String historyDayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get historyCode => 'Code';

  @override
  String get historyFormat => 'Format';

  @override
  String get historyActions => 'Actions';

  @override
  String get historyMoveTo => 'Move to';

  @override
  String get historyTagWith => 'Put a tag';

  @override
  String get historySwipeHint =>
      'Swipe left to delete, right to add to favourites';
}
