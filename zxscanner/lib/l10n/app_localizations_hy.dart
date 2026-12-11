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
  String get historySearchHint => 'Որոնել կոդեր, նշումներ և պիտակներ';

  @override
  String get historyClearSearch => 'Մաքրել որոնումը';

  @override
  String get historyCancel => 'Չեղարկել';

  @override
  String get historySelect => 'Ընտրել';

  @override
  String get historySelectAll => 'Ընտրել բոլորը';

  @override
  String get historyDone => 'Պատրաստ է';

  @override
  String historySelected(int count) {
    return 'Ընտրված է՝ $count';
  }

  @override
  String get historyClearSelection => 'Չեղարկել ընտրությունը';

  @override
  String get historyToday => 'Այսօր';

  @override
  String get historyYesterday => 'Երեկ';

  @override
  String get historyFolders => 'Թղթապանակներ';

  @override
  String get historyFavourites => 'Ընտրյալներ';

  @override
  String get historyLinks => 'Հղումներ';

  @override
  String get historyWifi => 'Wi‑Fi';

  @override
  String get historyProducts => 'Ապրանքներ';

  @override
  String get historyCreated => 'Ստեղծված';

  @override
  String get historyAll => 'Բոլորը';

  @override
  String get historyFilters => 'Զտիչներ';

  @override
  String historyFiltersOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'միացված է $count',
      one: 'միացված է $count',
      zero: 'ոչ մեկը միացված չէ',
    );
    return '$_temp0';
  }

  @override
  String historyRepeats(int count) {
    return 'Սկանավորվել է $count անգամ';
  }

  @override
  String get historyFavourite => 'Ընտրյալ';

  @override
  String get historyKind => 'Տեսակ';

  @override
  String get historyMoreKinds => 'Այլ տեսակներ';

  @override
  String get historySource => 'Աղբյուր';

  @override
  String get historySourceAny => 'Ցանկացած';

  @override
  String get historySourceCamera => 'Տեսախցիկ';

  @override
  String get historySourceFile => 'Ֆայլ';

  @override
  String get historyWhen => 'Երբ';

  @override
  String get historyAnyTime => 'Ցանկացած ժամանակ';

  @override
  String get historyLast7Days => 'Վերջին 7 օրը';

  @override
  String get historyLast30Days => 'Վերջին 30 օրը';

  @override
  String get historyFolder => 'Թղթապանակ';

  @override
  String get historyAnyFolder => 'Ցանկացած թղթապանակ';

  @override
  String get historyNoFolder => 'Առանց թղթապանակի';

  @override
  String get historyFavouritesOnly => 'Միայն ընտրյալները';

  @override
  String get historyWithNote => 'Նշումով';

  @override
  String get historyReset => 'Զրոյացնել';

  @override
  String historyShowCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ցույց տալ $count կոդ',
      one: 'Ցույց տալ $count կոդ',
      zero: 'Կոդեր չկան',
    );
    return '$_temp0';
  }

  @override
  String get historyExport => 'Արտահանել';

  @override
  String get historyExportSoon =>
      'Արտահանումը կհայտնվի հաջորդ տարբերակներից մեկում։';

  @override
  String get historyMove => 'Տեղափոխել';

  @override
  String get historyTag => 'Պիտակ';

  @override
  String get historyDelete => 'Ջնջել';

  @override
  String historyDeleted(String title) {
    return '$title-ը ջնջված է';
  }

  @override
  String historyDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ջնջված է $count կոդ',
      one: 'Ջնջված է $count կոդ',
    );
    return '$_temp0';
  }

  @override
  String get historyUndo => 'Հետարկել';

  @override
  String get historyAddFavourite => 'Ավելացնել ընտրյալներին';

  @override
  String get historyRemoveFavourite => 'Հեռացնել ընտրյալներից';

  @override
  String historyMovedTo(String folder) {
    return 'Տեղափոխված է «$folder»';
  }

  @override
  String get historyMovedOut => 'Հանված է թղթապանակից';

  @override
  String historyTagged(String tag) {
    return 'Ավելացվել է #$tag պիտակը';
  }

  @override
  String get historyEmptyTitle => 'Դեռ դատարկ է';

  @override
  String get historyEmptyBody =>
      'Այստեղ կհայտնվեն ձեր սկանավորած կամ ստեղծած կոդերը՝ նորերը վերևում։ Դրանք մնում են այս սարքում։';

  @override
  String get historyScanCode => 'Սկանավորել կոդ';

  @override
  String get historyCreateOne => 'Ստեղծել';

  @override
  String historyNoMatch(String query) {
    return '«$query» հարցմամբ կոդեր չկան';
  }

  @override
  String get historyNoMatchFilters => 'Այս զտիչներին համապատասխան կոդեր չկան';

  @override
  String get historyNoMatchBody =>
      'Որոնումը կատարվում է կոդերում, նշումներում և պիտակներում։';

  @override
  String historyFiltersAreOn(int count, String filters) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Միացված է $count զտիչ՝ $filters։',
      one: 'Միացված է $count զտիչ՝ $filters։',
    );
    return '$_temp0';
  }

  @override
  String get historyClearFilters => 'Մաքրել զտիչները';

  @override
  String get historyFoldersAndTags => 'Թղթապանակներ և պիտակներ';

  @override
  String get historyTags => 'Պիտակներ';

  @override
  String get historyNewFolder => 'Նոր թղթապանակ';

  @override
  String get historyNewTag => 'Նոր պիտակ';

  @override
  String get historyName => 'Անվանում';

  @override
  String get historyCreate => 'Ստեղծել';

  @override
  String get historySave => 'Պահպանել';

  @override
  String get historyRename => 'Վերանվանել';

  @override
  String get historyDeleteFolderDetail =>
      'Դրա կոդերը կմնան Պատմության մեջ՝ առանց թղթապանակի։';

  @override
  String get historyDeleteTagDetail => 'Կոդերը կմնան, կհեռացվի միայն պիտակը։';

  @override
  String get historyFoldersNote =>
      'Կոդը գտնվում է մեկ թղթապանակում և կարող է ունենալ ցանկացած քանակի պիտակ։ Check-in ցուցակը թղթապանակ է, որի կոդերը տոմսերն են։';

  @override
  String get historyNoTags =>
      'Պիտակներ դեռ չկան․ ավելացրեք դրանք կոդին՝ նրա նշման մեջ։';

  @override
  String historyCodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count կոդ',
      one: '$count կոդ',
    );
    return '$_temp0';
  }

  @override
  String get historyNoteTitle => 'Նշում, թղթապանակ և պիտակներ';

  @override
  String get historyNote => 'Նշում';

  @override
  String get historyNoteHint => 'Ավելացրեք նշում';

  @override
  String get historyAddTag => 'Ավելացնել պիտակ';

  @override
  String historyRemoveTag(String tag) {
    return 'Հեռացնել $tag-ը';
  }

  @override
  String get historyKeepPlace => 'Պահել վայրը';

  @override
  String get historyPlaceSaved =>
      'Պահված է, քանի որ Կարգավորումներում «Վայրը» միացված է';

  @override
  String get historyOriginCamera => 'Տեսախցիկ';

  @override
  String get historyOriginImage => 'Պատկեր';

  @override
  String get historyOriginPdf => 'PDF';

  @override
  String get historyOriginScreen => 'Էկրանի հատված';

  @override
  String get historyOriginShared => 'Ուղարկված է հավելվածին';

  @override
  String get historyOriginCreated => 'Ստեղծված';

  @override
  String get historyOriginImported => 'Ներմուծված';

  @override
  String historyDayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get historyCode => 'Կոդ';

  @override
  String get historyFormat => 'Ձևաչափ';

  @override
  String get historyActions => 'Գործողություններ';

  @override
  String get historyMoveTo => 'Տեղափոխել';

  @override
  String get historyTagWith => 'Ավելացնել պիտակ';

  @override
  String get historySwipeHint =>
      'Սահեցրեք ձախ՝ ջնջելու, աջ՝ ընտրյալներին ավելացնելու համար';
}
