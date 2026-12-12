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
  String get settingsTone => 'Beep';

  @override
  String get toneClassic => 'Classic scanner';

  @override
  String get toneSoft => 'Soft';

  @override
  String get toneChirp => 'Rising chirp';

  @override
  String get toneTwice => 'Double beep';

  @override
  String get toneBlip => 'Short blip';

  @override
  String get toneBuzz => 'Error buzz';

  @override
  String get settingsVibration => 'Vibration';

  @override
  String get settingsNoVibration => 'This device does not vibrate';

  @override
  String get settingsAfterScan => 'After a scan';

  @override
  String get afterScanResult => 'Show a card';

  @override
  String get afterScanOpenPage => 'Open the code\'s page';

  @override
  String get afterScanOpenLinks => 'Open web links at once';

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
  String get resultValueHidden => 'hidden';

  @override
  String get resultShare => 'Share';

  @override
  String get resultShowAsCode => 'Show as code';

  @override
  String get resultEditCopy => 'Edit a copy';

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
  String get resultPlace => 'Where it was scanned';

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
  String get resultMask => 'Mask';

  @override
  String get resultMaskDetail =>
      'The pattern over the modules, 0–7: each maker picks its own, so one text can look different';

  @override
  String get createMask => 'Mask';

  @override
  String get createMaskAuto => 'Auto';

  @override
  String createMaskNumber(int number) {
    return 'Mask $number';
  }

  @override
  String get createMaskDetail =>
      'The pattern laid over the modules. The code reads the same with any of them';

  @override
  String createMaskAutoChose(int number) {
    return 'Auto picked mask $number, the one with the most even modules';
  }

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
      'History has only the format and the text of this code: its version and error correction were not kept.';

  @override
  String get resultCopyText => 'Copy text';

  @override
  String get resultBatchEmpty => 'No codes in this folder.';

  @override
  String get resultBatchFoot => 'Tap a code to open its page';

  @override
  String get historyOpenBatch => 'Open as a batch';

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
  String get historyPickDates => 'Pick dates…';

  @override
  String get historyChangeDates => 'Change dates';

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
  String get historyPlaceSaved =>
      'Saved while Save the place was on in Settings';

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
  String get settingsPrivacy => 'Privacy and lock';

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
      'Reads and makes the codes, on the zxing-cpp engine';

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
  String settingsFormatsTotal(int kinds, int formats) {
    String _temp0 = intl.Intl.pluralLogic(
      kinds,
      locale: localeName,
      other: '$kinds kinds',
      one: '1 kind',
    );
    String _temp1 = intl.Intl.pluralLogic(
      formats,
      locale: localeName,
      other: '$formats formats',
      one: '1 format',
    );
    return 'Reads $_temp0, $_temp1';
  }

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
  String get settingsOnlineProductsDetail =>
      'Open Food Facts and Open Beauty Facts, by barcode';

  @override
  String get settingsOnlineBooks => 'Books';

  @override
  String get settingsOnlineBooksDetail =>
      'Open Library, then Google Books, by ISBN';

  @override
  String get settingsOnlineVehicles => 'Vehicles';

  @override
  String get settingsOnlineVehiclesDetail => 'NHTSA vPIC, by VIN';

  @override
  String get settingsOnlineFoot =>
      'Scanning, History and Create never need the internet.';

  @override
  String get settingsOnlinePdf => 'PDFs';

  @override
  String get pdfFontTitle => 'Font for PDFs';

  @override
  String pdfFontMissing(int kb) {
    return 'Cyrillic and Armenian letters in PDFs. About $kb KB from khoren.dev';
  }

  @override
  String pdfFontSaved(int kb) {
    return 'Downloaded, $kb KB: PDFs show Cyrillic and Armenian letters';
  }

  @override
  String get pdfFontDownloading => 'Downloading…';

  @override
  String get pdfFontDownload => 'Download';

  @override
  String get pdfFontDelete => 'Delete';

  @override
  String get pdfFontAskTitle => 'Download a font for PDFs?';

  @override
  String pdfFontAskBody(int kb) {
    return 'The fonts built into PDFs have no Cyrillic or Armenian letters, so they print as ?. ZXScanner can download a font for them ($kb KB) from khoren.dev, the site of its library, and keep it on this device. Only the font is requested: nothing about you or your codes is sent.';
  }

  @override
  String get pdfFontFailed => 'The font could not be downloaded';

  @override
  String get settingsPrivacyKeeps => 'What History keeps';

  @override
  String get accessSection => 'Access';

  @override
  String get accessCamera => 'Camera';

  @override
  String get accessPhotos => 'Photos';

  @override
  String get accessLocation => 'Location';

  @override
  String get accessLocationDetail => 'Asked only when Save the place is on';

  @override
  String get accessPhotosSave =>
      'Only to save codes to Photos; picking photos needs no access';

  @override
  String get accessPhotosPicker => 'The app sees only the photos you pick';

  @override
  String get accessInBrowser => 'Set in the browser\'s site settings';

  @override
  String get accessAllowed => 'Allowed';

  @override
  String get accessNotAsked => 'Not asked';

  @override
  String get accessNotAllowed => 'Not allowed';

  @override
  String get accessServiceOff => 'Off on this device';

  @override
  String get accessNotNeeded => 'Not needed';

  @override
  String get settingsKeep => 'Keep codes';

  @override
  String get settingsKeepDetail =>
      'Older codes go; favourites and My codes stay';

  @override
  String get settingsKeepSynced =>
      'Sync is on: codes stay until you delete them';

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
  String get settingsImagesDetail =>
      'Only the code, as scanned; off deletes them';

  @override
  String get settingsPlace => 'Save the place';

  @override
  String get settingsPlaceDetail => 'Asks for your location only when on';

  @override
  String get placeDeniedTitle => 'Location is not allowed';

  @override
  String get placeDeniedBody =>
      'ZXScanner may not use your location, so Save the place stays off. You can allow it in Settings, only while the app is in use.';

  @override
  String get placeServiceOffTitle => 'Location services are off';

  @override
  String get placeServiceOffBody =>
      'Turn on location services in Settings to save the place of each scan.';

  @override
  String get placeUnavailable => 'This device cannot tell where it is';

  @override
  String get placeTurnedOff =>
      'Save the place is off: ZXScanner may no longer use your location';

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
      'A free barcode and QR code scanner and generator. No ads, no account, no tracking.';

  @override
  String get settingsMadeWithAbout =>
      'The open-source Flutter package that reads and makes every code here, built on the zxing-cpp engine';

  @override
  String get settingsSourceCode => 'Source code';

  @override
  String get settingsSourceCodeDetail => 'Open source on GitHub, MIT License';

  @override
  String get settingsPrivacyPolicy => 'Privacy policy';

  @override
  String get settingsPrivacyPolicyDetail =>
      'What stays on your device and what leaves it';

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
      'Only to read codes. The camera picture is not recorded, kept or sent.';

  @override
  String get settingsOnboardingNotNow => 'Not now: use photos and files';

  @override
  String get createMyCodes => 'My codes';

  @override
  String get createMyCodesFirstTitle => 'Your Wi‑Fi or card, one tap away';

  @override
  String get createMyCodesFirstDetail =>
      'Show it full screen for guests, or from a widget on the Home Screen.';

  @override
  String get createAddCode => 'Add a code';

  @override
  String get createNewCode => 'New code';

  @override
  String get createAllKinds => 'All kinds';

  @override
  String get createMadeLately => 'Made lately';

  @override
  String get createInHistory => 'In History';

  @override
  String get createSearchKinds => 'Search kinds and services';

  @override
  String get createClearSearch => 'Clear the search';

  @override
  String get createNoKind => 'No kind matches the search';

  @override
  String createMore(int count) {
    return '$count more';
  }

  @override
  String get createReadOnlyKinds =>
      'Boarding passes, driver’s licences and smart home setup codes are read, not made: airlines, states and device makers issue them.';

  @override
  String get createGroupEveryday => 'Everyday';

  @override
  String get createGroupServices => 'Apps and services';

  @override
  String get createGroupPayments => 'Payments';

  @override
  String get createGroupAccounts => 'Accounts and devices';

  @override
  String get createGroupProducts => 'Products';

  @override
  String get createGroupAnyData => 'Any data';

  @override
  String get createKindApp => 'App';

  @override
  String get createKindLink => 'Link';

  @override
  String get createKindText => 'Text';

  @override
  String get createKindWifi => 'Wi‑Fi';

  @override
  String get createKindContact => 'Contact';

  @override
  String get createKindEmail => 'Email';

  @override
  String get createKindPhone => 'Phone';

  @override
  String get createKindSms => 'SMS';

  @override
  String get createKindGeo => 'Location';

  @override
  String get createKindEvent => 'Event';

  @override
  String get createKindPayment => 'Payment';

  @override
  String get createKindSepa => 'SEPA transfer';

  @override
  String get createKindSwiss => 'Swiss QR-bill';

  @override
  String get createKindUpi => 'UPI';

  @override
  String get createKindPix => 'PIX and EMV';

  @override
  String get createKindSpayd => 'SPAYD';

  @override
  String get createKindGost => 'GOST';

  @override
  String get createKindOtp => '2FA account';

  @override
  String get createKindEsim => 'eSIM';

  @override
  String get createKindCrypto => 'Crypto address';

  @override
  String get createKindWifiDpp => 'Wi‑Fi Easy Connect';

  @override
  String get createKindProduct => 'Product';

  @override
  String get createKindGs1 => 'GS1 with data';

  @override
  String get createKindVin => 'VIN';

  @override
  String get createKindAnyFormat => 'Text in any format';

  @override
  String get createKindFile => 'From a file';

  @override
  String get createPreview => 'Preview';

  @override
  String get createPreviewLabel => 'The code';

  @override
  String get createFormat => 'Format';

  @override
  String get createFillIn => 'Fill in the form';

  @override
  String createFieldsToFix(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fields to fix',
      one: '1 field to fix',
    );
    return '$_temp0';
  }

  @override
  String get createCodeAppears => 'The code appears when every field is right.';

  @override
  String get createCannotHold => 'This format cannot hold it';

  @override
  String get createCannotHoldDetail =>
      'Shorten the text or pick another format.';

  @override
  String get createMoreFormats => 'More formats…';

  @override
  String get createByFormat => 'By format';

  @override
  String get createFormatHintQrCode => 'Any text · links, Wi-Fi, payments';

  @override
  String get createFormatHintMicroQrCode => 'Up to 35 digits · tiny parts';

  @override
  String get createFormatHintRmqrCode => 'Short text · narrow labels';

  @override
  String get createFormatHintDataMatrix => 'Any text · parts, medicine';

  @override
  String get createFormatHintAztec => 'Any text · tickets, boarding passes';

  @override
  String get createFormatHintAztecRune => 'A number 0–255 · sorting marks';

  @override
  String get createFormatHintPdf417 => 'Any text · IDs, shipping';

  @override
  String get createFormatHintCompactPdf417 => 'Any text · narrow labels';

  @override
  String get createFormatHintMicroPdf417 => 'Short text · small labels';

  @override
  String get createFormatHintCode128 => 'Text · shipping, warehouses';

  @override
  String get createFormatHintCode39 => 'Capitals, digits · industry, IDs';

  @override
  String get createFormatHintCode39Extended => 'English text · industry';

  @override
  String get createFormatHintCode93 => 'English text · post, logistics';

  @override
  String get createFormatHintCodabar =>
      'Digits between A–D · libraries, blood banks';

  @override
  String get createFormatHintItf => 'Digits · cartons';

  @override
  String get createFormatHintEan13 => '12–13 digits · shop products';

  @override
  String get createFormatHintEan8 => '7–8 digits · small products';

  @override
  String get createFormatHintUpcA => '11–12 digits · products in North America';

  @override
  String get createFormatHintUpcE =>
      '6–8 digits · small products in North America';

  @override
  String get createFormatHintIsbn => 'ISBN · books';

  @override
  String get createFormatHintDataBarOmni => 'GTIN · fresh food';

  @override
  String get createFormatHintDataBarStacked => 'GTIN · small packs';

  @override
  String get createFormatHintDataBarStackedOmni =>
      'GTIN · fruit and vegetables';

  @override
  String get createFormatHintDataBarLimited => 'GTIN · small items';

  @override
  String get createFormatHintDataBarExpanded =>
      'GS1 data · weighed food, coupons';

  @override
  String get createFormatHintDataBarExpandedStacked => 'GS1 data · coupons';

  @override
  String get createFormatHintCode32 => '8 digits · medicine in Italy';

  @override
  String get createFormatHintPzn => '7 digits · medicine in Germany';

  @override
  String get createFormatHintTelepen => 'English text · libraries';

  @override
  String get createFormatHintDxFilmEdge => 'DX number · photo film';

  @override
  String get createFitTooLong => 'Too long';

  @override
  String get createFitDigits => 'Digits only';

  @override
  String get createFitCode39 => 'Capitals, digits and - . \$ / + % only';

  @override
  String get createFitAscii => 'English letters, digits and signs only';

  @override
  String get createFitLatin1 => 'Latin letters, digits and signs only';

  @override
  String get createFitCodabar =>
      'A–D at both ends, digits and - \$ : / . + between';

  @override
  String get createSave => 'Save';

  @override
  String get createSaveToMine => 'Save to My codes';

  @override
  String get createSaved => 'Saved to History';

  @override
  String get createAddedToMine => 'Added to My codes';

  @override
  String createOptional(String label) {
    return '$label (optional)';
  }

  @override
  String get createShowPassword => 'Show the password';

  @override
  String get createHidePassword => 'Hide the password';

  @override
  String get createMakePassword => 'Make a strong password';

  @override
  String get createPhoneCountry => 'Country code';

  @override
  String get createPhoneNoCountry => 'No country';

  @override
  String get createPhoneNoCountryDetail => 'Type the + code';

  @override
  String get createPhoneSearch => 'Search countries';

  @override
  String get createPhoneNoMatches => 'No country found';

  @override
  String get createPhoneCheck =>
      'This doesn\'t look like a number of this country';

  @override
  String get createPhoneCheckWhole =>
      'Pick a country or type the number with its + code';

  @override
  String get createChooseFile => 'Choose a file';

  @override
  String get createFileDetail => 'Its bytes go into the code: a few KB at most';

  @override
  String createFileBytes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bytes',
      one: '1 byte',
    );
    return '$_temp0';
  }

  @override
  String get createChoose => 'Choose';

  @override
  String get createReplace => 'Replace';

  @override
  String get createFieldScheme => 'Scheme';

  @override
  String get createProblemEmpty => 'Fill this in';

  @override
  String createProblemTooLong(int limit) {
    return 'At most $limit characters';
  }

  @override
  String get createProblemInvalid => 'Check this value';

  @override
  String get createProblemChecksum =>
      'The check digits do not match. Look at the digits again.';

  @override
  String get createProblemOutOfRange => 'Out of range';

  @override
  String get createProblemConflict => 'Does not go with another field';

  @override
  String get createProblemUnsupported => 'Not supported';

  @override
  String get createProblemNumber => 'Enter a number';

  @override
  String get createProblemDate => 'Write it as 2027-03-14 18:30';

  @override
  String get createFieldLinkTo => 'Link to';

  @override
  String get createLinkWebsite => 'Website';

  @override
  String get createLinkService => 'App or service';

  @override
  String get createFieldUrl => 'Address';

  @override
  String get createFieldService => 'Service';

  @override
  String get createFieldServiceValue => 'Phone, user name or ID';

  @override
  String get createFieldUsername => 'User name';

  @override
  String get createFieldServiceId => 'ID or link';

  @override
  String get createFieldPlace => 'Place or address';

  @override
  String get createHelpWhatsAppMessage =>
      'The chat opens with this text typed in.';

  @override
  String get createFieldText => 'Text';

  @override
  String get createFieldNetwork => 'Network name';

  @override
  String get createFieldPassword => 'Password';

  @override
  String get createFieldSecurity => 'Security';

  @override
  String get createSecurityNone => 'None';

  @override
  String get createFieldHidden => 'Hidden network';

  @override
  String get createFieldHiddenDetail => 'The name is not broadcast';

  @override
  String get createFieldName => 'Name';

  @override
  String get createFieldOrganization => 'Organization';

  @override
  String get createFieldJobTitle => 'Job title';

  @override
  String get createFieldPhone => 'Phone number';

  @override
  String get createFieldEmail => 'Email';

  @override
  String get createFieldWebsite => 'Website';

  @override
  String get createFieldAddress => 'Address';

  @override
  String get createFieldNote => 'Note';

  @override
  String get createFieldCardFormat => 'Card format';

  @override
  String get createFieldEmailTo => 'To';

  @override
  String get createFieldSubject => 'Subject';

  @override
  String get createFieldMessage => 'Message';

  @override
  String get createFieldCallType => 'Call';

  @override
  String get createCallVoice => 'Phone';

  @override
  String get createCallFaceTimeAudio => 'FaceTime audio';

  @override
  String get createFieldLatitude => 'Latitude';

  @override
  String get createFieldLongitude => 'Longitude';

  @override
  String get createFieldPlaceName => 'Place name';

  @override
  String get createFieldEventTitle => 'Title';

  @override
  String get createFieldAllDay => 'All day';

  @override
  String get createFieldStart => 'Starts';

  @override
  String get createFieldEnd => 'Ends';

  @override
  String get createHelpDateTime => 'Year-month-day and time, or the day only';

  @override
  String get createFieldLocation => 'Place';

  @override
  String get createFieldDescription => 'Description';

  @override
  String get createFieldPayee => 'Payee';

  @override
  String get createFieldAmount => 'Amount';

  @override
  String get createFieldCreditorReference => 'Structured reference';

  @override
  String get createHelpReferenceOrText =>
      'An RF reference, or leave it empty and write a reference below.';

  @override
  String get createFieldReference => 'Reference';

  @override
  String get createFieldStreet => 'Street';

  @override
  String get createFieldBuilding => 'Building';

  @override
  String get createFieldPostalCode => 'Postal code';

  @override
  String get createFieldTown => 'Town';

  @override
  String get createFieldCountry => 'Country code';

  @override
  String get createFieldCurrency => 'Currency';

  @override
  String get createFieldUpiId => 'UPI ID';

  @override
  String get createFieldPixKey => 'PIX key';

  @override
  String get createFieldVariableSymbol => 'Variable symbol';

  @override
  String get createFieldAccount => 'Account';

  @override
  String get createFieldBank => 'Bank';

  @override
  String get createFieldCorrespondentAccount => 'Correspondent account';

  @override
  String get createFieldIssuer => 'Service';

  @override
  String get createFieldAccountName => 'Account';

  @override
  String get createFieldSecret => 'Secret key';

  @override
  String get createHelpSecret => 'Base32: letters A–Z and digits 2–7';

  @override
  String get createFieldOtpType => 'Type';

  @override
  String get createOtpTime => 'Time-based';

  @override
  String get createOtpCounter => 'Counter-based';

  @override
  String get createFieldDigits => 'Digits';

  @override
  String get createFieldPeriod => 'New code every';

  @override
  String get createFieldCounter => 'Counter';

  @override
  String get createFieldSmdp => 'SM-DP+ address';

  @override
  String get createFieldMatchingId => 'Activation code';

  @override
  String get createFieldConfirmationCode => 'Asks for a confirmation code';

  @override
  String get createFieldPublicKey => 'Public key';

  @override
  String get createFieldChannels => 'Channels';

  @override
  String get createFieldDeviceInfo => 'Device information';

  @override
  String get createFieldNumber => 'Number';

  @override
  String get createHelpCheckDigit =>
      'Without the last digit, it is worked out for you.';

  @override
  String get createFieldExpiry => 'Expiry date (17)';

  @override
  String get createHelpExpiry => 'Year, month and day: YYMMDD';

  @override
  String get createFieldBatch => 'Batch (10)';

  @override
  String get createFieldSerial => 'Serial (21)';

  @override
  String get createHelpVin => '17 letters and digits, no I, O or Q';

  @override
  String get createFieldData => 'Data';

  @override
  String get createFieldFile => 'File';

  @override
  String get createStyle => 'Style';

  @override
  String get createClose => 'Close';

  @override
  String get createReset => 'Reset';

  @override
  String get createDone => 'Done';

  @override
  String get createCancel => 'Cancel';

  @override
  String get createSaveStyleShort => 'Save';

  @override
  String get createStyleShape => 'Shape';

  @override
  String get createStyleColour => 'Colour';

  @override
  String get createStyleLogo => 'Logo';

  @override
  String get createStyleFrame => 'Frame';

  @override
  String get createModules => 'Modules';

  @override
  String get createEyes => 'Eyes';

  @override
  String get createShapeSquare => 'Square';

  @override
  String get createShapeRounded => 'Rounded';

  @override
  String get createShapeDots => 'Dots';

  @override
  String get createShapeCircle => 'Circle';

  @override
  String get createQuietZone => 'Quiet zone';

  @override
  String get createQuietZoneDetail =>
      'An empty margin that helps cameras find the code';

  @override
  String createQuietZoneModules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modules',
      one: '1 module',
      zero: 'No margin',
    );
    return '$_temp0';
  }

  @override
  String createQuietZoneStandard(String value) {
    return '$value, standard';
  }

  @override
  String get createLogoColour => 'Logo colour';

  @override
  String get createSameAsCode => 'Same as the code';

  @override
  String get createGradientStart => 'Start';

  @override
  String get createGradientEnd => 'End';

  @override
  String get createLogoWeb => 'Website';

  @override
  String get createLogoMessage => 'Message';

  @override
  String get colourCustom => 'Custom…';

  @override
  String get colourTitle => 'Custom colour';

  @override
  String get colourHue => 'Hue';

  @override
  String get colourSaturation => 'Saturation';

  @override
  String get colourBrightness => 'Brightness';

  @override
  String get colourHex => 'Hex code';

  @override
  String get colourHexProblem => 'Six hex digits, like 1F3A5F';

  @override
  String get colourRecent => 'Recent';

  @override
  String get colourBefore => 'Before';

  @override
  String get colourAfter => 'New';

  @override
  String get createCodeColour => 'Code colour';

  @override
  String get createSolid => 'Solid';

  @override
  String get createGradient => 'Gradient';

  @override
  String createColourLabel(String colour) {
    return 'Colour $colour';
  }

  @override
  String get createDirection => 'Direction';

  @override
  String get createDiagonal => 'Diagonal';

  @override
  String get createAcross => 'Across';

  @override
  String get createDown => 'Down';

  @override
  String get createBackground => 'Background';

  @override
  String get createTransparent => 'Transparent';

  @override
  String createContrastOne(String ratio) {
    return 'Contrast $ratio:1.';
  }

  @override
  String createContrastTwo(String light, String dark) {
    return 'Contrast $light:1 at the light end, $dark:1 at the dark end.';
  }

  @override
  String get createContrastAdvice =>
      'Keep the code darker than the background, 3:1 or more, so every camera reads it.';

  @override
  String get createBuiltIn => 'Built in';

  @override
  String get createNoLogo => 'None';

  @override
  String get createYourImage => 'Your image';

  @override
  String get createLogoSize => 'Size';

  @override
  String get createClearBehind => 'Clear behind the logo';

  @override
  String get createClearBehindDetail =>
      'The logo sits on the background, not on the modules';

  @override
  String createLogoNote(String level) {
    return 'The logo hides part of the code: error correction rises to $level so it still reads.';
  }

  @override
  String get createAbove => 'Above';

  @override
  String get createBelow => 'Below';

  @override
  String get createScanMe => 'Scan me';

  @override
  String get createTextSize => 'Text size';

  @override
  String get createCard => 'Card';

  @override
  String get createCardDetail => 'A rounded card behind the code and its text';

  @override
  String get createCardColour => 'Card colour';

  @override
  String get createCorners => 'Corners';

  @override
  String get createSmall => 'Small';

  @override
  String get createLarge => 'Large';

  @override
  String get createRoundLogo => 'Round logo';

  @override
  String get createRoundLogoDetail =>
      'Cut into a circle, like a profile picture';

  @override
  String get createCardStyle => 'Card style';

  @override
  String get createTemplateNone => 'None';

  @override
  String get createTemplateProfile => 'Profile';

  @override
  String get createTemplateLabel => 'Label';

  @override
  String get createProfileSample => '@your_name';

  @override
  String get createLabelSample => 'Front desk';

  @override
  String get createLettering => 'Text style';

  @override
  String get createTextBold => 'Bold';

  @override
  String get createTextRegular => 'Regular';

  @override
  String get createTextSpaced => 'Spaced';

  @override
  String get createShadow => 'Shadow';

  @override
  String get createShadowDetail => 'A soft shadow under the card';

  @override
  String get createSaveStyle => 'Save as a style';

  @override
  String get createKeepLogo => 'Keep the logo';

  @override
  String get createKeepText => 'Keep the text';

  @override
  String get createKeepTextDetail => 'Usually the text belongs to one code';

  @override
  String get createUseForNew => 'Use for every new code';

  @override
  String get createUseForNewDetail => 'New codes start in this style';

  @override
  String get createSaveStyleButton => 'Save style';

  @override
  String get createStyleSaved => 'Style saved';

  @override
  String createDeleteStyleTitle(String name) {
    return 'Delete the style “$name”?';
  }

  @override
  String get createDeleteStyle => 'Delete';

  @override
  String get createStyleClassic => 'Classic';

  @override
  String createDeleteStyleNamed(String name) {
    return 'Delete “$name”';
  }

  @override
  String get createExport => 'Export';

  @override
  String get createCheck => 'Check';

  @override
  String get createCheckOk => 'Ready to print';

  @override
  String get createCheckWarn => 'Reads, but not everywhere';

  @override
  String get createCheckBad => 'Does not read';

  @override
  String get createCheckReads => 'Reads back';

  @override
  String get createCheckReadsDetail =>
      'flutter_zxing read it and got the same data';

  @override
  String get createCheckNotReads => 'Does not read back';

  @override
  String get createCheckNotReadsDetail =>
      'Try a plainer style or more contrast';

  @override
  String createCheckLogoTooBig(String hides, String restores) {
    return 'The logo hides $hides % of the code; error correction restores at most $restores %';
  }

  @override
  String createCheckContrast(String ratio) {
    return 'Contrast $ratio : 1 at the lightest point';
  }

  @override
  String get createCheckContrastOk => 'Above 3 : 1, so phone cameras read it';

  @override
  String get createCheckContrastLow =>
      'Below 3 : 1: older phones and dim light may miss it';

  @override
  String get createCheckInverted =>
      'A light code on a dark ground: some readers miss it';

  @override
  String createCheckLogo(String hides) {
    return 'The logo hides $hides % of the code';
  }

  @override
  String createCheckLogoRestores(String restores) {
    return 'Error correction restores up to $restores %';
  }

  @override
  String get createCheckLogoUnknown =>
      'This format does not say how much it restores';

  @override
  String createCheckSize(String cm) {
    return 'Prints from $cm cm wide';
  }

  @override
  String createCheckSizeDetail(int px) {
    return 'At arm’s length; $px px on a screen';
  }

  @override
  String createCheckSummary(String ratio, String cm) {
    return 'Reads back · contrast $ratio : 1 · from $cm cm';
  }

  @override
  String get createFixContrast => 'Use darker colours';

  @override
  String get createFixLogoSmaller => 'Make the logo smaller';

  @override
  String get createFixLogoRemove => 'Remove the logo';

  @override
  String get createFixClassic => 'Back to the classic style';

  @override
  String get createExportAnyway => 'Export as it is';

  @override
  String get createExportOff => 'Export stays off until the code reads.';

  @override
  String get createImageSize => 'Size';

  @override
  String get createBackgroundAsStyled => 'As styled';

  @override
  String get createFrameAndText => 'Frame and text';

  @override
  String get createFileName => 'File name';

  @override
  String get createSvgNote =>
      'Vector: sharp at any size, for designers and print shops.';

  @override
  String get createPaper => 'Paper';

  @override
  String get createPaperCode => 'The code’s own size';

  @override
  String get createCodeSize => 'Code size';

  @override
  String createCodeSizeDetail(String cm) {
    return '$cm cm is the smallest that reads';
  }

  @override
  String get createLess => 'Smaller';

  @override
  String get createMore2 => 'Larger';

  @override
  String get createShare => 'Share';

  @override
  String get createPhotos => 'Photos';

  @override
  String get createFiles => 'Files';

  @override
  String get createCopy => 'Copy';

  @override
  String get createPrint => 'Print';

  @override
  String get createFileSaved => 'File saved';

  @override
  String get createImageCopied => 'Image copied';

  @override
  String get createSvgCopied => 'SVG copied';

  @override
  String get createExportFailed => 'Could not make the file';

  @override
  String get createRemoveFromMine => 'Remove from My codes';

  @override
  String get createRemoveFromMineDetail => 'The code stays in History.';

  @override
  String get createMoreActions => 'More';

  @override
  String createCodeOf(int index, int count) {
    return 'Code $index of $count';
  }

  @override
  String get createEdit => 'Edit';

  @override
  String get createPickDate => 'Pick a date';

  @override
  String get createSaveChanges => 'Save changes';

  @override
  String get createChangesSaved => 'Changes saved';

  @override
  String get createOnThePage => 'On the page';

  @override
  String get createOnePerPage => 'One';

  @override
  String get createFillPage => 'Fill the page';

  @override
  String get createBrightnessUp => 'Brightness is up while this is open';

  @override
  String get createCannotRedraw =>
      'This code keeps no secret, so it cannot be drawn again.';

  @override
  String get createCopyPassword => 'Copy the password';

  @override
  String get createPasswordCopied => 'Password copied';

  @override
  String get createInTheCode => 'In the code';

  @override
  String get resultMore => 'More';

  @override
  String get scanModeCheckIn => 'Check-in';

  @override
  String get scanResultOpen => 'Open';

  @override
  String get scanResultOpenCode => 'Open the code\'s page';

  @override
  String get checkInAdmitted => 'Admitted';

  @override
  String get checkInAdmittedSub => 'On the list, first time';

  @override
  String get checkInAlready => 'Checked in before';

  @override
  String checkInAlreadyHere(String time) {
    return '$time, on this device';
  }

  @override
  String checkInAlreadyElsewhere(String time) {
    return '$time, on another device';
  }

  @override
  String get checkInNotOnList => 'Not on the list';

  @override
  String checkInNotOnListSub(String list) {
    return 'No such code in $list';
  }

  @override
  String checkInProgress(int done, int total) {
    return '$done of $total checked in';
  }

  @override
  String get checkInNext => 'Next';

  @override
  String get checkInUndo => 'Undo';

  @override
  String get checkInAnyway => 'Admit anyway';

  @override
  String get checkInNoList => 'Pick a list first';

  @override
  String get checkInList => 'Guest list';

  @override
  String get checkInChangeList => 'Change the list';

  @override
  String get checkInUseList => 'Use as a check-in list';

  @override
  String get factsLookUp => 'Look up';

  @override
  String factsAskTitle(String what) {
    return 'Look up $what online?';
  }

  @override
  String factsAskBody(String service) {
    return 'ZXScanner sends only this number to $service and keeps the answer on this device. You can turn it off in Settings › Online features.';
  }

  @override
  String get factsTurnOn => 'Turn on';

  @override
  String get factsNotNow => 'Not now';

  @override
  String factsAsking(String service) {
    return 'Asking $service…';
  }

  @override
  String factsNothing(String service) {
    return '$service knows nothing about this number';
  }

  @override
  String factsUnreachable(String service) {
    return 'Can\'t reach $service now';
  }

  @override
  String get factsRetry => 'Try again';

  @override
  String factsOpen(String service) {
    return 'Open on $service';
  }

  @override
  String get factsProducts => 'products';

  @override
  String get factsBooks => 'books';

  @override
  String get factsVehicles => 'vehicles';

  @override
  String get labelsEntry => 'Numbered, a list or a CSV';

  @override
  String get labelsEntryDetail => 'Label sheets for any printer paper';

  @override
  String get labelsManyTitle => 'Many codes';

  @override
  String get labelsSourceLabel => 'Codes from';

  @override
  String get labelsNumbered => 'Numbered';

  @override
  String get labelsList => 'List';

  @override
  String get labelsFormat => 'Format';

  @override
  String labelsFirstOf(String count) {
    return 'The first of $count';
  }

  @override
  String get labelsChecking => 'Checking…';

  @override
  String labelsAllFit(String count) {
    return 'All $count fit';
  }

  @override
  String labelsItemNotFit(String item) {
    return '“$item” does not fit';
  }

  @override
  String get labelsPattern => 'Pattern';

  @override
  String labelsPatternHelp(String example) {
    return '$example is the number with 6 digits; the text around it stays.';
  }

  @override
  String labelsPatternProblem(String n, String padded) {
    return 'Put $n or $padded once where the number goes';
  }

  @override
  String get labelsStart => 'Start';

  @override
  String get labelsStep => 'Step';

  @override
  String get labelsCount => 'How many';

  @override
  String get labelsStartProblem => 'A whole number from 0';

  @override
  String get labelsStepProblem => 'A whole number other than 0';

  @override
  String get labelsCountProblem => 'From 1, and the numbers cannot go below 0';

  @override
  String labelsTooMany(String max) {
    return 'At most $max';
  }

  @override
  String get labelsCheckDigit => 'Check digit';

  @override
  String get labelsCheckDigitNone => 'None';

  @override
  String get labelsCheckDigitProblem =>
      'A check digit needs a pattern of digits only';

  @override
  String get labelsOnePerLine => 'One code per line';

  @override
  String labelsCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes',
      one: '1 code',
      zero: 'No codes yet',
    );
    return '$_temp0';
  }

  @override
  String labelsEmptyLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count empty lines left out',
      one: '1 empty line left out',
    );
    return '$_temp0';
  }

  @override
  String labelsTwice(String item) {
    return '$item is there twice';
  }

  @override
  String labelsRepeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines repeat codes above them',
      one: '1 line repeats a code above it',
    );
    return '$_temp0';
  }

  @override
  String get labelsTwiceDetail => 'Keep both, or make one label for it';

  @override
  String get labelsKeepBoth => 'Keep both';

  @override
  String get labelsOneLabel => 'One label';

  @override
  String get labelsCaption => 'Text under each code';

  @override
  String get labelsCaptionDetail => 'The line itself';

  @override
  String labelsItemProblem(String item, String problem) {
    return '“$item”: $problem';
  }

  @override
  String labelsRowProblem(int row, String item, String problem) {
    return 'Row $row, “$item”: $problem';
  }

  @override
  String labelsNotFit(String format) {
    return 'it does not fit $format';
  }

  @override
  String labelsLikeIt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more like it',
      one: '1 more like it',
    );
    return '$_temp0';
  }

  @override
  String labelsLeaveOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Leave out $count codes',
      one: 'Leave out 1 code',
    );
    return '$_temp0';
  }

  @override
  String get labelsUseCode128 => 'Use Code 128';

  @override
  String get labelsCsvPick => 'Choose a CSV file';

  @override
  String get labelsCsvPickDetail => 'Excel, Numbers and Google Sheets save one';

  @override
  String get labelsCsvEmpty => 'This file has no rows';

  @override
  String labelsRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows',
      one: '1 row',
    );
    return '$_temp0';
  }

  @override
  String labelsSeparatedBy(String separator) {
    return 'separated by $separator';
  }

  @override
  String get labelsReplace => 'Replace';

  @override
  String get labelsColumn => 'Column with the codes';

  @override
  String get labelsHeaderRow => 'Header row';

  @override
  String get labelsSheet => 'Label sheet';

  @override
  String get labelsNoCodes =>
      'There are no codes for the sheet yet: make them in Many codes.';

  @override
  String get labelsChange => 'Change';

  @override
  String labelsChangePaper(String name) {
    return 'Paper: $name. Change';
  }

  @override
  String get labelsAuto => 'Auto';

  @override
  String get labelsStartAt => 'Start at label';

  @override
  String get labelsStartAtDetail => 'Skips labels already used on this sheet';

  @override
  String get labelsOrder => 'Order';

  @override
  String get labelsOrderRows => 'Rows';

  @override
  String get labelsOrderColumns => 'Columns';

  @override
  String get labelsActualSize =>
      'Print at 100 % (actual size), not “Fit to page”, or the codes miss the labels.';

  @override
  String labelsPdfPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'PDF · $count pages',
      one: 'PDF · 1 page',
    );
    return '$_temp0';
  }

  @override
  String labelsMaking(int percent) {
    return 'Making… $percent %';
  }

  @override
  String get labelsItemFailed =>
      'A code could not be made: check the codes in Many codes';

  @override
  String get labelsNoRoom => 'The labels leave no room for a code';

  @override
  String get labelsPreviousPage => 'Previous page';

  @override
  String get labelsNextPage => 'Next page';

  @override
  String labelsPageOf(int page, int pages) {
    return 'Page $page of $pages';
  }

  @override
  String labelsPerSheet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count labels',
      one: '1 label',
    );
    return '$_temp0';
  }

  @override
  String get labelsMm => 'mm';

  @override
  String get labelsPaper => 'Paper';

  @override
  String get labelsPaperSearch => 'Number on the box: L7160, 5160, 4360';

  @override
  String get labelsClearSearch => 'Clear the search';

  @override
  String get labelsFilterAll => 'All';

  @override
  String get labelsFilterMine => 'Mine';

  @override
  String get labelsPaperSize => 'Paper size';

  @override
  String get labelsUsedBefore => 'Used before';

  @override
  String labelsSheets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kinds',
      one: '1 kind',
    );
    return '$_temp0';
  }

  @override
  String labelsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count found',
      one: '1 found',
      zero: 'Nothing found',
    );
    return '$_temp0';
  }

  @override
  String get labelsNoPaper =>
      'No paper here. Search by the number on the box, or add your own below.';

  @override
  String labelsAlso(String numbers) {
    return 'Also $numbers';
  }

  @override
  String get labelsOwnPaper => 'My own paper';

  @override
  String get labelsOwnPaperDetail => 'Columns, rows, label size and margins';

  @override
  String get labelsOwnPaperName => 'My labels';

  @override
  String get labelsPaperName => 'Name';

  @override
  String get labelsPage => 'Page';

  @override
  String get labelsAcross => 'Across';

  @override
  String get labelsDown => 'Down';

  @override
  String get labelsLabelWidth => 'Label width';

  @override
  String get labelsLabelHeight => 'Label height';

  @override
  String get labelsTopMargin => 'Top margin';

  @override
  String get labelsLeftMargin => 'Left margin';

  @override
  String get labelsGapAcross => 'Gap across';

  @override
  String get labelsGapDown => 'Gap down';

  @override
  String get labelsFillIn => 'Fill in every size';

  @override
  String labelsFits(String page, String used, String size) {
    return 'Fits $page: $used of $size';
  }

  @override
  String labelsTooBig(String page, String used, String size) {
    return 'Too big for $page: $used of $size';
  }

  @override
  String get labelsSavePaper => 'Save paper';

  @override
  String get actionNoAppCopied => 'No app here opens it, so it is copied';

  @override
  String get actionOtpKeyCopied =>
      'No authenticator app here: the setup key is copied';

  @override
  String get actionDirections => 'Directions';

  @override
  String get actionAddEsim => 'Add eSIM';

  @override
  String get actionEsimPaste =>
      'The activation code is copied: in the eSIM screen, choose to enter a code and paste it';

  @override
  String get actionWifiSaved => 'Saved';

  @override
  String actionWifiSavedTo(String network) {
    return '$network is saved: allow it in the notification and the phone joins it';
  }

  @override
  String get actionSavedToPhotos => 'Saved to Photos';

  @override
  String get actionPhotosDenied =>
      'The app may not add to Photos: allow it in Settings';

  @override
  String entryCallerTitle(String app) {
    return 'Scan for $app';
  }

  @override
  String get entryCallerTitleAny => 'Scan for another app';

  @override
  String get linkOnlineCheck => 'Check';

  @override
  String get linkOnlineAskUnshortenTitle => 'Follow short links?';

  @override
  String linkOnlineAskUnshortenBody(String host) {
    return 'ZXScanner asks $host where the link leads, without opening the page. $host sees the link. You can turn it off in Settings › Online features.';
  }

  @override
  String get linkOnlineAskSafeTitle => 'Check links with Google?';

  @override
  String get linkOnlineAskSafeBody =>
      'ZXScanner sends the address to Google Safe Browsing before you open it. You can turn it off in Settings › Online features.';

  @override
  String get linkOnlineAsking => 'Asking…';

  @override
  String get linkOnlineUnreachable => 'Could not ask now';

  @override
  String linkOnlineLeadsTo(String host) {
    return 'Leads to $host';
  }

  @override
  String get linkOnlineNotShort => 'It leads nowhere else';

  @override
  String get linkOnlineSafeClean => 'Not on Google\'s lists of dangerous sites';

  @override
  String get linkOnlineSafeListed => 'Google lists it as dangerous';

  @override
  String get linkOnlineSafeNoKey => 'Not set up in this build';

  @override
  String get linkOnlineMalware => 'malware';

  @override
  String get linkOnlinePhishing => 'phishing';

  @override
  String get linkOnlineUnwanted => 'unwanted software';

  @override
  String get linkOnlineHarmful => 'harmful apps';

  @override
  String get transferTitle => 'Export and import';

  @override
  String get transferExport => 'Export';

  @override
  String get transferImport => 'Import';

  @override
  String get transferMode => 'Export or import';

  @override
  String get transferWhich => 'Which codes';

  @override
  String get transferAll => 'All of History';

  @override
  String get transferShown => 'What is shown now';

  @override
  String get transferSelected => 'The selected ones';

  @override
  String get transferBatch => 'This batch';

  @override
  String transferCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes',
      one: '1 code',
      zero: 'no codes',
    );
    return '$_temp0';
  }

  @override
  String get transferNoFilter => 'No filters on';

  @override
  String transferSearched(String text) {
    return '“$text”';
  }

  @override
  String get transferFormat => 'Format';

  @override
  String get transferCsvDetail => 'For any spreadsheet';

  @override
  String get transferExcelDetail => 'A table for Excel and Numbers';

  @override
  String get transferJsonDetail => 'For developers';

  @override
  String get transferBackup => 'Backup';

  @override
  String get transferBackupDetail => 'Everything, for another device';

  @override
  String get transferPdfDetail => 'A list to print, with the codes';

  @override
  String get transferInclude => 'Include';

  @override
  String get transferPictures => 'Pictures of the codes';

  @override
  String get transferPicturesNone => 'History keeps no pictures yet';

  @override
  String get transferNotes => 'Notes, folders and tags';

  @override
  String get transferPlaces => 'Places';

  @override
  String get transferPlacesDetail => 'Only codes saved with a place';

  @override
  String get transferBackupHolds =>
      'A backup holds everything: codes, notes, folders, tags, places, My codes and styles.';

  @override
  String transferExportButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Export $count codes',
      one: 'Export 1 code',
      zero: 'Nothing to export',
    );
    return '$_temp0';
  }

  @override
  String get transferExportFoot =>
      'The file is made on this device; you choose where it goes.';

  @override
  String get transferMaking => 'Making the file…';

  @override
  String get transferSaved => 'The file is saved';

  @override
  String get transferFailed => 'The file could not be made';

  @override
  String get transferChoose => 'Choose a file';

  @override
  String get transferDrop => 'Or drop it here on a tablet or a computer';

  @override
  String get transferReads => 'Reads';

  @override
  String get transferReadsBackup => 'A ZXScanner backup';

  @override
  String get transferReadsBackupDetail =>
      'Everything: codes, notes, folders, tags, My codes and styles';

  @override
  String get transferReadsOwn => 'CSV, Excel or JSON from ZXScanner';

  @override
  String get transferReadsOwnDetail => 'Codes, notes and tags';

  @override
  String get transferReadsOther => 'CSV or Excel from another scanner app';

  @override
  String get transferReadsOtherDetail => 'You match its columns once';

  @override
  String get transferSkipNote =>
      'Codes already in History are skipped, so importing the same file twice is safe.';

  @override
  String get transferReading => 'Reading the file…';

  @override
  String get transferUnreadable =>
      'This file can\'t be read. Choose a ZXScanner export, or a CSV or Excel table.';

  @override
  String transferAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes added',
      one: '1 code added',
      zero: 'No new codes',
    );
    return '$_temp0';
  }

  @override
  String transferSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count already in History',
      one: '1 already in History',
      zero: 'nothing skipped',
    );
    return '$_temp0';
  }

  @override
  String get transferOpenHistory => 'Open History';

  @override
  String get transferColumnsTitle => 'Match the columns';

  @override
  String get transferColumnsBody =>
      'Show which column holds what. Files with the same columns are read this way from now on.';

  @override
  String get transferColumnText => 'Text of the code';

  @override
  String get transferColumnDate => 'Date';

  @override
  String get transferColumnNote => 'Note';

  @override
  String get transferColumnNone => 'None';

  @override
  String transferColumn(String name) {
    return 'Column $name';
  }

  @override
  String get transferHeaderRow => 'The first row holds column names';

  @override
  String transferImportButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import $count codes',
      one: 'Import 1 code',
      zero: 'Nothing to import',
    );
    return '$_temp0';
  }

  @override
  String get historyExportSoon => 'Export comes in a later version.';

  @override
  String get trayScanArea => 'Scan an area of the screen';

  @override
  String get trayReadClipboard => 'Read the clipboard';

  @override
  String get trayWebcam => 'Scan with the webcam';

  @override
  String get trayRecent => 'Recent · click to copy';

  @override
  String get trayQuit => 'Quit';

  @override
  String get trayNoKeys =>
      'Ctrl+Alt+S and Ctrl+Alt+V work only in an X11 session';

  @override
  String get lockTitle => 'History is locked';

  @override
  String get lockBody =>
      'Unlock to see your codes. Scanning works without it, and new codes still land here.';

  @override
  String get lockWithFaceId => 'Unlock with Face ID';

  @override
  String get lockWithTouchId => 'Unlock with Touch ID';

  @override
  String get lockWithFingerprint => 'Unlock with fingerprint';

  @override
  String get lockWithFace => 'Unlock with face';

  @override
  String get lockWithHello => 'Unlock with Windows Hello';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get lockUsePasscode => 'Use the device passcode';

  @override
  String get lockUsePassword => 'Use your password';

  @override
  String get lockFailed => 'Not recognised. Try again.';

  @override
  String get lockLockedOut =>
      'Too many tries. Unlock the device, then try again.';

  @override
  String get lockReason => 'Unlock to see your History';

  @override
  String get lockPromptTitle => 'Unlock History';

  @override
  String get lockSection => 'Lock';

  @override
  String get lockHistory => 'Lock History';

  @override
  String get lockDetailFaceId => 'With Face ID. Scanning works without it';

  @override
  String get lockDetailTouchId => 'With Touch ID. Scanning works without it';

  @override
  String get lockDetailFingerprint =>
      'With your fingerprint. Scanning works without it';

  @override
  String get lockDetailFace => 'With your face. Scanning works without it';

  @override
  String get lockDetailBiometrics =>
      'With biometrics or the passcode. Scanning works without it';

  @override
  String get lockDetailHello => 'With Windows Hello. Scanning works without it';

  @override
  String get lockDetailPasscode =>
      'With the device passcode. Scanning works without it';

  @override
  String get lockUnavailableSystem => 'Not available on this system';

  @override
  String get lockUnavailableDevice =>
      'Set a screen lock on this device to use it';

  @override
  String get lockAfter => 'Lock after';

  @override
  String get lockAfterImmediately => 'Immediately';

  @override
  String lockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '$count minute',
    );
    return '$_temp0';
  }

  @override
  String get lockAfterHour => '1 hour';

  @override
  String get lockLocked => 'Locked';

  @override
  String get lockUnlocked => 'Unlocked';

  @override
  String get settingsSync => 'Sync';

  @override
  String get settingsSyncOff => 'Off';

  @override
  String get syncHeadline => 'Keep History on all your devices';

  @override
  String get syncIntro =>
      'Codes, notes, folders and tags go to your own cloud storage. They pass through no server of ours.';

  @override
  String get syncWhere => 'Where';

  @override
  String get syncICloud => 'iCloud';

  @override
  String get syncICloudDetail => 'iPhone, iPad and Mac';

  @override
  String get syncDrive => 'Google Drive';

  @override
  String get syncDriveDetail => 'Any device, the web too';

  @override
  String get syncNotSetUp => 'Not set up in this build';

  @override
  String get syncWhatDrive =>
      'Your codes with their notes, folders and tags, your styles, My codes and check-ins go to a hidden folder of your Google Drive that only ZXScanner can open. Settings stay on this device.';

  @override
  String get syncWhatICloud =>
      'Your codes with their notes, folders and tags, your styles, My codes and check-ins go to ZXScanner\'s own space in your iCloud. Settings stay on this device.';

  @override
  String get syncTurnOn => 'Turn on sync';

  @override
  String get syncTurnOff => 'Turn off sync';

  @override
  String syncLast(String when) {
    return 'Last sync: $when';
  }

  @override
  String get syncNever => 'Not synced yet';

  @override
  String get syncRunning => 'Syncing…';

  @override
  String get syncNow => 'Sync now';

  @override
  String syncCodesIn(int count, String place) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes',
      one: '1 code',
    );
    return '$_temp0 in $place';
  }

  @override
  String get syncJustNow => 'just now';

  @override
  String syncMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String get syncAccount => 'Account';

  @override
  String get syncGoogleAccount => 'Google account';

  @override
  String get syncSignIn => 'Sign in';

  @override
  String get syncSignOut => 'Sign out';

  @override
  String get syncTryAgain => 'Try again';

  @override
  String get syncDevices => 'Devices';

  @override
  String syncThisDevice(String name) {
    return '$name · this device';
  }

  @override
  String get syncDeviceWeb => 'Web browser';

  @override
  String get syncProblemSignedOut => 'Sign in again to sync';

  @override
  String get syncProblemSecretStore =>
      'The system\'s password store could not keep the sign-in: check that it is available and unlocked, then sign in again';

  @override
  String syncProblemOffline(String place) {
    return '$place could not be reached';
  }

  @override
  String syncProblemFull(String place) {
    return '$place is full';
  }

  @override
  String get syncProblemTooNew =>
      'Another device has a newer ZXScanner: update the app to sync';

  @override
  String get syncProblemIncomplete =>
      'Some changes have not arrived yet: sync again later';

  @override
  String get syncProblemFailed => 'Sync did not finish';

  @override
  String get lockHideInSwitcher => 'Hide in the app switcher';

  @override
  String get lockHideInSwitcherDetail =>
      'While the lock is on, the switcher shows the app covered';

  @override
  String get settingsWhatsNew => 'What’s new in 2.0';

  @override
  String get settingsRate => 'Rate ZXScanner';

  @override
  String get settingsTellFriend => 'Tell a friend';

  @override
  String settingsTellFriendText(String link) {
    return 'ZXScanner scans and makes QR codes and barcodes. Free, without ads, accounts or tracking, and open source: $link';
  }

  @override
  String get whatsNewIntro => 'ZXScanner 2.0 is rebuilt from the ground up.';

  @override
  String get whatsNewReads => 'Reads 17 kinds of codes';

  @override
  String get whatsNewReadsDetail =>
      'From the camera, photos, PDFs and the clipboard, one at a time or in batches';

  @override
  String get whatsNewKnows => 'Understands what a code holds';

  @override
  String get whatsNewKnowsDetail =>
      'Links, Wi‑Fi, contacts, events, payments, 2FA, eSIMs and more';

  @override
  String get whatsNewHistory => 'History kept in order';

  @override
  String get whatsNewHistoryDetail =>
      'Search, folders, tags, notes, a lock, export and import';

  @override
  String get whatsNewMakes => 'Makes codes in your style';

  @override
  String get whatsNewMakesDetail =>
      'More than 20 kinds of codes, with print and labels';

  @override
  String get whatsNewWidgets => 'Widgets, shortcuts and sync';

  @override
  String get whatsNewWidgetsDetail =>
      'Sync through your own Google Drive or iCloud, only if you turn it on';

  @override
  String get whatsNewFree => 'Still free';

  @override
  String get whatsNewFreeDetail => 'No ads, no account and no tracking';

  @override
  String get scanCameraRegion => 'Camera';

  @override
  String get scanCameraAskTitle => 'Let ZXScanner use the camera';

  @override
  String get scanCameraAskBody =>
      'Codes are read on this device. The camera picture is not recorded or sent.';

  @override
  String get scanCameraAllow => 'Allow camera';

  @override
  String get scanOrReadFrom => 'Or read a code from';

  @override
  String get scanPhotoOrFile => 'Photo or file';

  @override
  String get menuMyCodes => 'My Codes';

  @override
  String fileTooLarge(String file, int size) {
    return '$file is larger than $size MB, the most ZXScanner reads.';
  }

  @override
  String get settingsMenuBar => 'Menu bar';

  @override
  String get settingsTray => 'Tray';

  @override
  String get settingsMenuBarIcon => 'Icon in the menu bar';

  @override
  String get settingsTrayIcon => 'Icon in the tray';

  @override
  String get settingsMenuBarIconDetail =>
      'Scan an area or the clipboard from it';

  @override
  String get settingsOpenAtLogin => 'Open at login';

  @override
  String get settingsOpenAtLoginMenuBar => 'Starts quietly in the menu bar';

  @override
  String get settingsOpenAtLoginTray => 'Starts quietly in the tray';

  @override
  String get settingsOpenAtLoginWindow => 'Opens its window when you log in';

  @override
  String get settingsOpenAtLoginApproval =>
      'Allow it in System Settings › Login Items';

  @override
  String get settingsOpenAtLoginSystem =>
      'Turn it on in Settings › Apps › Startup';

  @override
  String createEccAutoChose(String level) {
    return 'Auto picked $level: recommended';
  }

  @override
  String createEccAutoChoseLogo(String level) {
    return 'Auto picked $level: what the logo needs';
  }

  @override
  String get createEcc => 'Error correction';

  @override
  String createEccAuto(String level) {
    return 'Auto · $level';
  }

  @override
  String createEccRestores(int percent) {
    return 'Restores $percent % of the code';
  }

  @override
  String get createEccTooLittle => 'Too little for this logo';

  @override
  String get createEccDetail =>
      'More reads when scratched or under a logo; less keeps the code sparse';

  @override
  String createEccTooLow(String chosen, String level) {
    return '$chosen is too little for this logo: $level is used';
  }

  @override
  String createEccFixed(String level) {
    return '$level, as the payment standard asks';
  }

  @override
  String get createEccAutoPlain => 'Auto';
}
