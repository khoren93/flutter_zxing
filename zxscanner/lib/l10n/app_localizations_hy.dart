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
  String get scanScreenArea => 'Էկրանի հատված';

  @override
  String get scanScreenAreaUnavailable =>
      'Էկրանի հատվածը կարդալու համար տեղադրեք էկրանի նկարահանման ծրագիր՝ grim և slurp, Spectacle, GNOME Screenshot, Flameshot, maim կամ scrot։';

  @override
  String get menuScanArea => 'Սկանավորել էկրանի հատվածը';

  @override
  String get menuReadClipboard => 'Կարդալ սեղմատախտակը';

  @override
  String get menuWebcam => 'Վեբ-տեսախցիկ…';

  @override
  String get menuOpen => 'Բացել ZXScanner-ը';

  @override
  String get menuQuit => 'Փակել ZXScanner-ը';

  @override
  String get menuNothingFound => 'Կոդ չի գտնվել';

  @override
  String get menuNothingFoundBody => 'Ընտրեք կոդը փոքր եզրով և նորից փորձեք։';

  @override
  String get menuNoPicture => 'Սեղմատախտակում նկար չկա։';

  @override
  String menuFound(int count, String copied) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count կոդ պահպանվեց Պատմությունում',
      one: 'Պահպանվեց Պատմությունում',
    );
    String _temp1 = intl.Intl.selectLogic(copied, {
      'true': ' · պատճենվեց',
      'other': '',
    });
    return '$_temp0$_temp1';
  }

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
}
