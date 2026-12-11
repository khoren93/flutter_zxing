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
  String get scanScreenArea => 'Screen area';

  @override
  String get scanScreenAreaUnavailable =>
      'To read an area of the screen, install a screenshot tool: grim and slurp, Spectacle, GNOME Screenshot, Flameshot, maim or scrot.';

  @override
  String get menuScanArea => 'Scan Screen Area';

  @override
  String get menuReadClipboard => 'Read Clipboard';

  @override
  String get menuWebcam => 'Webcam…';

  @override
  String get menuOpen => 'Open ZXScanner';

  @override
  String get menuQuit => 'Quit ZXScanner';

  @override
  String get menuNothingFound => 'No code found';

  @override
  String get menuNothingFoundBody =>
      'Select the code with a little margin and try again.';

  @override
  String get menuNoPicture => 'The clipboard has no picture.';

  @override
  String menuFound(int count, String copied) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes saved to History',
      one: 'Saved to History',
    );
    String _temp1 = intl.Intl.selectLogic(copied, {
      'true': ' · copied',
      'other': '',
    });
    return '$_temp0$_temp1';
  }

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
  String get resultCopy => 'Copy';

  @override
  String get resultShare => 'Share';

  @override
  String get resultShowAsCode => 'Show as code';

  @override
  String get resultSearch => 'Search';

  @override
  String get resultSearchWeb => 'Search the web';

  @override
  String get resultOpen => 'Open';

  @override
  String resultOpenIn(String service) {
    return 'Open in $service';
  }

  @override
  String get resultOpenAnyway => 'Open anyway';

  @override
  String get resultOpenFailed => 'Nothing here can open this';

  @override
  String get resultCopyAddress => 'Copy address';

  @override
  String get resultLinkSafe => 'Looks safe to open';

  @override
  String get resultLinkEncrypted => 'Encrypted connection';

  @override
  String get resultLinkHttps => 'The address starts with https';

  @override
  String get resultLinkEncryptedNotWho =>
      'Encryption says nothing about who runs the site';

  @override
  String get resultLinkHttp => 'Opens without https';

  @override
  String get resultLinkHttpDetail =>
      'Others on the same network can see what you type';

  @override
  String get resultLinkNotEncrypted => 'Not encrypted';

  @override
  String get resultLinkPlainLetters => 'Plain letters in the address';

  @override
  String get resultLinkPlainLettersDetail =>
      'Nothing that only looks like another letter';

  @override
  String get resultLinkOneAlphabet => 'No look-alike letters';

  @override
  String resultLinkOpensAs(String address) {
    return 'The browser opens it as $address';
  }

  @override
  String get resultLinkUnshorten => 'Find out where it leads';

  @override
  String resultLinkUnshortenDetail(String host) {
    return 'Asks $host without opening the page';
  }

  @override
  String get resultLinkSafeBrowsing => 'Google Safe Browsing';

  @override
  String get resultLinkSafeBrowsingDetail =>
      'Not checked: it sends the address to Google';

  @override
  String get resultLinkShort => 'A short link hides where it leads';

  @override
  String get resultLinkDeceptive => 'Not the address it seems';

  @override
  String get resultScriptCyrillic => 'Cyrillic';

  @override
  String get resultScriptGreek => 'Greek';

  @override
  String get resultScriptArmenian => 'Armenian';

  @override
  String get resultScriptOther => 'foreign';

  @override
  String resultLinkLookalikeLetter(String letter, String script, String latin) {
    return '«$letter» is a $script letter, not Latin «$latin»';
  }

  @override
  String resultLinkMixedLetter(String letter, String script) {
    return '«$letter» is a $script letter among Latin ones';
  }

  @override
  String resultLinkLookalikeWord(String word, String script) {
    return 'Every letter of «$word» is $script, not Latin';
  }

  @override
  String resultLinkRealAddress(String address) {
    return 'The real address is $address';
  }

  @override
  String resultLinkUserInfo(String host, String name) {
    return 'Opens $host, not $name';
  }

  @override
  String get resultLinkUserInfoDetail =>
      'What stands before @ in an address is only a name';

  @override
  String get resultCopyPassword => 'Copy password';

  @override
  String get resultCopyNetwork => 'Copy network name';

  @override
  String get resultWifiJoin => 'Join network';

  @override
  String get resultWifiConnected => 'Connected';

  @override
  String resultWifiConnectedTo(String network) {
    return 'Connected to $network';
  }

  @override
  String resultWifiShareText(String network, String password) {
    return 'Wi‑Fi $network, password $password';
  }

  @override
  String get resultWifiJoinFailed =>
      'Could not join the network. Copy the password and join in the system\'s settings.';

  @override
  String get resultWifiWeb =>
      'A browser cannot join a network. Copy the password, or scan the code with the phone app.';

  @override
  String get resultWifiManual =>
      'Join it in the system\'s Wi‑Fi settings: copy the password first.';

  @override
  String get resultNetwork => 'Network';

  @override
  String get resultPassword => 'Password';

  @override
  String get resultSecurity => 'Security';

  @override
  String get resultHidden => 'Hidden';

  @override
  String get resultYes => 'Yes';

  @override
  String get resultNo => 'No';

  @override
  String get resultAddContact => 'Add to contacts';

  @override
  String get resultCall => 'Call';

  @override
  String get resultMessage => 'Message';

  @override
  String get resultContactNote =>
      'Nothing is added until you tap Add: the card opens in Contacts for a last look.';

  @override
  String get resultAddEvent => 'Add to calendar';

  @override
  String get resultWriteEmail => 'Write email';

  @override
  String get resultTo => 'To';

  @override
  String get resultSubject => 'Subject';

  @override
  String get resultMessageText => 'Message';

  @override
  String get resultWriteMessage => 'Write message';

  @override
  String get resultOpenMaps => 'Open in Maps';

  @override
  String get resultLatitude => 'Latitude';

  @override
  String get resultLongitude => 'Longitude';

  @override
  String get resultAltitude => 'Altitude';

  @override
  String resultMetres(String value) {
    return '$value m';
  }

  @override
  String get resultQuery => 'Search';

  @override
  String get resultGeoNote => 'No map is loaded until you ask.';

  @override
  String get resultCopyAmount => 'Copy amount';

  @override
  String get resultCopyReference => 'Copy reference';

  @override
  String get resultCorrespondentAccount => 'Correspondent account';

  @override
  String get resultAmount => 'Amount';

  @override
  String get resultCurrency => 'Currency';

  @override
  String get resultCopyDetails => 'Copy details';

  @override
  String get resultPayUpi => 'Pay with UPI';

  @override
  String get resultCopyPix => 'Copy Pix code';

  @override
  String get resultDue => 'Due';

  @override
  String get resultPaymentNote =>
      'ZXScanner never pays. It reads the details and hands them to your bank’s app.';

  @override
  String get resultPaymentProblems => 'Check the details before paying';

  @override
  String get resultPaymentAddsUp => 'The details add up';

  @override
  String get resultIbanRight => 'IBAN checksum is right';

  @override
  String get resultUpiRight => 'UPI ID is well formed';

  @override
  String get resultAmountRead => 'Amount and currency are read';

  @override
  String resultIssueEmpty(String field) {
    return '$field is missing';
  }

  @override
  String resultIssueChecksum(String field) {
    return '$field: the check digits do not add up';
  }

  @override
  String resultIssueTooLong(String field) {
    return '$field is too long';
  }

  @override
  String resultIssueRange(String field) {
    return '$field is out of range';
  }

  @override
  String resultIssueConflict(String field) {
    return '$field does not fit the other details';
  }

  @override
  String resultIssueInvalid(String field) {
    return '$field is not valid';
  }

  @override
  String get resultAddAuthenticator => 'Add to authenticator';

  @override
  String get resultAlgorithm => 'Algorithm';

  @override
  String resultOtpNote(String who) {
    return 'A secret: History keeps only $who and the account, never the secret itself.';
  }

  @override
  String get resultOtpNotKept =>
      'History keeps only who this code is for, never its secret. Scan the code again to add it to an authenticator.';

  @override
  String get resultCopyCode => 'Copy code';

  @override
  String get resultSmdp => 'SM-DP+ address';

  @override
  String get resultActivationCode => 'Activation code';

  @override
  String get resultEsimNote =>
      'To add it, open the eSIM settings of the phone and paste or scan this code there.';

  @override
  String get resultOpenWallet => 'Open wallet';

  @override
  String get resultLabel => 'Label';

  @override
  String get resultCryptoNote =>
      'Check the address again in the wallet: a payment cannot be undone.';

  @override
  String get resultDppNote =>
      'Add the device from the system\'s Wi‑Fi settings: they scan this code themselves.';

  @override
  String get resultSmartHomeNote =>
      'Add the device in your smart home app: it scans this code itself.';

  @override
  String get resultCopyBooking => 'Copy booking';

  @override
  String get resultFlightStatus => 'Flight status';

  @override
  String get resultFlight => 'Flight';

  @override
  String get resultLicenseHidden =>
      'Name and birth date stay hidden until you ask; never kept in History';

  @override
  String get resultShowAll => 'Show all';

  @override
  String get resultName => 'Name';

  @override
  String get resultIssued => 'Issued';

  @override
  String get resultLicenseNotKept =>
      'A driver’s license is never kept in History.';

  @override
  String get resultRegion => 'Region';

  @override
  String get resultCheckDigitUnused =>
      'Does not add up: often unused outside North America';

  @override
  String get resultCheckDigitWrong => 'Wrong';

  @override
  String get resultOnlineOff => 'Online details are off';

  @override
  String resultOnlineSends(String service) {
    return 'When they are on, only the number is sent, to $service.';
  }

  @override
  String get resultPrefix => 'Prefix';

  @override
  String get resultPrefixDetail =>
      'Where the number was issued, not where it was made';

  @override
  String resultExpiredOn(String date) {
    return 'Expired on $date';
  }

  @override
  String get resultExpiredDetail =>
      'The use-by date has passed: check before you use it.';

  @override
  String get resultCopyFields => 'Copy fields';

  @override
  String get resultCopyBytes => 'Copy bytes';

  @override
  String get resultSaveFile => 'Save file';

  @override
  String get resultAsRead => 'As read';

  @override
  String get resultFavouriteAdd => 'Add to favourites';

  @override
  String get resultFavouriteRemove => 'Remove from favourites';

  @override
  String get resultScanned => 'Scanned';

  @override
  String get resultCreated => 'Created';

  @override
  String get resultOnline => 'Online';

  @override
  String get resultFromCamera => 'Camera';

  @override
  String get resultFromImage => 'Picture';

  @override
  String get resultFromPdf => 'PDF';

  @override
  String get resultFromScreen => 'Screen area';

  @override
  String get resultFromShared => 'Shared to the app';

  @override
  String get resultFromCreated => 'Made in Create';

  @override
  String get resultFromImported => 'From an export file';

  @override
  String get resultFolder => 'Folder';

  @override
  String get resultTags => 'Tags';

  @override
  String get resultDetails => 'Technical details';

  @override
  String get resultDetailsHint => 'Format, error correction, bytes';

  @override
  String get resultMissing => 'This code is no longer in History.';

  @override
  String get resultContent => 'Content';

  @override
  String get resultVersion => 'Version';

  @override
  String get resultEcLevel => 'Error correction';

  @override
  String get resultTurned => 'Turned';

  @override
  String get resultMirrored => 'Mirrored';

  @override
  String get resultInverted => 'Inverted colours';

  @override
  String get resultSequence => 'Structured append';

  @override
  String resultSequencePart(int index, int count) {
    return 'Part $index of $count';
  }

  @override
  String get resultAimId => 'AIM ID';

  @override
  String get resultAimDetail =>
      'Read by scanners and PLCs to tell formats apart';

  @override
  String get resultRead => 'Read';

  @override
  String get resultDetailsNotKept =>
      'History keeps the format and the text: the version and error correction are known only right after a scan.';

  @override
  String get resultCopyText => 'Copy text';

  @override
  String get resultBatchEmpty => 'No codes in this folder.';

  @override
  String get resultBatchFoot => 'Tap a code to open its page';

  @override
  String get resultClose => 'Close';

  @override
  String resultToday(String time) {
    return 'Today, $time';
  }

  @override
  String resultYesterday(String time) {
    return 'Yesterday, $time';
  }

  @override
  String resultBytes(int count) {
    return 'Bytes · $count';
  }

  @override
  String resultExpiresIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Expires in $count days',
      one: 'Expires tomorrow',
      zero: 'Expires today',
    );
    return '$_temp0';
  }

  @override
  String resultCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes',
      one: '$count code',
    );
    return '$_temp0';
  }

  @override
  String resultScans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count scans',
      one: '$count scan',
    );
    return '$_temp0';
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
