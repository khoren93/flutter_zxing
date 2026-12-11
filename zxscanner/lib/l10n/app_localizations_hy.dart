// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Armenian (`hy`).
class AppLocalizationsHy extends AppLocalizations {
  AppLocalizationsHy([String locale = 'hy']) : super(locale);

  @override
  String get sectionScan => 'Սկան';

  @override
  String get sectionHistory => 'Պատմություն';

  @override
  String get sectionCreate => 'Ստեղծել';

  @override
  String get settings => 'Կարգավորումներ';

  @override
  String get scanDesktopHint =>
      'Քաշեք, տեղադրեք, բացեք ֆայլ, էկրանի հատված կամ վեբ-տեսախցիկ';

  @override
  String get scanDesktopHintNoScreen =>
      'Քաշեք, տեղադրեք, բացեք ֆայլ կամ վեբ-տեսախցիկ';

  @override
  String get scanCamera => 'Տեսախցիկ';

  @override
  String get scanWithWebcam => 'Սկանավորել վեբ-տեսախցիկով';

  @override
  String get webcamTitle => 'Վեբ-տեսախցիկ';

  @override
  String get webcamMirror => 'Հայելի';

  @override
  String get webcamFront => 'Առջևի տեսախցիկ';

  @override
  String get webcamBack => 'Հետևի տեսախցիկ';

  @override
  String webcamNumbered(int number) {
    return 'Տեսախցիկ $number';
  }

  @override
  String get webcamSession => 'Այս սեսիան';

  @override
  String get webcamSessionEmpty =>
      'Մոտեցրեք կոդը տեսախցիկին՝ այն կհայտնվի այստեղ։';

  @override
  String get webcamClear => 'Մաքրել սեսիան';

  @override
  String get webcamAdded => 'Ավելացված է';

  @override
  String get scanMode => 'Ռեժիմ';

  @override
  String get scanModeSingle => 'Սովորական';

  @override
  String get scanModeBatch => 'Փաթեթ';

  @override
  String batchFolder(String date) {
    return 'Փաթեթ, $date';
  }

