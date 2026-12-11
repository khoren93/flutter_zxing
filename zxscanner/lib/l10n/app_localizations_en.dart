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
}
