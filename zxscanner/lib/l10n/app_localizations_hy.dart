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
  String get settingsCodesToRead => 'Ինչ կոդեր կարդալ';

  @override
  String settingsCodesAll(int count) {
    return 'Բոլոր $count-ը';
  }

  @override
  String settingsCodesSome(int count, int total) {
    return '$count-ը $total-ից';
  }

  @override
  String get settingsTheme => 'Թեմա';

  @override
  String get settingsThemeSystem => 'Համակարգային';

  @override
  String get settingsThemeLight => 'Բաց';

  @override
  String get settingsThemeDark => 'Մուգ';

  @override
  String get settingsAccent => 'Շեշտագույն';

  @override
  String get settingsAccentMint => 'Անանուխ';

  @override
  String get settingsAccentBlue => 'Կապույտ';

  @override
  String get settingsAccentViolet => 'Մանուշակագույն';

  @override
  String get settingsAccentCoral => 'Մարջանագույն';

  @override
  String get settingsAccentPink => 'Վարդագույն';

  @override
  String get settingsPrivacyData => 'Գաղտնիություն և տվյալներ';

  @override
  String get settingsOnline => 'Առցանց գործառույթներ';

  @override
  String get settingsOnlineAllOff => 'Բոլորն անջատված են';

  @override
  String settingsOnlineSomeOn(int count) {
    return 'Միացված է՝ $count';
  }

  @override
  String get settingsPrivacy => 'Գաղտնիություն';

  @override
  String get settingsAboutApp => 'Հավելվածի մասին';

  @override
  String settingsAboutVersionLine(String version) {
    return '$version · անվճար և բաց կոդով';
  }

  @override
  String get settingsMadeWith => 'Ստեղծված է flutter_zxing-ով';

  @override
  String get settingsMadeWithDetail =>
      'Բաց կոդով փաթեթ, որը կարդում և ստեղծում է կոդերը';

  @override
  String get settingsFormatsWhich => 'Որ կոդերը';

  @override
  String get settingsFormatsAll => 'Բոլորը';

  @override
  String get settingsFormatsOnly => 'Միայն սրանք';

  @override
  String get settingsFormats2d => '2D կոդեր';

  @override
  String get settingsFormats1d => 'Գծիկավոր կոդեր';

  @override
  String get settingsFormatsAlso => 'Նաև';

  @override
  String get settingsFormatsInverted => 'Բաց կոդեր մուգ ֆոնի վրա';

  @override
  String get settingsFormatsInvertedDetail =>
      'Կարդում է հակառակ գույներով տպված կոդերը';

  @override
  String get settingsFormatsMirrored => 'Հայելային կոդեր';

  @override
  String get settingsFormatsMirroredDetail => 'Ապակու միջով կամ հայելում';

  @override
  String get settingsFormatsNote =>
      'Ավելի քիչ տեսակները կարդացվում են մի փոքր ավելի արագ և ավելի քիչ սխալ են տալիս տպագիր տեքստից։ Լուսանկարներն ու ֆայլերը միշտ ստուգվում են բոլոր տեսակներով։';

  @override
  String get settingsOnlineHeadline => 'Անջատված են, մինչև դուք չմիացնեք';

  @override
  String get settingsOnlineIntro =>
      'Եթե գործառույթն անջատված է, արդյունքի էջում կա կոճակ, որը կհարցնի մեկ անգամ։ ZXScanner-ը սեփական սերվերներ չունի։';

  @override
  String get settingsOnlineLinks => 'Հղումներ';

  @override
  String get settingsOnlineSafeBrowsing => 'Ստուգել Safe Browsing-ով';

  @override
  String get settingsOnlineSafeBrowsingDetail =>
      'Ուղարկում է հղումը Google-ին՝ նախքան այն բացելը';

  @override
  String get settingsOnlineShortLinks =>
      'Ցույց տալ, թե ուր են տանում կարճ հղումները';

  @override
  String get settingsOnlineShortLinksDetail =>
      'Հետևում է bit.ly և նմանատիպ հղումներին՝ առանց դրանք բացելու';

  @override
  String get settingsOnlineFacts => 'Տեղեկություններ ըստ համարի';

  @override
  String get settingsOnlineProducts => 'Ապրանքներ';

  @override
  String get settingsOnlineProductsDetail =>
      'Open Food Facts, ըստ գծիկավոր կոդի';

  @override
  String get settingsOnlineBooks => 'Գրքեր';

  @override
  String get settingsOnlineBooksDetail => 'Open Library, ըստ ISBN-ի';

  @override
  String get settingsOnlineVehicles => 'Մեքենաներ';

  @override
  String get settingsOnlineVehiclesDetail => 'NHTSA vPIC, ըստ VIN-ի';

  @override
  String get settingsOnlineFoot =>
      'Սկանավորմանը, Պատմությանը և Ստեղծմանը ինտերնետ պետք չէ։';

  @override
  String get settingsPrivacyKeeps => 'Ինչ է պահում Պատմությունը';

  @override
  String get settingsKeep => 'Պահել կոդերը';

  @override
  String get settingsKeepDetail =>
      'Ավելի հինները ջնջվում են, ընտրյալներն ու Իմ կոդերը մնում են';

  @override
  String get settingsKeepForever => 'Միշտ';

  @override
  String get settingsKeepYear => '1 տարի';

  @override
  String get settingsKeepMonths3 => '3 ամիս';

  @override
  String get settingsKeepMonth => '1 ամիս';

  @override
  String get settingsKeepWeek => '1 շաբաթ';

  @override
  String get settingsImages => 'Կոդերի նկարները';

  @override
  String get settingsPlace => 'Պահպանել վայրը';

  @override
  String get settingsPlaceDetail =>
      'Տեղադրությունը հարցնում է միայն միացված լինելու դեպքում';

  @override
  String get settingsClear => 'Մաքրել պատմությունը';

  @override
  String get settingsClearTitle => 'Մաքրե՞լ պատմությունը';

  @override
  String get settingsClearBody =>
      'Բոլոր սկանավորված և ստեղծված կոդերը կջնջվեն այս սարքի Պատմությունից։';

  @override
  String get settingsClearConfirm => 'Մաքրել';

  @override
  String get settingsCancel => 'Չեղարկել';

  @override
  String get settingsCleared => 'Պատմությունը մաքրված է';

  @override
  String get settingsPrivacyNote =>
      'Առանց հաշիվների, գովազդի և հետևման։ Ոչինչ չի լքում այս սարքը, քանի դեռ չեք միացրել առցանց գործառույթ կամ համաժամեցում։';

  @override
  String get settingsAboutDescription =>
      'Սկանավորեք և ստեղծեք կոդեր։ Անվճար, առանց գովազդի, հաշիվների և հետևման։ Բաց կոդ։';

  @override
  String get settingsMadeWithAbout =>
      'Բաց կոդով Flutter փաթեթ, որը կարդում և ստեղծում է այստեղ յուրաքանչյուր կոդ';

  @override
  String get settingsSourceCode => 'Ելակետային կոդ';

  @override
  String get settingsSourceCodeDetail => 'GitHub';

  @override
  String get settingsLicences => 'Բաց կոդի լիցենզիաներ';

  @override
  String get settingsOnboardingSkip => 'Բաց թողնել';

  @override
  String get settingsOnboardingContinue => 'Շարունակել';

  @override
  String get settingsOnboardingStart => 'Սկսել';

  @override
  String settingsOnboardingStep(int step, int total) {
    return 'Քայլ $step՝ $total-ից';
  }

  @override
  String get settingsOnboardingWelcome => 'Սկանավորեք և ստեղծեք ցանկացած կոդ';

  @override
  String get settingsOnboardingWelcomeBody =>
      'QR, գծիկավոր կոդեր, տոմսեր, վճարումներ և Wi‑Fi։ Անվճար, առանց գովազդի և հաշվի։';

  @override
  String get settingsOnboardingPrivate => 'Ձեր կոդերը ձերն են';

  @override
  String get settingsOnboardingPrivateBody =>
      'Այն, ինչ սկանավորում և ստեղծում եք, մնում է ձեզ մոտ։';

  @override
  String get settingsOnboardingDevice => 'Պատմությունը մնում է այս սարքում';

  @override
  String get settingsOnboardingDeviceDetail =>
      'Համաժամեցում՝ միայն ձեր iCloud-ին կամ Google Drive-ին, եթե ցանկանաք';

  @override
  String get settingsOnboardingOffline => 'Անցանց, քանի դեռ այլ բան չեք ասել';

  @override
  String get settingsOnboardingOfflineDetail =>
      'Յուրաքանչյուր առցանց ստուգում անջատված է, մինչև այն միացնեք';

  @override
  String get settingsOnboardingTracking => 'Ոչինչ չի հետևվում';

  @override
  String get settingsOnboardingTrackingDetail =>
      'Առանց հաշիվների, գովազդի և վերլուծության';

  @override
  String get settingsOnboardingCamera => 'Թույլատրեք տեսախցիկը';

  @override
  String get settingsOnboardingCameraBody =>
      'Միայն կոդեր կարդալու համար։ Ոչինչ չի ձայնագրվում կամ պահվում, եթե դուք չպահեք նկարը կոդի հետ։';

  @override
  String get settingsOnboardingNotNow => 'Ոչ հիմա․ լուսանկարներ և ֆայլեր';
}