  @override
  String batchSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count կոդ պահվեց Պատմությունում',
      one: '$count կոդ պահվեց Պատմությունում',
    );
    return '$_temp0';
  }

  @override
  String get back => 'Հետ';

  @override
  String get resultTitle => 'Արդյունք';

  @override
  String get settingsAppearance => 'Արտաքին տեսք';

  @override
  String get settingsLanguage => 'Լեզու';

  @override
  String languageSystem(String language) {
    return 'Ինչպես համակարգում · $language';
  }

  @override
  String get settingsDebug => 'Վրիպազերծում';

  @override
  String get settingsComponents => 'Բաղադրիչներ';

  @override
  String get settingsComponentsDetail =>
      'Բոլոր բաղադրիչները՝ մակետի հետ համեմատելու համար';

  @override
  String get settingsScanning => 'Սկանավորում';

  @override
  String get settingsSound => 'Ձայն';

  @override
  String get settingsVibration => 'Թրթռոց';

  @override
  String get settingsNoVibration => 'Այս սարքը չի թրթռում';

  @override
  String get settingsAfterScan => 'Սկանավորումից հետո';

  @override
  String get afterScanResult => 'Ցույց տալ արդյունքը';

  @override
  String get afterScanOpenLinks => 'Հղումները բացել անմիջապես';

  @override
  String get settingsRepeat => 'Նույն կոդը կրկին';

  @override
  String get settingsCopy => 'Պատճենել յուրաքանչյուր կոդ';

  @override
  String get settingsCopyDetail => 'Կարդալուն պես';

  @override
  String repeatSkip(String duration) {
    return 'Բաց թողնել $duration';
  }

  @override
  String durationSeconds(int count) {
    return '$count վ';
  }

  @override
  String durationMinutes(int count) {
    return '$count ր';
  }

  @override
  String get importReadFrom => 'Կարդալ կոդերը';

  @override
  String get importPhotos => 'Լուսանկարներ';

  @override
  String get importPhotosDetail => 'Մեկը կամ մի քանիսը միանգամից';

  @override
  String get importFiles => 'Ֆայլեր';

  @override
  String get importFilesDetail => 'Նկարներ և PDF, բոլոր էջերը';

  @override
  String get importClipboard => 'Սեղմատախտակ';

  @override
  String get importClipboardDetail => 'Պատճենված նկար կամ տեքստ';

  @override
  String get importDropHint =>
      'Պլանշետում և համակարգչում ֆայլերը կարելի է քաշել հավելվածի ցանկացած տեղ։';

  @override
  String get importClipboardEmpty => 'Սեղմատախտակում նկար կամ տեքստ չկա';

  @override
  String get importOpenFiles => 'Բացել ֆայլեր';

  @override
  String get importPaste => 'Տեղադրել';

  @override
  String get importStop => 'Կանգնեցնել';

  @override
  String get importFoundSoFar => 'Գտնվել է';

  @override
  String get importCopyAll => 'Պատճենել բոլորը';

  @override
  String get importShareAll => 'Կիսվել բոլորով';

  @override
  String get importCopied => 'Պատճենված է';

  @override
  String get importSaved => 'Պահված է Պատմության մեջ։';

  @override
  String get importColCode => 'Կոդ';

  @override
  String get importColKind => 'Տեսակ';

  @override
  String get importColFormat => 'Ձևաչափ';

  @override
  String get importColWhere => 'Որտեղ';

  @override
  String get importStopped => 'Կանգնեցված է․ գտնված կոդերը պահված են։';

  @override
  String get importAllPages => 'Բոլոր էջերը';

  @override
  String get importWithCodes => 'Կոդերով';

  @override
  String get importNoCodePhoto => 'Այս լուսանկարում կոդ չի գտնվել';

  @override
  String get importNoCodePhotoWhy =>
      'Եթե այն կա, կարող է լինել շատ փոքր, աղոտ կամ կտրված։';

  @override
  String get importNoCodes => 'Կոդեր չեն գտնվել';

  @override
  String get importTipSharper => 'Ավելի հստակ';

  @override
  String get importTipSharperDetail =>
      'Պահեք անշարժ կամ հպեք կոդին նախքան լուսանկարելը';

  @override
  String get importTipCloser => 'Ավելի մոտ';

  @override
  String get importTipCloserDetail =>
      'Կոդը պետք է զբաղեցնի լուսանկարի մոտ մեկ երրորդը';

  @override
  String get importTipLight => 'Հավասար լույս';

  @override
  String get importTipLightDetail => 'Առանց փայլի փայլուն թղթի և էկրանների վրա';

  @override
  String get importAnotherPhoto => 'Այլ լուսանկար';

  @override
  String get importOtherFiles => 'Այլ ֆայլեր';

  @override
  String get importPassword => 'Գաղտնաբառ';

  @override
  String get importPasswordBody =>
      'Մուտքագրեք այն՝ կոդերը կարդալու համար։ Այն օգտագործվում է մեկ անգամ և չի պահվում։';

  @override
  String get importPasswordWrong => 'Սխալ գաղտնաբառ։ Փորձեք կրկին։';

  @override
  String get importOpen => 'Բացել';

  @override
  String get importSkipFile => 'Բաց թողնել ֆայլը';

  @override
  String get importDropRelease => 'Բաց թողեք՝ ֆայլերը կարդալու համար';

  @override
  String importReading(String file) {
    return 'Կարդում եմ $file';
  }

  @override
  String importReadingPage(int page, int count) {
    return 'Էջ $page՝ $count-ից';
  }

  @override
  String importAbout(String duration) {
    return 'Մոտ $duration';
  }

  @override
  String importSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Առայժմ $count կոդ',
      one: 'Առայժմ $count կոդ',
      zero: 'Դեռ կոդեր չկան',
    );
    return '$_temp0';
  }

  @override
  String importCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count կոդ',
      one: '$count կոդ',
    );
    return '$_temp0';
  }

  @override
  String importFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ֆայլ',
      one: '$count ֆայլ',
    );
    return '$_temp0';
  }

  @override
  String importPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count էջ',
      one: '$count էջ',
    );
    return '$_temp0';
  }

  @override
  String importCodesOnPages(String codes, String pages) {
    return '$codes $pages-ում';
  }

  @override
  String importCodesInFiles(String codes, String files) {
    return '$codes $files-ում';
  }

  @override
  String importPage(int page) {
    return 'Էջ $page';
  }

  @override
  String importWhere(String file, int page) {
    return '$file · էջ $page';
  }

  @override
  String importShowCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ցույց տալ $count կոդ',
      one: 'Ցույց տալ $count կոդ',
    );
    return '$_temp0';
  }

  @override
  String importSavedFolder(String folder) {
    return 'Պահված է Պատմության մեջ՝ «$folder» թղթապանակում։';
  }

  @override
  String importNoCodesIn(String file) {
    return '$file-ում ոչինչ չի գտնվել։';
  }

  @override
  String importUnreadable(String file) {
    return '$file-ը նկար կամ PDF չէ, որ հավելվածը կարող է կարդալ։';
  }

  @override
  String importLocked(String file) {
    return '$file-ը բաց է թողնված․ այն գաղտնաբառով է։';
  }

  @override
  String importPasswordTitle(String file) {
    return '$file-ը գաղտնաբառով է';
  }

  @override
  String importFolderFiles(String date) {
    return 'Ֆայլեր, $date';
  }

  @override
  String get importPhoto => 'Լուսանկար';

  @override
  String get importCrop => 'Կտրել մինչև կոդը';

  @override
  String get importCropHint =>
      'Քաշեք շրջանակը կոդի վրա, իսկ անկյունը՝ չափը փոխելու համար';

  @override
  String get importCropRead => 'Կարդալ այս հատվածը';

  @override
  String get importCropFrame => 'Կարդալու հատվածը';

  @override
  String get importCropFrameHint =>
      'Սլաքները տեղաշարժում են այն, Shift-ը սլաքներով՝ փոխում չափը';

  @override
  String get importCropNothing => 'Այս հատվածում կոդ չկա';

  @override
  String get importCropNothingDetail =>
      'Տեղափոխեք շրջանակը կոդի վրա և նորից կարդացեք։';

  @override
  String importPart(String file) {
    return '$file · հատված';
  }

  @override
  String get createMyCodes => 'Իմ կոդերը';

  @override
  String get createMyCodesFirstTitle => 'Ձեր Wi‑Fi-ն կամ քարտը՝ մեկ հպումով';

  @override
  String get createMyCodesFirstDetail =>
      'Ցույց տվեք հյուրերին ամբողջ էկրանով կամ գլխավոր էկրանի վիջեթից։';

  @override
  String get createAddCode => 'Ավելացնել կոդ';

  @override
  String get createNewCode => 'Նոր կոդ';

  @override
  String get createAllKinds => 'Բոլոր տեսակները';

  @override
  String get createMadeLately => 'Վերջերս ստեղծված';

  @override
  String get createInHistory => 'Պատմության մեջ';

  @override
  String get createSearchKinds => 'Որոնել տեսակներ և ծառայություններ';

  @override
  String get createClearSearch => 'Մաքրել որոնումը';

  @override
  String get createNoKind => 'Որոնմանը համապատասխան տեսակ չկա';

  @override
  String createMore(int count) {
    return 'ԵՒս $count';
  }

  @override
  String get createReadOnlyKinds =>
      'Նստեցման տալոնները, վարորդական իրավունքները և խելացի տան կոդերը միայն կարդացվում են․ դրանք տրամադրում են ավիաընկերությունները, պետությունը և սարքերի արտադրողները։';

  @override
  String get createGroupEveryday => 'Ամենօրյա';

  @override
  String get createGroupServices => 'Հավելվածներ և ծառայություններ';

  @override
  String get createGroupPayments => 'Վճարումներ';

  @override
  String get createGroupAccounts => 'Հաշիվներ և սարքեր';

  @override
  String get createGroupProducts => 'Ապրանքներ';

  @override
  String get createGroupAnyData => 'Ցանկացած տվյալ';

  @override
  String get createKindLink => 'Հղում';

  @override
  String get createKindText => 'Տեքստ';

  @override
  String get createKindWifi => 'Wi‑Fi';

  @override
  String get createKindContact => 'Կոնտակտ';

  @override
  String get createKindEmail => 'Էլ. փոստ';

  @override
  String get createKindPhone => 'Հեռախոս';

  @override
  String get createKindSms => 'SMS';

  @override
  String get createKindGeo => 'Վայր';

  @override
  String get createKindEvent => 'Իրադարձություն';

  @override
  String get createKindPayment => 'Վճարում';

  @override
  String get createKindSepa => 'SEPA փոխանցում';

  @override
  String get createKindSwiss => 'Շվեյցարական QR հաշիվ';

  @override
  String get createKindUpi => 'UPI';

  @override
  String get createKindPix => 'PIX և EMV';

  @override
  String get createKindSpayd => 'SPAYD';

  @override
  String get createKindGost => 'ԳՕՍՏ';

  @override
  String get createKindOtp => '2FA հաշիվ';

  @override
  String get createKindEsim => 'eSIM';

  @override
  String get createKindCrypto => 'Կրիպտո հասցե';

  @override
  String get createKindWifiDpp => 'Wi‑Fi Easy Connect';

  @override
  String get createKindProduct => 'Ապրանք';

  @override
  String get createKindGs1 => 'GS1 տվյալներով';

  @override
  String get createKindVin => 'VIN';

  @override
  String get createKindAnyFormat => 'Տեքստ ցանկացած ձևաչափով';

  @override
  String get createKindFile => 'Ֆայլից';

  @override
  String get createPreview => 'Նախադիտում';

  @override
  String get createPreviewLabel => 'Կոդը';

  @override
  String get createFormat => 'Ձևաչափ';

  @override
  String get createFillIn => 'Լրացրեք ձևը';

  @override
  String createFieldsToFix(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count դաշտ պետք է ուղղել',
      one: '$count դաշտ պետք է ուղղել',
    );
    return '$_temp0';
  }

  @override
  String get createCodeAppears =>
      'Կոդը կհայտնվի, երբ բոլոր դաշտերը ճիշտ լինեն։';

  @override
  String get createCannotHold => 'Այս ձևաչափը չի տեղավորում տվյալները';

  @override
  String get createCannotHoldDetail => 'Կրճատեք տեքստը կամ ընտրեք այլ ձևաչափ։';

  @override
  String get createSave => 'Պահել';

  @override
  String get createSaveToMine => 'Պահել Իմ կոդերում';

  @override
  String get createSaved => 'Պահված է Պատմության մեջ';

  @override
  String get createAddedToMine => 'Ավելացված է Իմ կոդերում';

  @override
  String createOptional(String label) {
    return '$label (ըստ ցանկության)';
  }

  @override
  String get createShowPassword => 'Ցույց տալ գաղտնաբառը';

  @override
  String get createHidePassword => 'Թաքցնել գաղտնաբառը';

  @override
  String get createMakePassword => 'Ստեղծել ուժեղ գաղտնաբառ';

  @override
  String get createChooseFile => 'Ընտրեք ֆայլ';

  @override
  String get createFileDetail =>
      'Դրա բայթերը կմտնեն կոդի մեջ․ առավելագույնը մի քանի ԿԲ';

  @override
  String createFileBytes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count բայթ',
      one: '$count բայթ',
    );
    return '$_temp0';
  }

  @override
  String get createChoose => 'Ընտրել';

  @override
  String get createReplace => 'Փոխարինել';

  @override
  String get createFieldScheme => 'Համակարգ';

  @override
  String get createProblemEmpty => 'Լրացրեք այս դաշտը';

  @override
  String createProblemTooLong(int limit) {
    return 'Առավելագույնը $limit նիշ';
  }

  @override
  String get createProblemInvalid => 'Ստուգեք արժեքը';

  @override
  String get createProblemChecksum =>
      'Ստուգիչ թվանշանները չեն համընկնում։ Կրկին ստուգեք թվանշանները։';

  @override
  String get createProblemOutOfRange => 'Թույլատրելի սահմաններից դուրս';

  @override
  String get createProblemConflict => 'Չի համատեղվում մեկ այլ դաշտի հետ';

  @override
  String get createProblemUnsupported => 'Չի աջակցվում';

  @override
  String get createProblemNumber => 'Մուտքագրեք թիվ';

  @override
  String get createProblemDate => 'Գրեք այսպես՝ 2027-03-14 18:30';

  @override
  String get createFieldLinkTo => 'Հղում դեպի';

  @override
  String get createLinkWebsite => 'Կայք';

  @override
  String get createLinkService => 'Հավելված կամ ծառայություն';

  @override
  String get createFieldUrl => 'Հասցե';

  @override
  String get createFieldService => 'Ծառայություն';

  @override
  String get createFieldServiceValue => 'Հեռախոս, անուն կամ ID';

  @override
  String get createFieldUsername => 'Օգտանուն';

  @override
  String get createFieldServiceId => 'ID կամ հղում';

  @override
  String get createFieldPlace => 'Վայր կամ հասցե';

  @override
  String get createHelpWhatsAppMessage => 'Զրույցը կբացվի այս տեքստով։';

  @override
  String get createFieldText => 'Տեքստ';

  @override
  String get createFieldNetwork => 'Ցանցի անունը';

  @override
  String get createFieldPassword => 'Գաղտնաբառ';

  @override
  String get createFieldSecurity => 'Պաշտպանություն';

  @override
  String get createSecurityNone => 'Չկա';

  @override
  String get createFieldHidden => 'Թաքնված ցանց';

  @override
  String get createFieldHiddenDetail => 'Անունը չի հեռարձակվում';

  @override
  String get createFieldName => 'Անուն';

  @override
  String get createFieldOrganization => 'Կազմակերպություն';

  @override
  String get createFieldJobTitle => 'Պաշտոն';

  @override
  String get createFieldPhone => 'Հեռախոսահամար';

  @override
  String get createFieldEmail => 'Էլ. փոստ';

  @override
  String get createFieldWebsite => 'Կայք';

  @override
  String get createFieldAddress => 'Հասցե';

  @override
  String get createFieldNote => 'Նշում';

  @override
  String get createFieldCardFormat => 'Քարտի ձևաչափ';

  @override
  String get createFieldEmailTo => 'Ում';

  @override
  String get createFieldSubject => 'Թեմա';

  @override
  String get createFieldMessage => 'Հաղորդագրություն';

  @override
  String get createFieldCallType => 'Զանգ';

  @override
  String get createCallVoice => 'Հեռախոս';

  @override
  String get createCallFaceTimeAudio => 'FaceTime աուդիո';

  @override
  String get createFieldLatitude => 'Լայնություն';

  @override
  String get createFieldLongitude => 'Երկայնություն';

  @override
  String get createFieldPlaceName => 'Վայրի անունը';

  @override
  String get createFieldEventTitle => 'Անվանում';

  @override
  String get createFieldAllDay => 'Ամբողջ օրը';

  @override
  String get createFieldStart => 'Սկիզբ';

  @override
  String get createFieldEnd => 'Ավարտ';

  @override
  String get createHelpDateTime => 'Տարի-ամիս-օր և ժամ կամ միայն օրը';

  @override
  String get createFieldLocation => 'Վայր';

  @override
  String get createFieldDescription => 'Նկարագրություն';

  @override
  String get createFieldPayee => 'Ստացող';

  @override
  String get createFieldAmount => 'Գումար';

  @override
  String get createFieldCreditorReference => 'Կառուցվածքային հղում';

  @override
  String get createHelpReferenceOrText =>
      'RF հղում, կամ թողեք դատարկ և գրեք նպատակը ստորև։';

  @override
  String get createFieldReference => 'Նպատակ';

  @override
  String get createFieldStreet => 'Փողոց';

  @override
  String get createFieldBuilding => 'Շենք';

  @override
  String get createFieldPostalCode => 'Փոստային ինդեքս';

  @override
  String get createFieldTown => 'Քաղաք';

  @override
  String get createFieldCountry => 'Երկրի կոդ';

  @override
  String get createFieldCurrency => 'Արժույթ';

  @override
  String get createFieldUpiId => 'UPI ID';

  @override
  String get createFieldPixKey => 'PIX բանալի';

  @override
  String get createFieldVariableSymbol => 'Փոփոխական նշան';

  @override
  String get createFieldAccount => 'Հաշիվ';

  @override
  String get createFieldBank => 'Բանկ';

  @override
  String get createFieldCorrespondentAccount => 'Թղթակցային հաշիվ';

  @override
  String get createFieldIssuer => 'Ծառայություն';

  @override
  String get createFieldAccountName => 'Հաշիվ';

  @override
  String get createFieldSecret => 'Գաղտնի բանալի';

  @override
  String get createHelpSecret => 'Base32․ A–Z տառեր և 2–7 թվեր';

  @override
  String get createFieldOtpType => 'Տեսակ';

  @override
  String get createOtpTime => 'Ըստ ժամանակի';

  @override
  String get createOtpCounter => 'Ըստ հաշվիչի';

  @override
  String get createFieldDigits => 'Թվանշաններ';

  @override
  String get createFieldPeriod => 'Նոր կոդ ամեն';

  @override
  String get createFieldCounter => 'Հաշվիչ';

  @override
  String get createFieldSmdp => 'SM-DP+ հասցե';

  @override
  String get createFieldMatchingId => 'Ակտիվացման կոդ';

  @override
  String get createFieldConfirmationCode => 'Պահանջում է հաստատման կոդ';

  @override
  String get createFieldPublicKey => 'Բաց բանալի';

  @override
  String get createFieldChannels => 'Կապուղիներ';

  @override
  String get createFieldDeviceInfo => 'Սարքի տվյալներ';

  @override
  String get createFieldNumber => 'Համար';

  @override
  String get createHelpCheckDigit =>
      'Առանց վերջին թվանշանի՝ այն կհաշվարկվի ինքնաշխատ։';

  @override
  String get createFieldExpiry => 'Պիտանելիության ժամկետ (17)';

  @override
  String get createHelpExpiry => 'Տարի, ամիս և օր․ ՏՏԱԱՕՕ';

  @override
  String get createFieldBatch => 'Խմբաքանակ (10)';

  @override
  String get createFieldSerial => 'Սերիական համար (21)';

  @override
  String get createHelpVin => '17 տառ և թվանշան՝ առանց I, O և Q';

  @override
  String get createFieldData => 'Տվյալներ';

  @override
  String get createFieldFile => 'Ֆայլ';

  @override
  String get createStyle => 'Ոճ';

  @override
  String get createClose => 'Փակել';

  @override
  String get createReset => 'Վերակայել';

  @override
  String get createDone => 'Պատրաստ է';

  @override
  String get createCancel => 'Չեղարկել';

  @override
  String get createSaveStyleShort => 'Պահել';

  @override
  String get createStyleShape => 'Ձև';

  @override
  String get createStyleColour => 'Գույն';

  @override
  String get createStyleLogo => 'Լոգո';

  @override
  String get createStyleFrame => 'Շրջանակ';

  @override
  String get createModules => 'Մոդուլներ';

  @override
  String get createEyes => 'Աչքեր';

  @override
  String get createShapeSquare => 'Քառակուսի';

  @override
  String get createShapeRounded => 'Կլորացված';

  @override
  String get createShapeDots => 'Կետեր';

  @override
  String get createShapeCircle => 'Շրջան';

  @override
  String get createQuietZone => 'Լուսանցք';

  @override
  String get createQuietZoneDetail =>
      'Դատարկ եզր, որով տեսախցիկը գտնում է կոդը';

  @override
  String get createCodeColour => 'Կոդի գույնը';

  @override
  String get createSolid => 'Միագույն';

  @override
  String get createGradient => 'Գրադիենտ';

  @override
  String createColourLabel(String colour) {
    return 'Գույն $colour';
  }

  @override
  String get createDirection => 'Ուղղություն';

  @override
  String get createDiagonal => 'Անկյունագծով';

  @override
  String get createAcross => 'Հորիզոնական';

  @override
  String get createDown => 'Ուղղահայաց';

  @override
  String get createBackground => 'Ֆոն';

  @override
  String get createTransparent => 'Թափանցիկ';

  @override
  String createContrastOne(String ratio) {
    return 'Կոնտրաստ $ratio:1։';
  }

  @override
  String createContrastTwo(String light, String dark) {
    return 'Կոնտրաստ՝ $light:1 բաց ծայրում, $dark:1 մուգ ծայրում։';
  }

  @override
  String get createContrastAdvice =>
      'Կոդը պետք է ֆոնից մուգ լինի՝ 3:1 և ավելի, որ ցանկացած տեսախցիկ կարդա այն։';

  @override
  String get createBuiltIn => 'Պատրաստի';

  @override
  String get createNoLogo => 'Առանց լոգոյի';

  @override
  String get createYourImage => 'Ձեր նկարը';

  @override
  String get createLogoSize => 'Չափ';

  @override
  String get createClearBehind => 'Մաքուր տեղ լոգոյի տակ';

  @override
  String get createClearBehindDetail => 'Լոգոն ֆոնի վրա է, ոչ թե մոդուլների';

  @override
  String createLogoNote(String level) {
    return 'Լոգոն ծածկում է կոդի մի մասը, ուստի սխալների ուղղումը բարձրանում է մինչև $level։';
  }

  @override
  String get createAbove => 'Վերևում';

  @override
  String get createBelow => 'Ներքևում';

  @override
  String get createScanMe => 'Սկանավորիր ինձ';

  @override
  String get createTextSize => 'Տեքստի չափը';

  @override
  String get createCard => 'Քարտ';

  @override
  String get createCardDetail => 'Կլորացված քարտ կոդի և տեքստի տակ';

  @override
  String get createCardColour => 'Քարտի գույնը';

  @override
  String get createCorners => 'Անկյուններ';

  @override
  String get createSmall => 'Փոքր';

  @override
  String get createLarge => 'Մեծ';

  @override
  String get createSaveStyle => 'Պահել որպես ոճ';

  @override
  String get createKeepLogo => 'Լոգոյով';

  @override
  String get createKeepText => 'Շրջանակի տեքստով';

  @override
  String get createKeepTextDetail => 'Սովորաբար տեքստը վերաբերում է մեկ կոդի';

  @override
  String get createUseForNew => 'Բոլոր նոր կոդերի համար';

  @override
  String get createUseForNewDetail => 'Նոր կոդերը սկսվում են այս ոճով';

  @override
  String get createSaveStyleButton => 'Պահել ոճը';

  @override
  String get createStyleSaved => 'Ոճը պահված է';

  @override
  String createDeleteStyleTitle(String name) {
    return 'Ջնջե՞լ «$name» ոճը';
  }

  @override
  String get createDeleteStyle => 'Ջնջել';

  @override
  String get createStyleClassic => 'Դասական';

  @override
  String createDeleteStyleNamed(String name) {
    return 'Ջնջել «$name»';
  }

  @override
  String get createExport => 'Արտահանել';

  @override
  String get createCheck => 'Ստուգում';

  @override
  String get createCheckOk => 'Պատրաստ է տպելու';

  @override
  String get createCheckWarn => 'Կարդացվում է, բայց ոչ ամենուր';

  @override
  String get createCheckBad => 'Չի կարդացվում';

  @override
  String get createCheckReads => 'Կարդացվում է';

  @override
  String get createCheckReadsDetail =>
      'flutter_zxing-ը կարդաց այն և ստացավ նույն տվյալները';

  @override
  String get createCheckNotReads => 'Հետ չի կարդացվում';

  @override
  String get createCheckNotReadsDetail =>
      'Փորձեք ավելի պարզ ոճ կամ ավելի մեծ կոնտրաստ';

  @override
  String createCheckLogoTooBig(String hides, String restores) {
    return 'Լոգոն ծածկում է կոդի $hides %-ը, իսկ սխալների ուղղումը վերականգնում է առավելագույնը $restores %';
  }

  @override
  String createCheckContrast(String ratio) {
    return 'Կոնտրաստ $ratio : 1 ամենաբաց կետում';
  }

  @override
  String get createCheckContrastOk =>
      '3 : 1-ից բարձր է, հեռախոսների տեսախցիկները կկարդան այն';

  @override
  String get createCheckContrastLow =>
      '3 : 1-ից ցածր է․ հին հեռախոսները և աղոտ լույսը կարող են չկարդալ';

  @override
  String get createCheckInverted =>
      'Բաց կոդ մուգ ֆոնի վրա․ որոշ սկաներներ այն չեն տեսնում';

  @override
  String createCheckLogo(String hides) {
    return 'Լոգոն ծածկում է կոդի $hides %-ը';
  }

  @override
  String createCheckLogoRestores(String restores) {
    return 'Սխալների ուղղումը վերականգնում է մինչև $restores %';
  }

  @override
  String get createCheckLogoUnknown =>
      'Այս ձևաչափը չի նշում, թե որքան է վերականգնում';

  @override
  String createCheckSize(String cm) {
    return 'Տպվում է $cm սմ լայնությունից';
  }

  @override
  String createCheckSizeDetail(int px) {
    return 'Ձեռքի հեռավորությունից․ $px պքս էկրանին';
  }

  @override
  String createCheckSummary(String ratio, String cm) {
    return 'Կարդացվում է · կոնտրաստ $ratio : 1 · $cm սմ-ից';
  }

  @override
  String get createFixContrast => 'Ավելի մուգ գույներ';

  @override
  String get createFixLogoSmaller => 'Փոքրացնել լոգոն';

  @override
  String get createFixLogoRemove => 'Հեռացնել լոգոն';

  @override
  String get createFixClassic => 'Վերադառնալ դասական ոճին';

  @override
  String get createExportAnyway => 'Արտահանել այնպես, ինչպես կա';

  @override
  String get createExportOff =>
      'Արտահանումն անջատված է, քանի դեռ կոդը չի կարդացվում։';

  @override
  String get createImageSize => 'Չափ';

  @override
  String get createBackgroundAsStyled => 'Ինչպես ոճում';

  @override
  String get createFrameAndText => 'Շրջանակ և տեքստ';

  @override
  String get createFileName => 'Ֆայլի անունը';

  @override
  String get createSvgNote =>
      'Վեկտոր․ հստակ ցանկացած չափով, դիզայներների և տպարանների համար։';

  @override
  String get createPaper => 'Թուղթ';

  @override
  String get createPaperCode => 'Կոդի չափով';

  @override
  String get createCodeSize => 'Կոդի չափը';

  @override
  String createCodeSizeDetail(String cm) {
    return '$cm սմ-ը ամենափոքրն է, որ կարդացվում է';
  }

  @override
  String get createLess => 'Փոքր';

  @override
  String get createMore2 => 'Մեծ';

  @override
  String get createShare => 'Կիսվել';

  @override
  String get createPhotos => 'Լուսանկարներ';

  @override
  String get createFiles => 'Ֆայլեր';

  @override
  String get createCopy => 'Պատճենել';

  @override
  String get createPrint => 'Տպել';

  @override
  String get createFileSaved => 'Ֆայլը պահված է';

  @override
  String get createImageCopied => 'Նկարը պատճենված է';

  @override
  String get createSvgCopied => 'SVG-ն պատճենված է';

  @override
  String get createExportFailed => 'Չհաջողվեց ստեղծել ֆայլը';

  @override
  String get createRemoveFromMine => 'Հեռացնել «Իմ կոդերից»';

  @override
  String get createRemoveFromMineDetail => 'Կոդը կմնա Պատմության մեջ։';

  @override
  String get createMoreActions => 'Ավելին';

  @override
  String createCodeOf(int index, int count) {
    return 'Կոդ $index՝ $count-ից';
  }

  @override
  String get createEdit => 'Խմբագրել';

  @override
  String get createBrightnessUp =>
      'Պայծառությունը բարձրացված է, քանի դեռ սա բաց է';

  @override
  String get createCannotRedraw =>
      'Այս կոդը գաղտնիք չի պահում, ուստի այն չի կարող կրկին նկարվել։';

  @override
  String get createCopyPassword => 'Պատճենել գաղտնաբառը';

  @override
  String get createPasswordCopied => 'Գաղտնաբառը պատճենված է';

  @override
  String get createInTheCode => 'Կոդում';
}
