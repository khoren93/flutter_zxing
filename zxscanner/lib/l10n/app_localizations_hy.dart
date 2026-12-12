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
  String get settingsTone => 'Ազդանշան';

  @override
  String get toneClassic => 'Դասական սկաներ';

  @override
  String get toneSoft => 'Մեղմ';

  @override
  String get toneChirp => 'Բարձրացող';

  @override
  String get toneTwice => 'Կրկնակի';

  @override
  String get toneBlip => 'Կարճ';

  @override
  String get toneBuzz => 'Սխալ';

  @override
  String get settingsVibration => 'Թրթռոց';

  @override
  String get settingsNoVibration => 'Այս սարքը չի թրթռում';

  @override
  String get settingsAfterScan => 'Սկանավորումից հետո';

  @override
  String get afterScanResult => 'Ցույց տալ քարտը';

  @override
  String get afterScanOpenPage => 'Բացել կոդի էջը';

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
  String get resultCopy => 'Պատճենել';

  @override
  String get resultValueHidden => 'թաքցված';

  @override
  String get resultShare => 'Կիսվել';

  @override
  String get resultShowAsCode => 'Ցույց տալ կոդով';

  @override
  String get resultEditCopy => 'Խմբագրել պատճենը';

  @override
  String get resultSearch => 'Որոնել';

  @override
  String get resultSearchWeb => 'Որոնել համացանցում';

  @override
  String get resultOpen => 'Բացել';

  @override
  String resultOpenIn(String service) {
    return 'Բացել $service-ում';
  }

  @override
  String get resultOpenAnyway => 'Միևնույնն է բացել';

  @override
  String get resultOpenFailed => 'Այստեղ բացելու միջոց չկա';

  @override
  String get resultCopyAddress => 'Պատճենել հասցեն';

  @override
  String get resultLinkSafe => 'Թվում է՝ բացելն անվտանգ է';

  @override
  String get resultLinkEncrypted => 'Գաղտնագրված կապ';

  @override
  String get resultLinkHttps => 'Հասցեն սկսվում է https-ով';

  @override
  String get resultLinkEncryptedNotWho =>
      'Գաղտնագրումը ոչինչ չի ասում կայքի տիրոջ մասին';

  @override
  String get resultLinkHttp => 'Բացվում է առանց https-ի';

  @override
  String get resultLinkHttpDetail =>
      'Նույն ցանցում գտնվողները կտեսնեն ձեր մուտքագրածը';

  @override
  String get resultLinkNotEncrypted => 'Գաղտնագրված չէ';

  @override
  String get resultLinkPlainLetters => 'Հասցեում սովորական տառեր են';

  @override
  String get resultLinkPlainLettersDetail =>
      'Չկան տառեր, որոնք միայն նման են ուրիշներին';

  @override
  String get resultLinkOneAlphabet => 'Նմանվող տառեր չկան';

  @override
  String resultLinkOpensAs(String address) {
    return 'Դիտարկիչը այն կբացի որպես $address';
  }

  @override
  String get resultLinkUnshorten => 'Իմանալ, թե ուր է տանում';

  @override
  String resultLinkUnshortenDetail(String host) {
    return 'Հարցնում է $host-ին՝ առանց էջը բացելու';
  }

  @override
  String get resultLinkSafeBrowsing => 'Google Safe Browsing';

  @override
  String get resultLinkSafeBrowsingDetail =>
      'Ստուգված չէ․ հասցեն ուղարկվում է Google-ին';

  @override
  String get resultLinkShort => 'Կարճ հղումը թաքցնում է, թե ուր է տանում';

  @override
  String get resultLinkDeceptive => 'Հասցեն այն չէ, ինչ թվում է';

  @override
  String get resultScriptCyrillic => 'կիրիլյան';

  @override
  String get resultScriptGreek => 'հունական';

  @override
  String get resultScriptArmenian => 'հայկական';

  @override
  String get resultScriptOther => 'օտար';

  @override
  String resultLinkLookalikeLetter(String letter, String script, String latin) {
    return '«$letter»-ը $script տառ է, ոչ թե լատինական «$latin»';
  }

  @override
  String resultLinkMixedLetter(String letter, String script) {
    return '«$letter»-ը $script տառ է լատինականների մեջ';
  }

  @override
  String resultLinkLookalikeWord(String word, String script) {
    return '«$word»-ի ամեն տառ $script է, ոչ թե լատինական';
  }

  @override
  String resultLinkRealAddress(String address) {
    return 'Իրական հասցեն է՝ $address';
  }

  @override
  String resultLinkUserInfo(String host, String name) {
    return 'Կբացվի $host-ը, ոչ թե $name-ը';
  }

  @override
  String get resultLinkUserInfoDetail =>
      'Հասցեում @-ից առաջ գրվածը պարզապես անուն է';

  @override
  String get resultCopyPassword => 'Պատճենել գաղտնաբառը';

  @override
  String get resultCopyNetwork => 'Պատճենել ցանցի անունը';

  @override
  String get resultWifiJoin => 'Միանալ ցանցին';

  @override
  String get resultWifiConnected => 'Միացված է';

  @override
  String resultWifiConnectedTo(String network) {
    return 'Միացված է $network-ին';
  }

  @override
  String resultWifiShareText(String network, String password) {
    return 'Wi‑Fi $network, գաղտնաբառ՝ $password';
  }

  @override
  String get resultWifiJoinFailed =>
      'Չհաջողվեց միանալ։ Պատճենեք գաղտնաբառը և միացեք համակարգի կարգավորումներում։';

  @override
  String get resultWifiWeb =>
      'Դիտարկիչը չի կարող միանալ ցանցին։ Պատճենեք գաղտնաբառը կամ սկանավորեք կոդը հեռախոսի հավելվածով։';

  @override
  String get resultWifiManual =>
      'Միացեք համակարգի Wi‑Fi կարգավորումներում՝ նախ պատճենելով գաղտնաբառը։';

  @override
  String get resultNetwork => 'Ցանց';

  @override
  String get resultPassword => 'Գաղտնաբառ';

  @override
  String get resultSecurity => 'Պաշտպանություն';

  @override
  String get resultHidden => 'Թաքնված';

  @override
  String get resultYes => 'Այո';

  @override
  String get resultNo => 'Ոչ';

  @override
  String get resultAddContact => 'Ավելացնել կոնտակտներում';

  @override
  String get resultCall => 'Զանգել';

  @override
  String get resultMessage => 'Գրել';

  @override
  String get resultContactNote =>
      'Ոչինչ չի ավելացվի, քանի դեռ չեք սեղմել «Ավելացնել»․ քարտը կբացվի Կոնտակտներում՝ վերջին անգամ նայելու համար։';

  @override
  String get resultAddEvent => 'Ավելացնել օրացույցում';

  @override
  String get resultWriteEmail => 'Գրել նամակ';

  @override
  String get resultTo => 'Ում';

  @override
  String get resultSubject => 'Թեմա';

  @override
  String get resultMessageText => 'Հաղորդագրություն';

  @override
  String get resultWriteMessage => 'Գրել հաղորդագրություն';

  @override
  String get resultOpenMaps => 'Բացել քարտեզում';

  @override
  String get resultLatitude => 'Լայնություն';

  @override
  String get resultLongitude => 'Երկայնություն';

  @override
  String get resultAltitude => 'Բարձրություն';

  @override
  String resultMetres(String value) {
    return '$value մ';
  }

  @override
  String get resultQuery => 'Որոնում';

  @override
  String get resultGeoNote => 'Քարտեզը չի բեռնվում, քանի դեռ չեք խնդրել։';

  @override
  String get resultCopyAmount => 'Պատճենել գումարը';

  @override
  String get resultCopyReference => 'Պատճենել հղման համարը';

  @override
  String get resultCorrespondentAccount => 'Թղթակցային հաշիվ';

  @override
  String get resultAmount => 'Գումար';

  @override
  String get resultCurrency => 'Արժույթ';

  @override
  String get resultCopyDetails => 'Պատճենել վավերապայմանները';

  @override
  String get resultPayUpi => 'Վճարել UPI-ով';

  @override
  String get resultCopyPix => 'Պատճենել Pix կոդը';

  @override
  String get resultDue => 'Վճարման ժամկետ';

  @override
  String get resultPaymentNote =>
      'ZXScanner-ը երբեք ինքը չի վճարում։ Այն կարդում է վավերապայմանները և փոխանցում ձեր բանկի հավելվածին։';

  @override
  String get resultPaymentProblems => 'Ստուգեք վավերապայմանները վճարելուց առաջ';

  @override
  String get resultPaymentAddsUp => 'Վավերապայմանները համընկնում են';

  @override
  String get resultIbanRight => 'IBAN-ի ստուգիչ գումարը ճիշտ է';

  @override
  String get resultUpiRight => 'UPI ID-ն ճիշտ է գրված';

  @override
  String get resultAmountRead => 'Գումարը և արժույթը կարդացված են';

  @override
  String resultIssueEmpty(String field) {
    return '«$field» դաշտը բացակայում է';
  }

  @override
  String resultIssueChecksum(String field) {
    return '$field․ ստուգիչ թվերը չեն համընկնում';
  }

  @override
  String resultIssueTooLong(String field) {
    return '$field․ չափազանց երկար է';
  }

  @override
  String resultIssueRange(String field) {
    return '$field․ թույլատրելի սահմաններից դուրս է';
  }

  @override
  String resultIssueConflict(String field) {
    return '$field․ չի համապատասխանում մյուս վավերապայմաններին';
  }

  @override
  String resultIssueInvalid(String field) {
    return '$field․ անվավեր արժեք';
  }

  @override
  String get resultAddAuthenticator => 'Ավելացնել նույնականացուցիչում';

  @override
  String get resultAlgorithm => 'Ալգորիթմ';

  @override
  String resultOtpNote(String who) {
    return 'Սա գաղտնիք է․ Պատմության մեջ պահվում է միայն $who-ն և հաշիվը, երբեք՝ գաղտնիքը։';
  }

  @override
  String get resultOtpNotKept =>
      'Պատմության մեջ պահված է միայն, թե ում համար է կոդը, առանց գաղտնիքի։ Կրկին սկանավորեք կոդը՝ նույնականացուցիչում ավելացնելու համար։';

  @override
  String get resultCopyCode => 'Պատճենել կոդը';

  @override
  String get resultSmdp => 'SM-DP+ հասցե';

  @override
  String get resultActivationCode => 'Ակտիվացման կոդ';

  @override
  String get resultEsimNote =>
      'eSIM ավելացնելու համար բացեք հեռախոսի eSIM կարգավորումները և տեղադրեք կամ սկանավորեք այս կոդը։';

  @override
  String get resultOpenWallet => 'Բացել դրամապանակը';

  @override
  String get resultLabel => 'Պիտակ';

  @override
  String get resultCryptoNote =>
      'Կրկին ստուգեք հասցեն դրամապանակում․ վճարումը հնարավոր չէ չեղարկել։';

  @override
  String get resultDppNote =>
      'Ավելացրեք սարքը համակարգի Wi‑Fi կարգավորումներից․ դրանք իրենք են սկանավորում այս կոդը։';

  @override
  String get resultSmartHomeNote =>
      'Ավելացրեք սարքը խելացի տան հավելվածում․ այն ինքն է սկանավորում այս կոդը։';

  @override
  String get resultCopyBooking => 'Պատճենել ամրագրումը';

  @override
  String get resultFlightStatus => 'Չվերթի կարգավիճակը';

  @override
  String get resultFlight => 'Չվերթ';

  @override
  String get resultLicenseHidden =>
      'Անունը և ծննդյան ամսաթիվը թաքնված են, քանի դեռ չեք խնդրել․ Պատմության մեջ չեն պահվում';

  @override
  String get resultShowAll => 'Ցույց տալ ամբողջը';

  @override
  String get resultName => 'Անուն';

  @override
  String get resultIssued => 'Տրված է';

  @override
  String get resultLicenseNotKept =>
      'Վարորդական իրավունքը երբեք չի պահվում Պատմության մեջ։';

  @override
  String get resultRegion => 'Տարածաշրջան';

  @override
  String get resultCheckDigitUnused =>
      'Չի համընկնում․ Հյուսիսային Ամերիկայից դուրս հաճախ չի օգտագործվում';

  @override
  String get resultCheckDigitWrong => 'Սխալ';

  @override
  String get resultOnlineOff => 'Առցանց տվյալներն անջատված են';

  @override
  String resultOnlineSends(String service) {
    return 'Երբ դրանք միացված են, ուղարկվում է միայն համարը՝ $service-ին։';
  }

  @override
  String get resultPrefix => 'Նախածանց';

  @override
  String get resultPrefixDetail =>
      'Որտեղ է տրվել համարը, ոչ թե որտեղ է արտադրվել';

  @override
  String resultExpiredOn(String date) {
    return 'Ժամկետը լրացել է $date';
  }

  @override
  String get resultExpiredDetail =>
      'Պիտանիության ժամկետն անցել է․ ստուգեք նախքան օգտագործելը։';

  @override
  String get resultCopyFields => 'Պատճենել դաշտերը';

  @override
  String get resultCopyBytes => 'Պատճենել բայթերը';

  @override
  String get resultSaveFile => 'Պահպանել ֆայլը';

  @override
  String get resultAsRead => 'Ինչպես կարդացվել է';

  @override
  String get resultFavouriteAdd => 'Ավելացնել ընտրյալներում';

  @override
  String get resultFavouriteRemove => 'Հեռացնել ընտրյալներից';

  @override
  String get resultScanned => 'Սկանավորված';

  @override
  String get resultCreated => 'Ստեղծված';

  @override
  String get resultOnline => 'Առցանց';

  @override
  String get resultFromCamera => 'Տեսախցիկ';

  @override
  String get resultFromImage => 'Պատկեր';

  @override
  String get resultFromPdf => 'PDF';

  @override
  String get resultFromScreen => 'Էկրանի հատված';

  @override
  String get resultFromShared => 'Ուղարկված հավելվածին';

  @override
  String get resultFromCreated => 'Ստեղծված «Ստեղծում»-ում';

  @override
  String get resultFromImported => 'Արտահանման ֆայլից';

  @override
  String get resultFolder => 'Թղթապանակ';

  @override
  String get resultTags => 'Պիտակներ';

  @override
  String get resultPlace => 'Որտեղ է սկանավորվել';

  @override
  String get resultDetails => 'Տեխնիկական մանրամասներ';

  @override
  String get resultDetailsHint => 'Ձևաչափ, սխալների ուղղում, բայթեր';

  @override
  String get resultMissing => 'Այս կոդն այլևս Պատմության մեջ չէ։';

  @override
  String get resultContent => 'Բովանդակություն';

  @override
  String get resultVersion => 'Տարբերակ';

  @override
  String get resultMask => 'Դիմակ';

  @override
  String get resultMaskDetail =>
      'Մոդուլների վրայի նախշը, 0–7. ամեն ստեղծող ընտրում է իրենը, ուստի նույն տեքստը կարող է տարբեր տեսք ունենալ';

  @override
  String get createMask => 'Դիմակ';

  @override
  String get createMaskAuto => 'Ավտո';

  @override
  String createMaskNumber(int number) {
    return 'Դիմակ $number';
  }

  @override
  String get createMaskDetail =>
      'Մոդուլների վրա դրված նախշը։ Ցանկացած դիմակով կոդը նույն կերպ է կարդացվում';

  @override
  String createMaskAutoChose(int number) {
    return 'Ավտոն ընտրեց $number դիմակը, որով մոդուլներն ամենահավասարաչափ են բաշխված';
  }

  @override
  String get resultEcLevel => 'Սխալների ուղղում';

  @override
  String get resultTurned => 'Պտույտ';

  @override
  String get resultMirrored => 'Հայելային';

  @override
  String get resultInverted => 'Շրջված գույներ';

  @override
  String get resultSequence => 'Բաղադրյալ կոդ';

  @override
  String resultSequencePart(int index, int count) {
    return 'Մաս $index՝ $count-ից';
  }

  @override
  String get resultAimId => 'AIM ID';

  @override
  String get resultAimDetail =>
      'Դրանով սկաներներն ու PLC-ները տարբերում են ձևաչափերը';

  @override
  String get resultRead => 'Կարդացվել է';

  @override
  String get resultDetailsNotKept =>
      'Պատմությունը պահում է միայն այս կոդի ձևաչափը և տեքստը․ տարբերակը և սխալների ուղղումը չեն պահպանվել։';

  @override
  String get resultCopyText => 'Պատճենել տեքստը';

  @override
  String get resultBatchEmpty => 'Այս թղթապանակում կոդեր չկան։';

  @override
  String get resultBatchFoot => 'Հպեք կոդին՝ դրա էջը բացելու համար';

  @override
  String get historyOpenBatch => 'Բացել որպես փաթեթ';

  @override
  String get resultClose => 'Փակել';

  @override
  String resultToday(String time) {
    return 'Այսօր, $time';
  }

  @override
  String resultYesterday(String time) {
    return 'Երեկ, $time';
  }

  @override
  String resultBytes(int count) {
    return 'Բայթեր · $count';
  }

  @override
  String resultExpiresIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Լրանում է $count օրից',
      one: 'Լրանում է վաղը',
      zero: 'Լրանում է այսօր',
    );
    return '$_temp0';
  }

  @override
  String resultCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count կոդ',
      one: '$count կոդ',
    );
    return '$_temp0';
  }

  @override
  String resultScans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count սկանավորում',
      one: '$count սկանավորում',
    );
    return '$_temp0';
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
  String get historyPickDates => 'Ընտրել ամսաթվերը…';

  @override
  String get historyChangeDates => 'Փոխել ամսաթվերը';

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
      'Պահվել է, երբ Կարգավորումներում «Պահպանել վայրը» միացված էր';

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
  String get settingsPrivacy => 'Գաղտնիություն և կողպում';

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
      'Կարդում և ստեղծում է կոդերը zxing-cpp շարժիչով';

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
  String settingsFormatsTotal(int kinds, int formats) {
    String _temp0 = intl.Intl.pluralLogic(
      kinds,
      locale: localeName,
      other: '$kinds տեսակ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      formats,
      locale: localeName,
      other: '$formats ձևաչափ',
    );
    return 'Կարդում է $_temp0, $_temp1';
  }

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
      'Open Food Facts և Open Beauty Facts, ըստ գծիկավոր կոդի';

  @override
  String get settingsOnlineBooks => 'Գրքեր';

  @override
  String get settingsOnlineBooksDetail =>
      'Open Library, ապա Google Books, ըստ ISBN-ի';

  @override
  String get settingsOnlineVehicles => 'Մեքենաներ';

  @override
  String get settingsOnlineVehiclesDetail => 'NHTSA vPIC, ըստ VIN-ի';

  @override
  String get settingsOnlineFoot =>
      'Սկանավորմանը, Պատմությանը և Ստեղծմանը ինտերնետ պետք չէ։';

  @override
  String get settingsOnlinePdf => 'PDF';

  @override
  String get pdfFontTitle => 'Տառատեսակ PDF-ի համար';

  @override
  String pdfFontMissing(int kb) {
    return 'Կիրիլիցա և հայերեն տառեր PDF-ում։ Մոտ $kb ԿԲ khoren.dev-ից';
  }

  @override
  String pdfFontSaved(int kb) {
    return 'Ներբեռնված է, $kb ԿԲ․ PDF-ում երևում են կիրիլիցան և հայերեն տառերը';
  }

  @override
  String get pdfFontDownloading => 'Ներբեռնվում է…';

  @override
  String get pdfFontDownload => 'Ներբեռնել';

  @override
  String get pdfFontDelete => 'Ջնջել';

  @override
  String get pdfFontAskTitle => 'Ներբեռնե՞լ տառատեսակ PDF-ի համար';

  @override
  String pdfFontAskBody(int kb) {
    return 'PDF-ի ներկառուցված տառատեսակներում կիրիլիցա և հայերեն տառեր չկան, ուստի դրանք տպվում են որպես ?։ ZXScanner-ը կարող է դրանց համար ներբեռնել տառատեսակ ($kb ԿԲ) khoren.dev-ից՝ իր գրադարանի կայքից, և պահել այն այս սարքում։ Հարցվում է միայն տառատեսակը․ ձեր և ձեր կոդերի մասին ոչինչ չի ուղարկվում։';
  }

  @override
  String get pdfFontFailed => 'Չհաջողվեց ներբեռնել տառատեսակը';

  @override
  String get settingsPrivacyKeeps => 'Ինչ է պահում Պատմությունը';

  @override
  String get accessSection => 'Հասանելիություն';

  @override
  String get accessCamera => 'Տեսախցիկ';

  @override
  String get accessPhotos => 'Լուսանկարներ';

  @override
  String get accessLocation => 'Տեղադրություն';

  @override
  String get accessLocationDetail =>
      'Հարցվում է միայն, երբ «Պահպանել վայրը» միացված է';

  @override
  String get accessPhotosSave =>
      'Միայն կոդերը Լուսանկարներում պահելու համար. լուսանկարներ ընտրելու համար հասանելիություն պետք չէ';

  @override
  String get accessPhotosPicker =>
      'Հավելվածը տեսնում է միայն ձեր ընտրած լուսանկարները';

  @override
  String get accessInBrowser =>
      'Փոխվում է բրաուզերում՝ կայքի կարգավորումներում';

  @override
  String get accessAllowed => 'Թույլատրված է';

  @override
  String get accessNotAsked => 'Չի հարցվել';

  @override
  String get accessNotAllowed => 'Թույլատրված չէ';

  @override
  String get accessServiceOff => 'Անջատված է սարքում';

  @override
  String get accessNotNeeded => 'Պետք չէ';

  @override
  String get settingsKeep => 'Պահել կոդերը';

  @override
  String get settingsKeepDetail =>
      'Ավելի հինները ջնջվում են, ընտրյալներն ու Իմ կոդերը մնում են';

  @override
  String get settingsKeepSynced =>
      'Համաժամեցումը միացված է. կոդերը մնում են, մինչև դուք դրանք ջնջեք';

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
  String get settingsImagesDetail =>
      'Միայն կոդը՝ ինչպես սկանավորվել է. անջատելը ջնջում է դրանք';

  @override
  String get settingsPlace => 'Պահպանել վայրը';

  @override
  String get settingsPlaceDetail =>
      'Տեղադրությունը հարցնում է միայն միացված լինելու դեպքում';

  @override
  String get placeDeniedTitle => 'Տեղադրության թույլտվություն չկա';

  @override
  String get placeDeniedBody =>
      'ZXScanner-ը չի կարող իմանալ ձեր տեղադրությունը, ուստի «Պահպանել վայրը» մնում է անջատված։ Կարող եք թույլատրել Կարգավորումներում՝ միայն հավելվածն օգտագործելու ընթացքում։';

  @override
  String get placeServiceOffTitle => 'Տեղորոշման ծառայություններն անջատված են';

  @override
  String get placeServiceOffBody =>
      'Միացրեք տեղորոշման ծառայությունները Կարգավորումներում, որպեսզի պահպանվի յուրաքանչյուր սկանավորման վայրը։';

  @override
  String get placeUnavailable => 'Այս սարքը չի կարող որոշել իր տեղադրությունը';

  @override
  String get placeTurnedOff =>
      '«Պահպանել վայրը» անջատված է. ZXScanner-ն այլևս չի կարող իմանալ ձեր տեղադրությունը';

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
      'Անվճար սկաներ և գեներատոր գծիկավոր և QR կոդերի համար։ Առանց գովազդի, հաշվի և հետևման։';

  @override
  String get settingsMadeWithAbout =>
      'Բաց կոդով Flutter փաթեթ, որը կարդում և ստեղծում է այստեղ յուրաքանչյուր կոդ՝ zxing-cpp շարժիչով';

  @override
  String get settingsSourceCode => 'Ելակետային կոդ';

  @override
  String get settingsSourceCodeDetail => 'Բաց կոդ GitHub-ում, MIT լիցենզիա';

  @override
  String get settingsPrivacyPolicy => 'Գաղտնիության քաղաքականություն';

  @override
  String get settingsPrivacyPolicyDetail =>
      'Ինչն է մնում սարքում և ինչն է այն լքում';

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
      'Միայն կոդեր կարդալու համար։ Տեսախցիկի պատկերը չի տեսագրվում, չի պահվում և չի ուղարկվում։';

  @override
  String get settingsOnboardingNotNow => 'Ոչ հիմա․ լուսանկարներ և ֆայլեր';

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
  String get createKindApp => 'Հավելված';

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
  String get createMoreFormats => 'Այլ ձևաչափեր…';

  @override
  String get createByFormat => 'Ըստ ձևաչափի';

  @override
  String get createFormatHintQrCode =>
      'Ցանկացած տեքստ · հղումներ, Wi-Fi, վճարումներ';

  @override
  String get createFormatHintMicroQrCode => 'Մինչև 35 թվանշան · մանր դետալներ';

  @override
  String get createFormatHintRmqrCode => 'Կարճ տեքստ · նեղ պիտակներ';

  @override
  String get createFormatHintDataMatrix => 'Ցանկացած տեքստ · դետալներ, դեղեր';

  @override
  String get createFormatHintAztec =>
      'Ցանկացած տեքստ · տոմսեր, նստեցման կտրոններ';

  @override
  String get createFormatHintAztecRune => 'Թիվ 0–255 · տեսակավորման նշաններ';

  @override
  String get createFormatHintPdf417 => 'Ցանկացած տեքստ · փաստաթղթեր, առաքում';

  @override
  String get createFormatHintCompactPdf417 => 'Ցանկացած տեքստ · նեղ պիտակներ';

  @override
  String get createFormatHintMicroPdf417 => 'Կարճ տեքստ · փոքր պիտակներ';

  @override
  String get createFormatHintCode128 => 'Տեքստ · առաքում, պահեստներ';

  @override
  String get createFormatHintCode39 =>
      'Մեծատառեր, թվանշաններ · արտադրություն, անցաթղթեր';

  @override
  String get createFormatHintCode39Extended => 'Անգլերեն տեքստ · արտադրություն';

  @override
  String get createFormatHintCode93 => 'Անգլերեն տեքստ · փոստ, լոգիստիկա';

  @override
  String get createFormatHintCodabar =>
      'Թվանշաններ A–D-ի միջև · գրադարաններ, արյան բանկեր';

  @override
  String get createFormatHintItf => 'Թվանշաններ · տուփեր';

  @override
  String get createFormatHintEan13 => '12–13 թվանշան · խանութի ապրանքներ';

  @override
  String get createFormatHintEan8 => '7–8 թվանշան · փոքր ապրանքներ';

  @override
  String get createFormatHintUpcA =>
      '11–12 թվանշան · ապրանքներ Հյուսիսային Ամերիկայում';

  @override
  String get createFormatHintUpcE =>
      '6–8 թվանշան · փոքր ապրանքներ Հյուսիսային Ամերիկայում';

  @override
  String get createFormatHintIsbn => 'ISBN · գրքեր';

  @override
  String get createFormatHintDataBarOmni => 'GTIN · թարմ մթերք';

  @override
  String get createFormatHintDataBarStacked => 'GTIN · փոքր փաթեթներ';

  @override
  String get createFormatHintDataBarStackedOmni => 'GTIN · մրգեր և բանջարեղեն';

  @override
  String get createFormatHintDataBarLimited => 'GTIN · մանր իրեր';

  @override
  String get createFormatHintDataBarExpanded =>
      'GS1 տվյալներ · կշռվող ապրանքներ, կտրոններ';

  @override
  String get createFormatHintDataBarExpandedStacked =>
      'GS1 տվյալներ · կտրոններ';

  @override
  String get createFormatHintCode32 => '8 թվանշան · դեղեր Իտալիայում';

  @override
  String get createFormatHintPzn => '7 թվանշան · դեղեր Գերմանիայում';

  @override
  String get createFormatHintTelepen => 'Անգլերեն տեքստ · գրադարաններ';

  @override
  String get createFormatHintDxFilmEdge => 'DX համար · լուսանկարչական ժապավեն';

  @override
  String get createFitTooLong => 'Չափազանց երկար է';

  @override
  String get createFitDigits => 'Միայն թվանշաններ';

  @override
  String get createFitCode39 =>
      'Միայն լատինական մեծատառեր, թվանշաններ և - . \$ / + %';

  @override
  String get createFitAscii => 'Միայն անգլերեն տառեր, թվանշաններ և նշաններ';

  @override
  String get createFitLatin1 => 'Միայն լատինական տառեր, թվանշաններ և նշաններ';

  @override
  String get createFitCodabar =>
      'A–D եզրերին, նրանց միջև՝ թվանշաններ և - \$ : / . +';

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
  String get createPhoneCountry => 'Երկրի կոդ';

  @override
  String get createPhoneNoCountry => 'Առանց երկրի';

  @override
  String get createPhoneNoCountryDetail => 'Մուտքագրեք կոդը +-ով';

  @override
  String get createPhoneSearch => 'Որոնել երկիր';

  @override
  String get createPhoneNoMatches => 'Երկիր չի գտնվել';

  @override
  String get createPhoneCheck => 'Կարծես այս երկրի համար չէ';

  @override
  String get createPhoneCheckWhole =>
      'Ընտրեք երկիր կամ մուտքագրեք համարը + կոդով';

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
  String createQuietZoneModules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count մոդուլ',
      zero: 'Առանց եզրի',
    );
    return '$_temp0';
  }

  @override
  String createQuietZoneStandard(String value) {
    return '$value, ստանդարտ';
  }

  @override
  String get createLogoColour => 'Լոգոյի գույնը';

  @override
  String get createSameAsCode => 'Ինչպես կոդը';

  @override
  String get createGradientStart => 'Սկիզբ';

  @override
  String get createGradientEnd => 'Վերջ';

  @override
  String get createLogoWeb => 'Կայք';

  @override
  String get createLogoMessage => 'Հաղորդագրություն';

  @override
  String get colourCustom => 'Այլ…';

  @override
  String get colourTitle => 'Ձեր գույնը';

  @override
  String get colourHue => 'Երանգ';

  @override
  String get colourSaturation => 'Հագեցվածություն';

  @override
  String get colourBrightness => 'Պայծառություն';

  @override
  String get colourHex => 'Hex կոդ';

  @override
  String get colourHexProblem => 'Վեց տասնվեցական թվանշան, օրինակ՝ 1F3A5F';

  @override
  String get colourRecent => 'Վերջինները';

  @override
  String get colourBefore => 'Նախկինը';

  @override
  String get colourAfter => 'Նորը';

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
  String get createRoundLogo => 'Կլոր լոգո';

  @override
  String get createRoundLogoDetail => 'Կտրված է շրջանով, ինչպես պրոֆիլի նկարը';

  @override
  String get createCardStyle => 'Քարտի ոճը';

  @override
  String get createTemplateNone => 'Առանց շրջանակի';

  @override
  String get createTemplateProfile => 'Պրոֆիլ';

  @override
  String get createTemplateLabel => 'Պիտակ';

  @override
  String get createProfileSample => '@ձեր_անունը';

  @override
  String get createLabelSample => 'Ընդունարան';

  @override
  String get createLettering => 'Տեքստի ոճը';

  @override
  String get createTextBold => 'Թավ';

  @override
  String get createTextRegular => 'Սովորական';

  @override
  String get createTextSpaced => 'Լայն';

  @override
  String get createShadow => 'Ստվեր';

  @override
  String get createShadowDetail => 'Փափուկ ստվեր քարտի տակ';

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
  String get createPickDate => 'Ընտրել ամսաթիվ';

  @override
  String get createSaveChanges => 'Պահպանել փոփոխությունները';

  @override
  String get createChangesSaved => 'Փոփոխությունները պահպանված են';

  @override
  String get createOnThePage => 'Էջում';

  @override
  String get createOnePerPage => 'Մեկ';

  @override
  String get createFillPage => 'Լրացնել էջը';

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

  @override
  String get resultMore => 'Ավելին';

  @override
  String get scanModeCheckIn => 'Մուտք ըստ ցուցակի';

  @override
  String get scanResultOpen => 'Բացել';

  @override
  String get scanResultOpenCode => 'Բացել կոդի էջը';

  @override
  String get checkInAdmitted => 'Թույլատրված է';

  @override
  String get checkInAdmittedSub => 'Ցուցակում է, առաջին անգամ';

  @override
  String get checkInAlready => 'Արդեն նշված է';

  @override
  String checkInAlreadyHere(String time) {
    return '$time, այս սարքում';
  }

  @override
  String checkInAlreadyElsewhere(String time) {
    return '$time, այլ սարքում';
  }

  @override
  String get checkInNotOnList => 'Ցուցակում չէ';

  @override
  String checkInNotOnListSub(String list) {
    return '«$list»-ում այդպիսի կոդ չկա';
  }

  @override
  String checkInProgress(int done, int total) {
    return 'Նշված է $done-ը $total-ից';
  }

  @override
  String get checkInNext => 'Հաջորդը';

  @override
  String get checkInUndo => 'Չեղարկել';

  @override
  String get checkInAnyway => 'Թույլ տալ միևնույն է';

  @override
  String get checkInNoList => 'Նախ ընտրեք ցուցակը';

  @override
  String get checkInList => 'Հյուրերի ցուցակ';

  @override
  String get checkInChangeList => 'Փոխել ցուցակը';

  @override
  String get checkInUseList => 'Օգտագործել որպես մուտքի ցուցակ';

  @override
  String get factsLookUp => 'Փնտրել';

  @override
  String factsAskTitle(String what) {
    return 'Փնտրե՞լ $what համացանցում';
  }

  @override
  String factsAskBody(String service) {
    return 'ZXScanner-ը $service-ին կուղարկի միայն այս համարը և պատասխանը կպահի սարքում։ Անջատել կարող եք Կարգավորումներ › Առցանց գործառույթներ բաժնում։';
  }

  @override
  String get factsTurnOn => 'Միացնել';

  @override
  String get factsNotNow => 'Ոչ հիմա';

  @override
  String factsAsking(String service) {
    return 'Հարցնում ենք $service-ին…';
  }

  @override
  String factsNothing(String service) {
    return '$service-ը այս համարի մասին ոչինչ չգիտի';
  }

  @override
  String factsUnreachable(String service) {
    return 'Այժմ հնարավոր չէ կապվել $service-ի հետ';
  }

  @override
  String get factsRetry => 'Կրկին փորձել';

  @override
  String factsOpen(String service) {
    return 'Բացել $service-ում';
  }

  @override
  String get factsProducts => 'ապրանքներ';

  @override
  String get factsBooks => 'գրքեր';

  @override
  String get factsVehicles => 'մեքենաներ';

  @override
  String get labelsEntry => 'Համարակալված, ցուցակ կամ CSV';

  @override
  String get labelsEntryDetail => 'Պիտակների թերթեր ցանկացած թղթի վրա';

  @override
  String get labelsManyTitle => 'Շատ կոդեր';

  @override
  String get labelsSourceLabel => 'Կոդերի աղբյուրը';

  @override
  String get labelsNumbered => 'Համարակալված';

  @override
  String get labelsList => 'Ցուցակ';

  @override
  String get labelsFormat => 'Ձևաչափ';

  @override
  String labelsFirstOf(String count) {
    return '$count-ից առաջինը';
  }

  @override
  String get labelsChecking => 'Ստուգում ենք…';

  @override
  String labelsAllFit(String count) {
    return 'Բոլոր $count-ը տեղավորվում են';
  }

  @override
  String labelsItemNotFit(String item) {
    return '«$item»-ը չի տեղավորվում';
  }

  @override
  String get labelsPattern => 'Նմուշ';

  @override
  String labelsPatternHelp(String example) {
    return '$example-ը 6 նիշանոց համարն է, շրջապատող տեքստը մնում է։';
  }

  @override
  String labelsPatternProblem(String n, String padded) {
    return 'Դրեք $n կամ $padded մեկ անգամ այնտեղ, որտեղ համարն է';
  }

  @override
  String get labelsStart => 'Սկիզբ';

  @override
  String get labelsStep => 'Քայլ';

  @override
  String get labelsCount => 'Քանակ';

  @override
  String get labelsStartProblem => 'Ամբողջ թիվ՝ 0-ից';

  @override
  String get labelsStepProblem => '0-ից տարբեր ամբողջ թիվ';

  @override
  String get labelsCountProblem =>
      '1-ից, և համարները չեն կարող 0-ից ցածր իջնել';

  @override
  String labelsTooMany(String max) {
    return 'Առավելագույնը $max';
  }

  @override
  String get labelsCheckDigit => 'Ստուգիչ թվանշան';

  @override
  String get labelsCheckDigitNone => 'Չկա';

  @override
  String get labelsCheckDigitProblem =>
      'Ստուգիչ թվանշանի համար նմուշը պետք է լինի միայն թվանշաններից';

  @override
  String get labelsOnePerLine => 'Մեկ կոդ ամեն տողում';

  @override
  String labelsCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count կոդ',
      one: '$count կոդ',
      zero: 'Կոդեր դեռ չկան',
    );
    return '$_temp0';
  }

  @override
  String labelsEmptyLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count դատարկ տող բաց է թողնված',
      one: '$count դատարկ տող բաց է թողնված',
    );
    return '$_temp0';
  }

  @override
  String labelsTwice(String item) {
    return '«$item»-ը կա երկու անգամ';
  }

  @override
  String labelsRepeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count տող կրկնում են վերևի կոդերը',
      one: '$count տող կրկնում է վերևի կոդը',
    );
    return '$_temp0';
  }

  @override
  String get labelsTwiceDetail => 'Թողնել երկուսն էլ, թե՞ մեկ պիտակ անել';

  @override
  String get labelsKeepBoth => 'Թողնել երկուսն էլ';

  @override
  String get labelsOneLabel => 'Մեկ պիտակ';

  @override
  String get labelsCaption => 'Տեքստ ամեն կոդի տակ';

  @override
  String get labelsCaptionDetail => 'Տողն ինքը';

  @override
  String labelsItemProblem(String item, String problem) {
    return '«$item»՝ $problem';
  }

  @override
  String labelsRowProblem(int row, String item, String problem) {
    return 'Տող $row, «$item»՝ $problem';
  }

  @override
  String labelsNotFit(String format) {
    return 'չի համապատասխանում $format-ին';
  }

  @override
  String labelsLikeIt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Եվս $count նման',
      one: 'Եվս $count նման',
    );
    return '$_temp0';
  }

  @override
  String labelsLeaveOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Բաց թողնել $count կոդ',
      one: 'Բաց թողնել $count կոդ',
    );
    return '$_temp0';
  }

  @override
  String get labelsUseCode128 => 'Օգտագործել Code 128';

  @override
  String get labelsCsvPick => 'Ընտրել CSV ֆայլ';

  @override
  String get labelsCsvPickDetail =>
      'Այն պահում են Excel-ը, Numbers-ը և Google Sheets-ը';

  @override
  String get labelsCsvEmpty => 'Այս ֆայլում տողեր չկան';

  @override
  String labelsRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count տող',
      one: '$count տող',
    );
    return '$_temp0';
  }

  @override
  String labelsSeparatedBy(String separator) {
    return 'բաժանիչը՝ $separator';
  }

  @override
  String get labelsReplace => 'Փոխարինել';

  @override
  String get labelsColumn => 'Կոդերով սյունակ';

  @override
  String get labelsHeaderRow => 'Վերնագրի տող';

  @override
  String get labelsSheet => 'Պիտակների թերթ';

  @override
  String get labelsNoCodes =>
      'Թերթի համար դեռ կոդեր չկան․ ստեղծեք դրանք «Շատ կոդեր» բաժնում։';

  @override
  String get labelsChange => 'Փոխել';

  @override
  String labelsChangePaper(String name) {
    return 'Թուղթ՝ $name։ Փոխել';
  }

  @override
  String get labelsAuto => 'Ավտո';

  @override
  String get labelsStartAt => 'Սկսել պիտակից';

  @override
  String get labelsStartAtDetail =>
      'Բաց է թողնում այս թերթի արդեն օգտագործված պիտակները';

  @override
  String get labelsOrder => 'Հերթականություն';

  @override
  String get labelsOrderRows => 'Տողերով';

  @override
  String get labelsOrderColumns => 'Սյունակներով';

  @override
  String get labelsActualSize =>
      'Տպեք 100 %-ով (իրական չափ), ոչ թե «ըստ էջի», այլապես կոդերը չեն ընկնի պիտակների վրա։';

  @override
  String labelsPdfPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'PDF · $count էջ',
      one: 'PDF · $count էջ',
    );
    return '$_temp0';
  }

  @override
  String labelsMaking(int percent) {
    return 'Պատրաստում ենք… $percent %';
  }

  @override
  String get labelsItemFailed =>
      'Կոդը չհաջողվեց ստեղծել․ ստուգեք կոդերը «Շատ կոդեր» բաժնում';

  @override
  String get labelsNoRoom => 'Պիտակների վրա կոդի համար տեղ չի մնում';

  @override
  String get labelsPreviousPage => 'Նախորդ էջ';

  @override
  String get labelsNextPage => 'Հաջորդ էջ';

  @override
  String labelsPageOf(int page, int pages) {
    return 'Էջ $page՝ $pages-ից';
  }

  @override
  String labelsPerSheet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count պիտակ',
      one: '$count պիտակ',
    );
    return '$_temp0';
  }

  @override
  String get labelsMm => 'մմ';

  @override
  String get labelsPaper => 'Թուղթ';

  @override
  String get labelsPaperSearch => 'Համարը տուփի վրա՝ L7160, 5160, 4360';

  @override
  String get labelsClearSearch => 'Մաքրել որոնումը';

  @override
  String get labelsFilterAll => 'Բոլորը';

  @override
  String get labelsFilterMine => 'Իմը';

  @override
  String get labelsPaperSize => 'Թղթի չափ';

  @override
  String get labelsUsedBefore => 'Արդեն օգտագործված';

  @override
  String labelsSheets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count տեսակ',
      one: '$count տեսակ',
    );
    return '$_temp0';
  }

  @override
  String labelsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Գտնվել է $count',
      one: 'Գտնվել է $count',
      zero: 'Ոչինչ չի գտնվել',
    );
    return '$_temp0';
  }

  @override
  String get labelsNoPaper =>
      'Այստեղ թուղթ չկա։ Որոնեք տուփի համարով կամ ավելացրեք ձերը ներքևում։';

  @override
  String labelsAlso(String numbers) {
    return 'Նաև $numbers';
  }

  @override
  String get labelsOwnPaper => 'Իմ թուղթը';

  @override
  String get labelsOwnPaperDetail =>
      'Սյունակներ, տողեր, պիտակի չափ և լուսանցքներ';

  @override
  String get labelsOwnPaperName => 'Իմ պիտակները';

  @override
  String get labelsPaperName => 'Անուն';

  @override
  String get labelsPage => 'Թերթ';

  @override
  String get labelsAcross => 'Լայնքով';

  @override
  String get labelsDown => 'Բարձրությամբ';

  @override
  String get labelsLabelWidth => 'Պիտակի լայնություն';

  @override
  String get labelsLabelHeight => 'Պիտակի բարձրություն';

  @override
  String get labelsTopMargin => 'Վերևի լուսանցք';

  @override
  String get labelsLeftMargin => 'Ձախ լուսանցք';

  @override
  String get labelsGapAcross => 'Միջակայք լայնքով';

  @override
  String get labelsGapDown => 'Միջակայք բարձրությամբ';

  @override
  String get labelsFillIn => 'Լրացրեք բոլոր չափերը';

  @override
  String labelsFits(String page, String used, String size) {
    return 'Տեղավորվում է $page-ում՝ $used $size-ից';
  }

  @override
  String labelsTooBig(String page, String used, String size) {
    return 'Չի տեղավորվում $page-ում՝ $used $size-ից';
  }

  @override
  String get labelsSavePaper => 'Պահել թուղթը';

  @override
  String get actionNoAppCopied =>
      'Այստեղ չկա հավելված, որը սա կբացի, ուստի այն պատճենվեց';

  @override
  String get actionOtpKeyCopied =>
      'Այստեղ նույնականացման հավելված չկա. կարգավորման բանալին պատճենվեց';

  @override
  String get actionDirections => 'Երթուղի';

  @override
  String get actionAddEsim => 'Ավելացնել eSIM';

  @override
  String get actionEsimPaste =>
      'Ակտիվացման կոդը պատճենվեց. eSIM-ի էկրանին ընտրեք կոդի մուտքագրումը և տեղադրեք այն';

  @override
  String get actionWifiSaved => 'Պահպանված է';

  @override
  String actionWifiSavedTo(String network) {
    return '$network-ը պահպանված է. թույլ տվեք ծանուցման մեջ, և հեռախոսը կմիանա';
  }

  @override
  String get actionSavedToPhotos => 'Պահպանվեց Լուսանկարներում';

  @override
  String get actionPhotosDenied =>
      'Հավելվածին թույլատրված չէ ավելացնել Լուսանկարներում. թույլ տվեք Կարգավորումներում';

  @override
  String entryCallerTitle(String app) {
    return 'Սկան $app-ի համար';
  }

  @override
  String get entryCallerTitleAny => 'Սկան այլ հավելվածի համար';

  @override
  String get linkOnlineCheck => 'Ստուգել';

  @override
  String get linkOnlineAskUnshortenTitle => 'Բացե՞լ կարճ հղումները';

  @override
  String linkOnlineAskUnshortenBody(String host) {
    return 'ZXScanner-ը կհարցնի $host-ին, թե ուր է տանում հղումը՝ առանց էջը բացելու։ $host-ը կտեսնի հղումը։ Անջատել կարող եք Կարգավորումներ › Առցանց գործառույթներ բաժնում։';
  }

  @override
  String get linkOnlineAskSafeTitle => 'Ստուգե՞լ հղումները Google-ում';

  @override
  String get linkOnlineAskSafeBody =>
      'ZXScanner-ը հասցեն կուղարկի Google Safe Browsing՝ նախքան այն բացելը։ Անջատել կարող եք Կարգավորումներ › Առցանց գործառույթներ բաժնում։';

  @override
  String get linkOnlineAsking => 'Հարցնում ենք…';

  @override
  String get linkOnlineUnreachable => 'Այժմ չհաջողվեց հարցնել';

  @override
  String linkOnlineLeadsTo(String host) {
    return 'Տանում է $host';
  }

  @override
  String get linkOnlineNotShort => 'Այլ տեղ չի տանում';

  @override
  String get linkOnlineSafeClean =>
      'Google-ի վտանգավոր կայքերի ցուցակներում չէ';

  @override
  String get linkOnlineSafeListed => 'Google-ը այն վտանգավոր է համարում';

  @override
  String get linkOnlineSafeNoKey => 'Այս տարբերակում կարգավորված չէ';

  @override
  String get linkOnlineMalware => 'վնասակար ծրագրեր';

  @override
  String get linkOnlinePhishing => 'ֆիշինգ';

  @override
  String get linkOnlineUnwanted => 'անցանկալի ծրագրեր';

  @override
  String get linkOnlineHarmful => 'վնասակար հավելվածներ';

  @override
  String get transferTitle => 'Արտահանում և ներմուծում';

  @override
  String get transferExport => 'Արտահանում';

  @override
  String get transferImport => 'Ներմուծում';

  @override
  String get transferMode => 'Արտահանում թե ներմուծում';

  @override
  String get transferWhich => 'Որ կոդերը';

  @override
  String get transferAll => 'Ամբողջ պատմությունը';

  @override
  String get transferShown => 'Այն, ինչ հիմա ցուցադրված է';

  @override
  String get transferSelected => 'Ընտրվածները';

  @override
  String get transferBatch => 'Այս փաթեթը';

  @override
  String transferCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count կոդ',
      one: '$count կոդ',
      zero: 'կոդեր չկան',
    );
    return '$_temp0';
  }

  @override
  String get transferNoFilter => 'Զտիչներ չկան';

  @override
  String transferSearched(String text) {
    return '«$text»';
  }

  @override
  String get transferFormat => 'Ձևաչափ';

  @override
  String get transferCsvDetail => 'Ցանկացած աղյուսակի համար';

  @override
  String get transferExcelDetail => 'Աղյուսակ Excel-ի և Numbers-ի համար';

  @override
  String get transferJsonDetail => 'Մշակողների համար';

  @override
  String get transferBackup => 'Պահուստային պատճեն';

  @override
  String get transferBackupDetail => 'Ամեն ինչ՝ այլ սարքի համար';

  @override
  String get transferPdfDetail => 'Տպելու ցուցակ՝ կոդերով';

  @override
  String get transferInclude => 'Ներառել';

  @override
  String get transferPictures => 'Կոդերի նկարները';

  @override
  String get transferPicturesNone => 'Պատմությունը դեռ նկարներ չի պահում';

  @override
  String get transferNotes => 'Նշումներ, թղթապանակներ և պիտակներ';

  @override
  String get transferPlaces => 'Վայրեր';

  @override
  String get transferPlacesDetail => 'Միայն վայրով պահված կոդերի համար';

  @override
  String get transferBackupHolds =>
      'Պահուստային պատճենում ամեն ինչ կա՝ կոդեր, նշումներ, թղթապանակներ, պիտակներ, վայրեր, «Իմ կոդերը» և ոճեր։';

  @override
  String transferExportButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Արտահանել $count կոդ',
      one: 'Արտահանել $count կոդ',
      zero: 'Արտահանելու բան չկա',
    );
    return '$_temp0';
  }

  @override
  String get transferExportFoot =>
      'Ֆայլը ստեղծվում է այս սարքում, իսկ թե ուր ուղարկել՝ ընտրում եք դուք։';

  @override
  String get transferMaking => 'Ֆայլը ստեղծվում է…';

  @override
  String get transferSaved => 'Ֆայլը պահված է';

  @override
  String get transferFailed => 'Չհաջողվեց ստեղծել ֆայլը';

  @override
  String get transferChoose => 'Ընտրել ֆայլ';

  @override
  String get transferDrop =>
      'Կամ քաշեք այն այստեղ՝ պլանշետում կամ համակարգչում';

  @override
  String get transferReads => 'Կարդում է';

  @override
  String get transferReadsBackup => 'ZXScanner-ի պահուստային պատճենը';

  @override
  String get transferReadsBackupDetail =>
      'Ամեն ինչ՝ կոդեր, նշումներ, թղթապանակներ, պիտակներ, «Իմ կոդերը» և ոճեր';

  @override
  String get transferReadsOwn => 'CSV, Excel կամ JSON ZXScanner-ից';

  @override
  String get transferReadsOwnDetail => 'Կոդեր, նշումներ և պիտակներ';

  @override
  String get transferReadsOther => 'CSV կամ Excel այլ սկաներ հավելվածից';

  @override
  String get transferReadsOtherDetail =>
      'Սյունակները համապատասխանեցնում եք մեկ անգամ';

  @override
  String get transferSkipNote =>
      'Պատմության մեջ արդեն եղած կոդերը բաց են թողնվում, ուստի նույն ֆայլը կրկին ներմուծելն անվտանգ է։';

  @override
  String get transferReading => 'Ֆայլը կարդացվում է…';

  @override
  String get transferUnreadable =>
      'Այս ֆայլը հնարավոր չէ կարդալ։ Ընտրեք ZXScanner-ի արտահանում կամ CSV կամ Excel աղյուսակ։';

  @override
  String transferAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ավելացվեց $count կոդ',
      one: 'Ավելացվեց $count կոդ',
      zero: 'Նոր կոդեր չկան',
    );
    return '$_temp0';
  }

  @override
  String transferSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-ը արդեն պատմության մեջ էին',
      one: '$count-ը արդեն պատմության մեջ էր',
      zero: 'ոչինչ բաց չի թողնվել',
    );
    return '$_temp0';
  }

  @override
  String get transferOpenHistory => 'Բացել պատմությունը';

  @override
  String get transferColumnsTitle => 'Համապատասխանեցրեք սյունակները';

  @override
  String get transferColumnsBody =>
      'Նշեք, թե որ սյունակում ինչ կա։ Նույն սյունակներով ֆայլերն այսուհետ կկարդացվեն այսպես։';

  @override
  String get transferColumnText => 'Կոդի տեքստը';

  @override
  String get transferColumnDate => 'Ամսաթիվ';

  @override
  String get transferColumnNote => 'Նշում';

  @override
  String get transferColumnNone => 'Ոչ մեկը';

  @override
  String transferColumn(String name) {
    return 'Սյունակ $name';
  }

  @override
  String get transferHeaderRow => 'Առաջին տողում սյունակների անուններն են';

  @override
  String transferImportButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ներմուծել $count կոդ',
      one: 'Ներմուծել $count կոդ',
      zero: 'Ներմուծելու բան չկա',
    );
    return '$_temp0';
  }

  @override
  String get historyExportSoon =>
      'Արտահանումը կհայտնվի հաջորդ տարբերակներից մեկում։';

  @override
  String get trayScanArea => 'Սկանավորել էկրանի հատվածը';

  @override
  String get trayReadClipboard => 'Կարդալ սեղմատախտակը';

  @override
  String get trayWebcam => 'Սկանավորել վեբ-տեսախցիկով';

  @override
  String get trayRecent => 'Վերջինները · սեղմեք՝ պատճենելու համար';

  @override
  String get trayQuit => 'Ելք';

  @override
  String get trayNoKeys =>
      'Ctrl+Alt+S-ը և Ctrl+Alt+V-ն աշխատում են միայն X11 նստաշրջանում';

  @override
  String get lockTitle => 'Պատմությունը կողպված է';

  @override
  String get lockBody =>
      'Ապակողպեք՝ ձեր կոդերը տեսնելու համար։ Սկանավորումն աշխատում է առանց դրա, և նոր կոդերը միևնույն է հայտնվում են այստեղ։';

  @override
  String get lockWithFaceId => 'Ապակողպել Face ID-ով';

  @override
  String get lockWithTouchId => 'Ապակողպել Touch ID-ով';

  @override
  String get lockWithFingerprint => 'Ապակողպել մատնահետքով';

  @override
  String get lockWithFace => 'Ապակողպել դեմքով';

  @override
  String get lockWithHello => 'Ապակողպել Windows Hello-ով';

  @override
  String get lockUnlock => 'Ապակողպել';

  @override
  String get lockUsePasscode => 'Օգտագործել սարքի գաղտնակոդը';

  @override
  String get lockUsePassword => 'Օգտագործել ձեր գաղտնաբառը';

  @override
  String get lockFailed => 'Չճանաչվեց։ Փորձեք կրկին։';

  @override
  String get lockLockedOut =>
      'Չափազանց շատ փորձեր։ Ապակողպեք սարքը, ապա փորձեք կրկին։';

  @override
  String get lockReason => 'Ապակողպեք՝ Պատմությունը տեսնելու համար';

  @override
  String get lockPromptTitle => 'Պատմության ապակողպում';

  @override
  String get lockSection => 'Կողպում';

  @override
  String get lockHistory => 'Կողպել Պատմությունը';

  @override
  String get lockDetailFaceId =>
      'Face ID-ով։ Սկանավորումն աշխատում է առանց դրա';

  @override
  String get lockDetailTouchId =>
      'Touch ID-ով։ Սկանավորումն աշխատում է առանց դրա';

  @override
  String get lockDetailFingerprint =>
      'Մատնահետքով։ Սկանավորումն աշխատում է առանց դրա';

  @override
  String get lockDetailFace => 'Դեմքով։ Սկանավորումն աշխատում է առանց դրա';

  @override
  String get lockDetailBiometrics =>
      'Կենսաչափությամբ կամ գաղտնակոդով։ Սկանավորումն աշխատում է առանց դրա';

  @override
  String get lockDetailHello =>
      'Windows Hello-ով։ Սկանավորումն աշխատում է առանց դրա';

  @override
  String get lockDetailPasscode =>
      'Սարքի գաղտնակոդով։ Սկանավորումն աշխատում է առանց դրա';

  @override
  String get lockUnavailableSystem => 'Հասանելի չէ այս համակարգում';

  @override
  String get lockUnavailableDevice =>
      'Միացնելու համար սարքում սահմանեք էկրանի կողպում';

  @override
  String get lockAfter => 'Կողպել';

  @override
  String get lockAfterImmediately => 'Անմիջապես';

  @override
  String lockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count րոպե անց',
      one: '$count րոպե անց',
    );
    return '$_temp0';
  }

  @override
  String get lockAfterHour => '1 ժամ անց';

  @override
  String get lockLocked => 'Կողպված է';

  @override
  String get lockUnlocked => 'Ապակողպված է';

  @override
  String get settingsSync => 'Համաժամեցում';

  @override
  String get settingsSyncOff => 'Անջատված է';

  @override
  String get syncHeadline => 'Պատմությունը՝ ձեր բոլոր սարքերում';

  @override
  String get syncIntro =>
      'Կոդերը, նշումները, թղթապանակներն ու պիտակները պահվում են ձեր սեփական ամպում։ Դրանք մեր սերվերներով չեն անցնում։';

  @override
  String get syncWhere => 'Որտեղ';

  @override
  String get syncICloud => 'iCloud';

  @override
  String get syncICloudDetail => 'iPhone, iPad և Mac';

  @override
  String get syncDrive => 'Google Drive';

  @override
  String get syncDriveDetail => 'Ցանկացած սարք, նաև վեբը';

  @override
  String get syncNotSetUp => 'Այս տարբերակում կարգավորված չէ';

  @override
  String get syncWhatDrive =>
      'Կոդերը՝ իրենց նշումներով, թղթապանակներով և պիտակներով, ձեր ոճերը, Իմ կոդերը և մուտքի նշումները պահվում են ձեր Google Drive-ի թաքնված թղթապանակում, որը կարող է բացել միայն ZXScanner-ը։ Կարգավորումները մնում են այս սարքում։';

  @override
  String get syncWhatICloud =>
      'Կոդերը՝ իրենց նշումներով, թղթապանակներով և պիտակներով, ձեր ոճերը, Իմ կոդերը և մուտքի նշումները պահվում են ձեր iCloud-ում՝ ZXScanner-ի առանձին տարածքում։ Կարգավորումները մնում են այս սարքում։';

  @override
  String get syncTurnOn => 'Միացնել համաժամեցումը';

  @override
  String get syncTurnOff => 'Անջատել համաժամեցումը';

  @override
  String syncLast(String when) {
    return 'Վերջին համաժամեցումը՝ $when';
  }

  @override
  String get syncNever => 'Դեռ համաժամեցված չէ';

  @override
  String get syncRunning => 'Համաժամեցում…';

  @override
  String get syncNow => 'Համաժամեցնել հիմա';

  @override
  String syncCodesIn(int count, String place) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count կոդ',
      one: '$count կոդ',
    );
    return '$_temp0 · $place';
  }

  @override
  String get syncJustNow => 'հենց հիմա';

  @override
  String syncMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count րոպե առաջ',
      one: '$count րոպե առաջ',
    );
    return '$_temp0';
  }

  @override
  String get syncAccount => 'Հաշիվ';

  @override
  String get syncGoogleAccount => 'Google հաշիվ';

  @override
  String get syncSignIn => 'Մուտք գործել';

  @override
  String get syncSignOut => 'Դուրս գալ';

  @override
  String get syncTryAgain => 'Կրկին փորձել';

  @override
  String get syncDevices => 'Սարքեր';

  @override
  String syncThisDevice(String name) {
    return '$name · այս սարքը';
  }

  @override
  String get syncDeviceWeb => 'Վեբ դիտարկիչ';

  @override
  String get syncProblemSignedOut => 'Կրկին մուտք գործեք՝ համաժամեցնելու համար';

  @override
  String get syncProblemSecretStore =>
      'Համակարգի գաղտնաբառերի պահոցը չկարողացավ պահել մուտքը․ ստուգեք, որ այն հասանելի է և ապակողպված, ապա կրկին մուտք գործեք';

  @override
  String syncProblemOffline(String place) {
    return '$place-ի հետ կապ չկա';
  }

  @override
  String syncProblemFull(String place) {
    return '$place-ը լցված է';
  }

  @override
  String get syncProblemTooNew =>
      'Մեկ այլ սարքում ZXScanner-ի ավելի նոր տարբերակ է․ թարմացրեք հավելվածը՝ համաժամեցնելու համար';

  @override
  String get syncProblemIncomplete =>
      'Որոշ փոփոխություններ դեռ չեն հասել․ համաժամեցրեք ավելի ուշ';

  @override
  String get syncProblemFailed => 'Համաժամեցումը չավարտվեց';

  @override
  String get lockHideInSwitcher => 'Թաքցնել հավելվածների փոխանջատիչում';

  @override
  String get lockHideInSwitcherDetail =>
      'Քանի դեռ կողպումը միացված է, փոխանջատիչը ցույց է տալիս հավելվածը ծածկված';

  @override
  String get settingsWhatsNew => 'Ինչ նոր կա 2.0-ում';

  @override
  String get settingsRate => 'Գնահատել ZXScanner-ը';

  @override
  String get settingsTellFriend => 'Պատմել ընկերոջը';

  @override
  String settingsTellFriendText(String link) {
    return 'ZXScanner-ը սկանավորում և ստեղծում է QR և գծիկավոր կոդեր։ Անվճար, առանց գովազդի, հաշիվների և հետևման, բաց կոդով՝ $link';
  }

  @override
  String get whatsNewIntro => 'ZXScanner 2.0-ն ստեղծված է նորովի։';

  @override
  String get whatsNewReads => 'Կարդում է 17 տեսակի կոդ';

  @override
  String get whatsNewReadsDetail =>
      'Տեսախցիկից, լուսանկարներից, PDF-ներից և սեղմատախտակից, մեկ առ մեկ կամ խմբերով';

  @override
  String get whatsNewKnows => 'Հասկանում է, թե ինչ կա կոդում';

  @override
  String get whatsNewKnowsDetail =>
      'Հղումներ, Wi‑Fi, կոնտակտներ, իրադարձություններ, վճարումներ, 2FA, eSIM և այլն';

  @override
  String get whatsNewHistory => 'Կարգավորված պատմություն';

  @override
  String get whatsNewHistoryDetail =>
      'Որոնում, թղթապանակներ, պիտակներ, նշումներ, կողպեք, արտահանում և ներմուծում';

  @override
  String get whatsNewMakes => 'Ստեղծում է կոդեր ձեր ոճով';

  @override
  String get whatsNewMakesDetail =>
      'Ավելի քան 20 տեսակի կոդ՝ տպագրությամբ և պիտակներով';

  @override
  String get whatsNewWidgets => 'Վիջեթներ, դյուրանցումներ և համաժամեցում';

  @override
  String get whatsNewWidgetsDetail =>
      'Համաժամեցում ձեր Google Drive-ի կամ iCloud-ի միջոցով, միայն եթե միացնեք';

  @override
  String get whatsNewFree => 'Դեռ անվճար';

  @override
  String get whatsNewFreeDetail => 'Առանց գովազդի, հաշվի և հետևման';

  @override
  String get scanCameraRegion => 'Տեսախցիկ';

  @override
  String get scanCameraAskTitle => 'Թույլ տվեք ZXScanner-ին օգտվել տեսախցիկից';

  @override
  String get scanCameraAskBody =>
      'Կոդերը կարդացվում են այս սարքում։ Տեսախցիկի պատկերը չի տեսագրվում և չի ուղարկվում։';

  @override
  String get scanCameraAllow => 'Թույլատրել տեսախցիկը';

  @override
  String get scanOrReadFrom => 'Կամ կարդացեք կոդը';

  @override
  String get scanPhotoOrFile => 'Լուսանկար կամ ֆայլ';

  @override
  String get menuMyCodes => 'Իմ կոդերը';

  @override
  String fileTooLarge(String file, int size) {
    return '$file ֆայլը $size ՄԲ-ից մեծ է․ ZXScanner-ը ավելի մեծ ֆայլեր չի կարդում։';
  }

  @override
  String get settingsMenuBar => 'Ընտրացանկի տող';

  @override
  String get settingsTray => 'Համակարգային սկուտեղ';

  @override
  String get settingsMenuBarIcon => 'Պատկերակ ընտրացանկի տողում';

  @override
  String get settingsTrayIcon => 'Պատկերակ համակարգային սկուտեղում';

  @override
  String get settingsMenuBarIconDetail =>
      'Սկանավորեք դրանից էկրանի հատվածը կամ սեղմատախտակը';

  @override
  String get settingsOpenAtLogin => 'Բացել մուտք գործելիս';

  @override
  String get settingsOpenAtLoginMenuBar =>
      'Լուռ գործարկվում է ընտրացանկի տողում';

  @override
  String get settingsOpenAtLoginTray =>
      'Լուռ գործարկվում է համակարգային սկուտեղում';

  @override
  String get settingsOpenAtLoginWindow =>
      'Բացում է իր պատուհանը համակարգ մուտք գործելիս';

  @override
  String get settingsOpenAtLoginApproval =>
      'Թույլատրեք Համակարգի կարգավորումներ › Մուտքի տարրեր բաժնում';

  @override
  String get settingsOpenAtLoginSystem =>
      'Միացրեք Կարգավորումներ › Հավելվածներ › Գործարկում բաժնում';

  @override
  String createEccAutoChose(String level) {
    return 'Ավտոն ընտրեց $level՝ խորհուրդ է տրվում';
  }

  @override
  String createEccAutoChoseLogo(String level) {
    return 'Ավտոն ընտրեց $level՝ որքան պետք է լոգոյի համար';
  }

  @override
  String get createEcc => 'Սխալների ուղղում';

  @override
  String createEccAuto(String level) {
    return 'Ավտո · $level';
  }

  @override
  String createEccRestores(int percent) {
    return 'Վերականգնում է կոդի $percent %-ը';
  }

  @override
  String get createEccTooLittle => 'Քիչ է այս լոգոյի համար';

  @override
  String get createEccDetail =>
      'Ավելին՝ կարդացվում է քերծվածքներով և լոգոյի տակ, պակասը՝ կոդն ավելի նոսր է';

  @override
  String createEccTooLow(String chosen, String level) {
    return '$chosen-ը քիչ է այս լոգոյի համար՝ օգտագործվում է $level';
  }

  @override
  String createEccFixed(String level) {
    return '$level, ինչպես պահանջում է վճարման ստանդարտը';
  }

  @override
  String get createEccAutoPlain => 'Ավտո';
}
