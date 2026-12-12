// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get sectionScan => 'Скан';

  @override
  String get sectionHistory => 'История';

  @override
  String get sectionCreate => 'Создать';

  @override
  String get settings => 'Настройки';

  @override
  String get scanDesktopHint =>
      'Перетащите, вставьте, откройте файл, область экрана или веб-камеру';

  @override
  String get scanDesktopHintNoScreen =>
      'Перетащите, вставьте, откройте файл или веб-камеру';

  @override
  String get scanScreenArea => 'Область экрана';

  @override
  String get scanScreenAreaUnavailable =>
      'Чтобы читать область экрана, установите программу для снимков экрана: grim и slurp, Spectacle, GNOME Screenshot, Flameshot, maim или scrot.';

  @override
  String get menuScanArea => 'Сканировать область экрана';

  @override
  String get menuReadClipboard => 'Прочитать буфер обмена';

  @override
  String get menuWebcam => 'Веб-камера…';

  @override
  String get menuOpen => 'Открыть ZXScanner';

  @override
  String get menuQuit => 'Завершить ZXScanner';

  @override
  String get menuNothingFound => 'Код не найден';

  @override
  String get menuNothingFoundBody =>
      'Выделите код с небольшим полем и попробуйте снова.';

  @override
  String get menuNoPicture => 'В буфере обмена нет картинки.';

  @override
  String menuFound(int count, String copied) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кодов сохранено в Историю',
      few: '$count кода сохранены в Историю',
      one: '$count код сохранён в Историю',
    );
    String _temp1 = intl.Intl.selectLogic(copied, {
      'true': ' · скопирован',
      'other': '',
    });
    return '$_temp0$_temp1';
  }

  @override
  String get scanCamera => 'Камера';

  @override
  String get scanWithWebcam => 'Сканировать веб-камерой';

  @override
  String get webcamTitle => 'Веб-камера';

  @override
  String get webcamMirror => 'Зеркало';

  @override
  String get webcamFront => 'Передняя камера';

  @override
  String get webcamBack => 'Задняя камера';

  @override
  String webcamNumbered(int number) {
    return 'Камера $number';
  }

  @override
  String get webcamSession => 'Этот сеанс';

  @override
  String get webcamSessionEmpty => 'Поднесите код к камере: он появится здесь.';

  @override
  String get webcamClear => 'Очистить сеанс';

  @override
  String get webcamAdded => 'Добавлен';

  @override
  String get scanMode => 'Режим';

  @override
  String get scanModeSingle => 'Обычный';

  @override
  String get scanModeBatch => 'Пакет';

  @override
  String batchFolder(String date) {
    return 'Пакет, $date';
  }

  @override
  String batchSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кода сохранены в Историю',
      many: '$count кодов сохранены в Историю',
      few: '$count кода сохранены в Историю',
      one: '$count код сохранён в Историю',
    );
    return '$_temp0';
  }

  @override
  String get back => 'Назад';

  @override
  String get resultTitle => 'Результат';

  @override
  String get settingsAppearance => 'Оформление';

  @override
  String get settingsLanguage => 'Язык';

  @override
  String languageSystem(String language) {
    return 'Как в системе · $language';
  }

  @override
  String get settingsDebug => 'Отладка';

  @override
  String get settingsComponents => 'Компоненты';

  @override
  String get settingsComponentsDetail => 'Все компоненты, для сверки с макетом';

  @override
  String get settingsScanning => 'Сканирование';

  @override
  String get settingsSound => 'Звук';

  @override
  String get settingsTone => 'Сигнал';

  @override
  String get toneClassic => 'Классический сканер';

  @override
  String get toneSoft => 'Мягкий';

  @override
  String get toneChirp => 'Восходящий';

  @override
  String get toneTwice => 'Двойной';

  @override
  String get toneBlip => 'Короткий';

  @override
  String get toneBuzz => 'Ошибка';

  @override
  String get settingsVibration => 'Вибрация';

  @override
  String get settingsNoVibration => 'Это устройство не вибрирует';

  @override
  String get settingsAfterScan => 'После сканирования';

  @override
  String get afterScanResult => 'Показать карточку';

  @override
  String get afterScanOpenPage => 'Открыть страницу кода';

  @override
  String get afterScanOpenLinks => 'Сразу открывать ссылки';

  @override
  String get settingsRepeat => 'Тот же код снова';

  @override
  String get settingsCopy => 'Копировать каждый код';

  @override
  String get settingsCopyDetail => 'Сразу после чтения';

  @override
  String repeatSkip(String duration) {
    return 'Пропускать $duration';
  }

  @override
  String durationSeconds(int count) {
    return '$count с';
  }

  @override
  String durationMinutes(int count) {
    return '$count мин';
  }

  @override
  String get importReadFrom => 'Читать коды из';

  @override
  String get importPhotos => 'Фото';

  @override
  String get importPhotosDetail => 'Одно или несколько сразу';

  @override
  String get importFiles => 'Файлы';

  @override
  String get importFilesDetail => 'Картинки и PDF, все страницы';

  @override
  String get importClipboard => 'Буфер обмена';

  @override
  String get importClipboardDetail => 'Скопированная картинка или текст';

  @override
  String get importDropHint =>
      'На планшете и компьютере файлы можно перетащить в любое место приложения.';

  @override
  String get importClipboardEmpty => 'В буфере обмена нет картинки или текста';

  @override
  String get importOpenFiles => 'Открыть файлы';

  @override
  String get importPaste => 'Вставить';

  @override
  String get importStop => 'Стоп';

  @override
  String get importFoundSoFar => 'Найдено';

  @override
  String get importCopyAll => 'Копировать все';

  @override
  String get importShareAll => 'Поделиться всеми';

  @override
  String get importCopied => 'Скопировано';

  @override
  String get importSaved => 'Сохранено в Историю.';

  @override
  String get importColCode => 'Код';

  @override
  String get importColKind => 'Вид';

  @override
  String get importColFormat => 'Формат';

  @override
  String get importColWhere => 'Где';

  @override
  String get importStopped => 'Остановлено: найденные коды сохранены.';

  @override
  String get importAllPages => 'Все страницы';

  @override
  String get importWithCodes => 'С кодами';

  @override
  String get importNoCodePhoto => 'На этом фото код не найден';

  @override
  String get importNoCodePhotoWhy =>
      'Если он есть, он может быть слишком мелким, размытым или обрезанным.';

  @override
  String get importNoCodes => 'Коды не найдены';

  @override
  String get importTipSharper => 'Резче';

  @override
  String get importTipSharperDetail =>
      'Держите неподвижно или коснитесь кода перед снимком';

  @override
  String get importTipCloser => 'Ближе';

  @override
  String get importTipCloserDetail =>
      'Код должен занимать примерно треть кадра';

  @override
  String get importTipLight => 'Ровный свет';

  @override
  String get importTipLightDetail => 'Без бликов на глянце и экранах';

  @override
  String get importAnotherPhoto => 'Другое фото';

  @override
  String get importOtherFiles => 'Другие файлы';

  @override
  String get importPassword => 'Пароль';

  @override
  String get importPasswordBody =>
      'Введите его, чтобы прочитать коды. Он используется один раз и не сохраняется.';

  @override
  String get importPasswordWrong => 'Неверный пароль. Попробуйте ещё раз.';

  @override
  String get importOpen => 'Открыть';

  @override
  String get importSkipFile => 'Пропустить файл';

  @override
  String get importDropRelease => 'Отпустите, чтобы прочитать файлы';

  @override
  String importReading(String file) {
    return 'Читаю $file';
  }

  @override
  String importReadingPage(int page, int count) {
    return 'Страница $page из $count';
  }

  @override
  String importAbout(String duration) {
    return 'Около $duration';
  }

  @override
  String importSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пока $count кода',
      many: 'Пока $count кодов',
      few: 'Пока $count кода',
      one: 'Пока $count код',
      zero: 'Пока кодов нет',
    );
    return '$_temp0';
  }

  @override
  String importCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кода',
      many: '$count кодов',
      few: '$count кода',
      one: '$count код',
    );
    return '$_temp0';
  }

  @override
  String importFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файла',
      many: '$count файлов',
      few: '$count файла',
      one: '$count файл',
    );
    return '$_temp0';
  }

  @override
  String importPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count страницы',
      many: '$count страниц',
      few: '$count страницы',
      one: '$count страница',
    );
    return '$_temp0';
  }

  @override
  String importCodesOnPages(String codes, String pages) {
    return '$codes на $pages';
  }

  @override
  String importCodesInFiles(String codes, String files) {
    return '$codes в $files';
  }

  @override
  String importPage(int page) {
    return 'Страница $page';
  }

  @override
  String importWhere(String file, int page) {
    return '$file · с. $page';
  }

  @override
  String importShowCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Показать $count кода',
      many: 'Показать $count кодов',
      few: 'Показать $count кода',
      one: 'Показать $count код',
    );
    return '$_temp0';
  }

  @override
  String importSavedFolder(String folder) {
    return 'Сохранено в Историю, в папку «$folder».';
  }

  @override
  String importNoCodesIn(String file) {
    return 'В $file ничего не найдено.';
  }

  @override
  String importUnreadable(String file) {
    return '$file — не картинка и не PDF, которые приложение может прочитать.';
  }

  @override
  String importLocked(String file) {
    return '$file пропущен: он защищён паролем.';
  }

  @override
  String importPasswordTitle(String file) {
    return '$file защищён паролем';
  }

  @override
  String importFolderFiles(String date) {
    return 'Файлы, $date';
  }

  @override
  String get importPhoto => 'Фото';

  @override
  String get importCrop => 'Обрезать до кода';

  @override
  String get importCropHint =>
      'Перетащите рамку на код, а угол — чтобы изменить размер';

  @override
  String get importCropRead => 'Прочитать эту часть';

  @override
  String get importCropFrame => 'Часть для чтения';

  @override
  String get importCropFrameHint =>
      'Стрелки двигают её, Shift со стрелками меняет размер';

  @override
  String get importCropNothing => 'В этой части кода нет';

  @override
  String get importCropNothingDetail =>
      'Передвиньте рамку на код и прочитайте ещё раз.';

  @override
  String importPart(String file) {
    return '$file · часть';
  }

  @override
  String get resultCopy => 'Копировать';

  @override
  String get resultValueHidden => 'скрыто';

  @override
  String get resultShare => 'Поделиться';

  @override
  String get resultShowAsCode => 'Показать кодом';

  @override
  String get resultEditCopy => 'Изменить копию';

  @override
  String get resultSearch => 'Искать';

  @override
  String get resultSearchWeb => 'Искать в интернете';

  @override
  String get resultOpen => 'Открыть';

  @override
  String resultOpenIn(String service) {
    return 'Открыть в $service';
  }

  @override
  String get resultOpenAnyway => 'Всё равно открыть';

  @override
  String get resultOpenFailed => 'Здесь нечем это открыть';

  @override
  String get resultCopyAddress => 'Копировать адрес';

  @override
  String get resultLinkSafe => 'Похоже, открывать безопасно';

  @override
  String get resultLinkEncrypted => 'Защищённое соединение';

  @override
  String get resultLinkHttps => 'Адрес начинается с https';

  @override
  String get resultLinkEncryptedNotWho =>
      'Шифрование ничего не говорит о том, чей это сайт';

  @override
  String get resultLinkHttp => 'Открывается без https';

  @override
  String get resultLinkHttpDetail =>
      'Другие в той же сети увидят, что вы вводите';

  @override
  String get resultLinkNotEncrypted => 'Без шифрования';

  @override
  String get resultLinkPlainLetters => 'В адресе обычные буквы';

  @override
  String get resultLinkPlainLettersDetail =>
      'Нет букв, которые лишь похожи на другие';

  @override
  String get resultLinkOneAlphabet => 'Нет похожих букв из других алфавитов';

  @override
  String resultLinkOpensAs(String address) {
    return 'Браузер откроет его как $address';
  }

  @override
  String get resultLinkUnshorten => 'Узнать, куда ведёт';

  @override
  String resultLinkUnshortenDetail(String host) {
    return 'Спрашивает $host, не открывая страницу';
  }

  @override
  String get resultLinkSafeBrowsing => 'Google Safe Browsing';

  @override
  String get resultLinkSafeBrowsingDetail =>
      'Не проверено: адрес уходит в Google';

  @override
  String get resultLinkShort => 'Короткая ссылка скрывает, куда ведёт';

  @override
  String get resultLinkDeceptive => 'Адрес не тот, каким кажется';

  @override
  String get resultScriptCyrillic => 'кириллическая';

  @override
  String get resultScriptGreek => 'греческая';

  @override
  String get resultScriptArmenian => 'армянская';

  @override
  String get resultScriptOther => 'иноязычная';

  @override
  String resultLinkLookalikeLetter(String letter, String script, String latin) {
    return '«$letter» — $script буква, а не латинская «$latin»';
  }

  @override
  String resultLinkMixedLetter(String letter, String script) {
    return '«$letter» — $script буква среди латинских';
  }

  @override
  String resultLinkLookalikeWord(String word, String script) {
    return 'В «$word» каждая буква — $script, а не латинская';
  }

  @override
  String resultLinkRealAddress(String address) {
    return 'Настоящий адрес — $address';
  }

  @override
  String resultLinkUserInfo(String host, String name) {
    return 'Откроется $host, а не $name';
  }

  @override
  String get resultLinkUserInfoDetail =>
      'То, что стоит до @ в адресе, — просто имя';

  @override
  String get resultCopyPassword => 'Копировать пароль';

  @override
  String get resultCopyNetwork => 'Копировать имя сети';

  @override
  String get resultWifiJoin => 'Подключиться';

  @override
  String get resultWifiConnected => 'Подключено';

  @override
  String resultWifiConnectedTo(String network) {
    return 'Подключено к $network';
  }

  @override
  String resultWifiShareText(String network, String password) {
    return 'Wi‑Fi $network, пароль $password';
  }

  @override
  String get resultWifiJoinFailed =>
      'Не удалось подключиться. Скопируйте пароль и подключитесь в настройках системы.';

  @override
  String get resultWifiWeb =>
      'Браузер не может подключиться к сети. Скопируйте пароль или отсканируйте код приложением на телефоне.';

  @override
  String get resultWifiManual =>
      'Подключитесь в настройках Wi‑Fi системы, сначала скопировав пароль.';

  @override
  String get resultNetwork => 'Сеть';

  @override
  String get resultPassword => 'Пароль';

  @override
  String get resultSecurity => 'Защита';

  @override
  String get resultHidden => 'Скрытая';

  @override
  String get resultYes => 'Да';

  @override
  String get resultNo => 'Нет';

  @override
  String get resultAddContact => 'Добавить в контакты';

  @override
  String get resultCall => 'Позвонить';

  @override
  String get resultMessage => 'Написать';

  @override
  String get resultContactNote =>
      'Ничего не добавится, пока вы не нажмёте «Добавить»: карточка откроется в Контактах для проверки.';

  @override
  String get resultAddEvent => 'Добавить в календарь';

  @override
  String get resultWriteEmail => 'Написать письмо';

  @override
  String get resultTo => 'Кому';

  @override
  String get resultSubject => 'Тема';

  @override
  String get resultMessageText => 'Сообщение';

  @override
  String get resultWriteMessage => 'Написать сообщение';

  @override
  String get resultOpenMaps => 'Открыть на карте';

  @override
  String get resultLatitude => 'Широта';

  @override
  String get resultLongitude => 'Долгота';

  @override
  String get resultAltitude => 'Высота';

  @override
  String resultMetres(String value) {
    return '$value м';
  }

  @override
  String get resultQuery => 'Поиск';

  @override
  String get resultGeoNote => 'Карта не загружается, пока вы не попросите.';

  @override
  String get resultCopyAmount => 'Копировать сумму';

  @override
  String get resultCopyReference => 'Копировать референс';

  @override
  String get resultCorrespondentAccount => 'Корр. счёт';

  @override
  String get resultAmount => 'Сумма';

  @override
  String get resultCurrency => 'Валюта';

  @override
  String get resultCopyDetails => 'Копировать реквизиты';

  @override
  String get resultPayUpi => 'Оплатить через UPI';

  @override
  String get resultCopyPix => 'Копировать код Pix';

  @override
  String get resultDue => 'Оплатить до';

  @override
  String get resultPaymentNote =>
      'ZXScanner никогда не платит сам. Он читает реквизиты и передаёт их приложению банка.';

  @override
  String get resultPaymentProblems => 'Проверьте реквизиты перед оплатой';

  @override
  String get resultPaymentAddsUp => 'Реквизиты сходятся';

  @override
  String get resultIbanRight => 'Контрольная сумма IBAN верна';

  @override
  String get resultUpiRight => 'UPI ID записан верно';

  @override
  String get resultAmountRead => 'Сумма и валюта прочитаны';

  @override
  String resultIssueEmpty(String field) {
    return 'Нет поля «$field»';
  }

  @override
  String resultIssueChecksum(String field) {
    return '$field: контрольные цифры не сходятся';
  }

  @override
  String resultIssueTooLong(String field) {
    return '$field: слишком длинно';
  }

  @override
  String resultIssueRange(String field) {
    return '$field: вне допустимого диапазона';
  }

  @override
  String resultIssueConflict(String field) {
    return '$field: не сочетается с другими реквизитами';
  }

  @override
  String resultIssueInvalid(String field) {
    return '$field: неверное значение';
  }

  @override
  String get resultAddAuthenticator => 'Добавить в аутентификатор';

  @override
  String get resultAlgorithm => 'Алгоритм';

  @override
  String resultOtpNote(String who) {
    return 'Это секрет: в Истории остаётся только $who и аккаунт, сам секрет — никогда.';
  }

  @override
  String get resultOtpNotKept =>
      'В Истории сохранено только, для кого этот код, — без секрета. Отсканируйте код снова, чтобы добавить его в аутентификатор.';

  @override
  String get resultCopyCode => 'Копировать код';

  @override
  String get resultSmdp => 'Адрес SM-DP+';

  @override
  String get resultActivationCode => 'Код активации';

  @override
  String get resultEsimNote =>
      'Чтобы добавить eSIM, откройте её настройки на телефоне и вставьте или отсканируйте там этот код.';

  @override
  String get resultOpenWallet => 'Открыть кошелёк';

  @override
  String get resultLabel => 'Метка';

  @override
  String get resultCryptoNote =>
      'Проверьте адрес ещё раз в кошельке: платёж нельзя отменить.';

  @override
  String get resultDppNote =>
      'Добавьте устройство в настройках Wi‑Fi системы — они сами сканируют этот код.';

  @override
  String get resultSmartHomeNote =>
      'Добавьте устройство в приложении умного дома — оно само сканирует этот код.';

  @override
  String get resultCopyBooking => 'Копировать бронь';

  @override
  String get resultFlightStatus => 'Статус рейса';

  @override
  String get resultFlight => 'Рейс';

  @override
  String get resultLicenseHidden =>
      'Имя и дата рождения скрыты, пока вы не попросите; в Историю не сохраняются';

  @override
  String get resultShowAll => 'Показать всё';

  @override
  String get resultName => 'Имя';

  @override
  String get resultIssued => 'Выдано';

  @override
  String get resultLicenseNotKept =>
      'Водительские права никогда не сохраняются в Истории.';

  @override
  String get resultRegion => 'Регион';

  @override
  String get resultCheckDigitUnused =>
      'Не сходится: вне Северной Америки часто не используется';

  @override
  String get resultCheckDigitWrong => 'Неверная';

  @override
  String get resultOnlineOff => 'Онлайн-сведения выключены';

  @override
  String resultOnlineSends(String service) {
    return 'Когда они включены, отправляется только номер — в $service.';
  }

  @override
  String get resultPrefix => 'Префикс';

  @override
  String get resultPrefixDetail => 'Где выдан номер, а не где сделан товар';

  @override
  String resultExpiredOn(String date) {
    return 'Срок истёк $date';
  }

  @override
  String get resultExpiredDetail =>
      'Срок годности прошёл: проверьте перед использованием.';

  @override
  String get resultCopyFields => 'Копировать поля';

  @override
  String get resultCopyBytes => 'Копировать байты';

  @override
  String get resultSaveFile => 'Сохранить файл';

  @override
  String get resultAsRead => 'Как прочитано';

  @override
  String get resultFavouriteAdd => 'Добавить в избранное';

  @override
  String get resultFavouriteRemove => 'Убрать из избранного';

  @override
  String get resultScanned => 'Отсканирован';

  @override
  String get resultCreated => 'Создан';

  @override
  String get resultOnline => 'Онлайн';

  @override
  String get resultFromCamera => 'Камера';

  @override
  String get resultFromImage => 'Изображение';

  @override
  String get resultFromPdf => 'PDF';

  @override
  String get resultFromScreen => 'Область экрана';

  @override
  String get resultFromShared => 'Отправлено в приложение';

  @override
  String get resultFromCreated => 'Сделан в «Создании»';

  @override
  String get resultFromImported => 'Из файла экспорта';

  @override
  String get resultFolder => 'Папка';

  @override
  String get resultTags => 'Теги';

  @override
  String get resultPlace => 'Где отсканирован';

  @override
  String get resultDetails => 'Технические детали';

  @override
  String get resultDetailsHint => 'Формат, коррекция ошибок, байты';

  @override
  String get resultMissing => 'Этого кода больше нет в Истории.';

  @override
  String get resultContent => 'Содержимое';

  @override
  String get resultVersion => 'Версия';

  @override
  String get resultMask => 'Маска';

  @override
  String get resultMaskDetail =>
      'Узор поверх модулей, 0–7: генераторы выбирают его по-своему, поэтому один и тот же текст может выглядеть по-разному';

  @override
  String get createMask => 'Маска';

  @override
  String get createMaskAuto => 'Авто';

  @override
  String createMaskNumber(int number) {
    return 'Маска $number';
  }

  @override
  String get createMaskDetail =>
      'Узор поверх модулей. С любой маской код читается одинаково';

  @override
  String createMaskAutoChose(int number) {
    return 'Авто выбрал маску $number: с ней модули распределены ровнее всего';
  }

  @override
  String get resultEcLevel => 'Коррекция ошибок';

  @override
  String get resultTurned => 'Поворот';

  @override
  String get resultMirrored => 'Зеркально';

  @override
  String get resultInverted => 'Инвертированные цвета';

  @override
  String get resultSequence => 'Составной код';

  @override
  String resultSequencePart(int index, int count) {
    return 'Часть $index из $count';
  }

  @override
  String get resultAimId => 'AIM ID';

  @override
  String get resultAimDetail => 'По нему сканеры и ПЛК различают форматы';

  @override
  String get resultRead => 'Прочитан';

  @override
  String get resultDetailsNotKept =>
      'История хранит только формат и текст этого кода: версия и коррекция ошибок не сохранены.';

  @override
  String get resultCopyText => 'Копировать текст';

  @override
  String get resultBatchEmpty => 'В этой папке нет кодов.';

  @override
  String get resultBatchFoot => 'Нажмите на код, чтобы открыть его страницу';

  @override
  String get historyOpenBatch => 'Открыть как пакет';

  @override
  String get resultClose => 'Закрыть';

  @override
  String resultToday(String time) {
    return 'Сегодня, $time';
  }

  @override
  String resultYesterday(String time) {
    return 'Вчера, $time';
  }

  @override
  String resultBytes(int count) {
    return 'Байты · $count';
  }

  @override
  String resultExpiresIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Истекает через $count дней',
      few: 'Истекает через $count дня',
      one: 'Истекает через $count день',
      zero: 'Истекает сегодня',
    );
    return '$_temp0';
  }

  @override
  String resultCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кодов',
      few: '$count кода',
      one: '$count код',
    );
    return '$_temp0';
  }

  @override
  String resultScans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сканов',
      few: '$count скана',
      one: '$count скан',
    );
    return '$_temp0';
  }

  @override
  String get historySearchHint => 'Поиск по кодам, заметкам и тегам';

  @override
  String get historyClearSearch => 'Очистить поиск';

  @override
  String get historyCancel => 'Отменить';

  @override
  String get historySelect => 'Выбрать';

  @override
  String get historySelectAll => 'Выбрать все';

  @override
  String get historyDone => 'Готово';

  @override
  String historySelected(int count) {
    return 'Выбрано: $count';
  }

  @override
  String get historyClearSelection => 'Снять выбор';

  @override
  String get historyToday => 'Сегодня';

  @override
  String get historyYesterday => 'Вчера';

  @override
  String get historyFolders => 'Папки';

  @override
  String get historyFavourites => 'Избранное';

  @override
  String get historyLinks => 'Ссылки';

  @override
  String get historyWifi => 'Wi‑Fi';

  @override
  String get historyProducts => 'Товары';

  @override
  String get historyCreated => 'Созданные';

  @override
  String get historyAll => 'Все';

  @override
  String get historyFilters => 'Фильтры';

  @override
  String historyFiltersOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'включено $count',
      many: 'включено $count',
      few: 'включено $count',
      one: 'включён $count',
      zero: 'ни один не включён',
    );
    return '$_temp0';
  }

  @override
  String historyRepeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Отсканирован $count раза',
      many: 'Отсканирован $count раз',
      few: 'Отсканирован $count раза',
      one: 'Отсканирован $count раз',
    );
    return '$_temp0';
  }

  @override
  String get historyFavourite => 'В избранном';

  @override
  String get historyKind => 'Вид';

  @override
  String get historyMoreKinds => 'Ещё виды';

  @override
  String get historySource => 'Источник';

  @override
  String get historySourceAny => 'Любой';

  @override
  String get historySourceCamera => 'Камера';

  @override
  String get historySourceFile => 'Файл';

  @override
  String get historyWhen => 'Когда';

  @override
  String get historyAnyTime => 'За всё время';

  @override
  String get historyLast7Days => 'За 7 дней';

  @override
  String get historyLast30Days => 'За 30 дней';

  @override
  String get historyPickDates => 'Выбрать даты…';

  @override
  String get historyChangeDates => 'Изменить даты';

  @override
  String get historyFolder => 'Папка';

  @override
  String get historyAnyFolder => 'Любая папка';

  @override
  String get historyNoFolder => 'Без папки';

  @override
  String get historyFavouritesOnly => 'Только избранное';

  @override
  String get historyWithNote => 'С заметкой';

  @override
  String get historyReset => 'Сбросить';

  @override
  String historyShowCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Показать $count кода',
      many: 'Показать $count кодов',
      few: 'Показать $count кода',
      one: 'Показать $count код',
      zero: 'Нет кодов',
    );
    return '$_temp0';
  }

  @override
  String get historyExport => 'Экспорт';

  @override
  String get historyMove => 'Переместить';

  @override
  String get historyTag => 'Тег';

  @override
  String get historyDelete => 'Удалить';

  @override
  String historyDeleted(String title) {
    return '$title удалён';
  }

  @override
  String historyDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалено $count кода',
      many: 'Удалено $count кодов',
      few: 'Удалено $count кода',
      one: 'Удалён $count код',
    );
    return '$_temp0';
  }

  @override
  String get historyUndo => 'Отменить';

  @override
  String get historyAddFavourite => 'В избранное';

  @override
  String get historyRemoveFavourite => 'Убрать из избранного';

  @override
  String historyMovedTo(String folder) {
    return 'Перемещено в «$folder»';
  }

  @override
  String get historyMovedOut => 'Убрано из папки';

  @override
  String historyTagged(String tag) {
    return 'Добавлен тег #$tag';
  }

  @override
  String get historyEmptyTitle => 'Пока пусто';

  @override
  String get historyEmptyBody =>
      'Здесь появятся коды, которые вы отсканируете или создадите, новые сверху. Они хранятся на этом устройстве.';

  @override
  String get historyScanCode => 'Сканировать код';

  @override
  String get historyCreateOne => 'Создать';

  @override
  String historyNoMatch(String query) {
    return 'Нет кодов по запросу «$query»';
  }

  @override
  String get historyNoMatchFilters => 'Нет кодов под эти фильтры';

  @override
  String get historyNoMatchBody => 'Поиск идёт по кодам, заметкам и тегам.';

  @override
  String historyFiltersAreOn(int count, String filters) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Включено $count фильтра: $filters.',
      many: 'Включено $count фильтров: $filters.',
      few: 'Включено $count фильтра: $filters.',
      one: 'Включён $count фильтр: $filters.',
    );
    return '$_temp0';
  }

  @override
  String get historyClearFilters => 'Сбросить фильтры';

  @override
  String get historyFoldersAndTags => 'Папки и теги';

  @override
  String get historyTags => 'Теги';

  @override
  String get historyNewFolder => 'Новая папка';

  @override
  String get historyNewTag => 'Новый тег';

  @override
  String get historyName => 'Название';

  @override
  String get historyCreate => 'Создать';

  @override
  String get historySave => 'Сохранить';

  @override
  String get historyRename => 'Переименовать';

  @override
  String get historyDeleteFolderDetail =>
      'Её коды останутся в Истории, вне папок.';

  @override
  String get historyDeleteTagDetail => 'Коды останутся, уйдёт только тег.';

  @override
  String get historyFoldersNote =>
      'Код лежит в одной папке и может нести сколько угодно тегов. Список для check-in — это папка, коды в которой — билеты.';

  @override
  String get historyNoTags => 'Тегов пока нет: добавьте их коду в его заметке.';

  @override
  String historyCodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кода',
      many: '$count кодов',
      few: '$count кода',
      one: '$count код',
    );
    return '$_temp0';
  }

  @override
  String get historyNoteTitle => 'Заметка, папка и теги';

  @override
  String get historyNote => 'Заметка';

  @override
  String get historyNoteHint => 'Добавьте заметку';

  @override
  String get historyAddTag => 'Добавить тег';

  @override
  String historyRemoveTag(String tag) {
    return 'Убрать $tag';
  }

  @override
  String get historyKeepPlace => 'Сохранять место';

  @override
  String get historyPlaceSaved =>
      'Сохранено, когда в Настройках было включено «Сохранять место»';

  @override
  String get historyOriginCamera => 'Камера';

  @override
  String get historyOriginImage => 'Изображение';

  @override
  String get historyOriginPdf => 'PDF';

  @override
  String get historyOriginScreen => 'Область экрана';

  @override
  String get historyOriginShared => 'Отправлено в приложение';

  @override
  String get historyOriginCreated => 'Создан';

  @override
  String get historyOriginImported => 'Импортирован';

  @override
  String historyDayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get historyCode => 'Код';

  @override
  String get historyFormat => 'Формат';

  @override
  String get historyActions => 'Действия';

  @override
  String get historyMoveTo => 'Переместить в';

  @override
  String get historyTagWith => 'Поставить тег';

  @override
  String get historySwipeHint =>
      'Смахните влево, чтобы удалить, вправо — чтобы добавить в избранное';

  @override
  String get settingsCodesToRead => 'Какие коды читать';

  @override
  String settingsCodesAll(int count) {
    return 'Все $count';
  }

  @override
  String settingsCodesSome(int count, int total) {
    return '$count из $total';
  }

  @override
  String get settingsTheme => 'Тема';

  @override
  String get settingsThemeSystem => 'Системная';

  @override
  String get settingsThemeLight => 'Светлая';

  @override
  String get settingsThemeDark => 'Тёмная';

  @override
  String get settingsAccent => 'Акцент';

  @override
  String get settingsAccentMint => 'Мятный';

  @override
  String get settingsAccentBlue => 'Синий';

  @override
  String get settingsAccentViolet => 'Фиолетовый';

  @override
  String get settingsAccentCoral => 'Коралловый';

  @override
  String get settingsAccentPink => 'Розовый';

  @override
  String get settingsPrivacyData => 'Конфиденциальность и данные';

  @override
  String get settingsOnline => 'Онлайн-функции';

  @override
  String get settingsOnlineAllOff => 'Все выключены';

  @override
  String settingsOnlineSomeOn(int count) {
    return 'Включено: $count';
  }

  @override
  String get settingsPrivacy => 'Конфиденциальность и блокировка';

  @override
  String get settingsAboutApp => 'О приложении';

  @override
  String settingsAboutVersionLine(String version) {
    return '$version · бесплатно и с открытым кодом';
  }

  @override
  String get settingsMadeWith => 'Сделано на flutter_zxing';

  @override
  String get settingsMadeWithDetail =>
      'Читает и создаёт коды на движке zxing-cpp';

  @override
  String get settingsFormatsWhich => 'Какие коды';

  @override
  String get settingsFormatsAll => 'Все';

  @override
  String get settingsFormatsOnly => 'Только эти';

  @override
  String get settingsFormats2d => '2D-коды';

  @override
  String get settingsFormats1d => 'Штрихкоды';

  @override
  String get settingsFormatsAlso => 'Ещё';

  @override
  String get settingsFormatsInverted => 'Светлые коды на тёмном';

  @override
  String get settingsFormatsInvertedDetail => 'Читает коды в обратных цветах';

  @override
  String get settingsFormatsMirrored => 'Зеркальные коды';

  @override
  String get settingsFormatsMirroredDetail => 'Через стекло или в зеркале';

  @override
  String get settingsFormatsNote =>
      'Меньше видов — чуть быстрее и меньше ложных срабатываний на печатном тексте. Фото и файлы всегда проверяются на все виды.';

  @override
  String settingsFormatsTotal(int kinds, int formats) {
    String _temp0 = intl.Intl.pluralLogic(
      kinds,
      locale: localeName,
      other: '$kinds вида',
      many: '$kinds видов',
      few: '$kinds вида',
      one: '$kinds вид',
    );
    String _temp1 = intl.Intl.pluralLogic(
      formats,
      locale: localeName,
      other: '$formats формата',
      many: '$formats форматов',
      few: '$formats формата',
      one: '$formats формат',
    );
    return 'Читает $_temp0, $_temp1';
  }

  @override
  String get settingsOnlineHeadline => 'Выключены, пока вы их не включите';

  @override
  String get settingsOnlineIntro =>
      'Если функция выключена, на странице результата есть кнопка, которая спросит один раз. У ZXScanner нет своих серверов.';

  @override
  String get settingsOnlineLinks => 'Ссылки';

  @override
  String get settingsOnlineSafeBrowsing => 'Проверять через Safe Browsing';

  @override
  String get settingsOnlineSafeBrowsingDetail =>
      'Отправляет ссылку в Google, прежде чем вы её откроете';

  @override
  String get settingsOnlineShortLinks =>
      'Показывать, куда ведут короткие ссылки';

  @override
  String get settingsOnlineShortLinksDetail =>
      'Переходит по bit.ly и похожим ссылкам, не открывая их';

  @override
  String get settingsOnlineFacts => 'Сведения по номеру';

  @override
  String get settingsOnlineProducts => 'Товары';

  @override
  String get settingsOnlineProductsDetail =>
      'Open Food Facts и Open Beauty Facts, по штрихкоду';

  @override
  String get settingsOnlineBooks => 'Книги';

  @override
  String get settingsOnlineBooksDetail =>
      'Open Library, затем Google Books, по ISBN';

  @override
  String get settingsOnlineVehicles => 'Автомобили';

  @override
  String get settingsOnlineVehiclesDetail => 'NHTSA vPIC, по VIN';

  @override
  String get settingsOnlineFoot =>
      'Сканированию, Истории и Созданию интернет не нужен.';

  @override
  String get settingsOnlinePdf => 'PDF';

  @override
  String get pdfFontTitle => 'Шрифт для PDF';

  @override
  String pdfFontMissing(int kb) {
    return 'Кириллица и армянские буквы в PDF. Около $kb КБ с khoren.dev';
  }

  @override
  String pdfFontSaved(int kb) {
    return 'Загружен, $kb КБ: в PDF видны кириллица и армянские буквы';
  }

  @override
  String get pdfFontDownloading => 'Загрузка…';

  @override
  String get pdfFontDownload => 'Загрузить';

  @override
  String get pdfFontDelete => 'Удалить';

  @override
  String get pdfFontAskTitle => 'Загрузить шрифт для PDF?';

  @override
  String pdfFontAskBody(int kb) {
    return 'Во встроенных шрифтах PDF нет кириллицы и армянских букв, поэтому они печатаются как ?. ZXScanner может загрузить для них шрифт ($kb КБ) с khoren.dev, сайта своей библиотеки, и хранить его на устройстве. Запрашивается только шрифт: ничего о вас и ваших кодах не отправляется.';
  }

  @override
  String get pdfFontFailed => 'Не удалось загрузить шрифт';

  @override
  String get settingsPrivacyKeeps => 'Что хранит История';

  @override
  String get accessSection => 'Доступ';

  @override
  String get accessCamera => 'Камера';

  @override
  String get accessPhotos => 'Фото';

  @override
  String get accessLocation => 'Геопозиция';

  @override
  String get accessLocationDetail =>
      'Запрашивается, только когда включено «Сохранять место»';

  @override
  String get accessPhotosSave =>
      'Только чтобы сохранять коды в Фото; для выбора фото доступ не нужен';

  @override
  String get accessPhotosPicker =>
      'Приложение видит только выбранные вами фото';

  @override
  String get accessInBrowser => 'Меняется в настройках сайта в браузере';

  @override
  String get accessAllowed => 'Разрешено';

  @override
  String get accessNotAsked => 'Не запрошено';

  @override
  String get accessNotAllowed => 'Не разрешено';

  @override
  String get accessServiceOff => 'Выключена на устройстве';

  @override
  String get accessNotNeeded => 'Не нужен';

  @override
  String get settingsKeep => 'Хранить коды';

  @override
  String get settingsKeepDetail =>
      'Более старые удаляются; избранное и Мои коды остаются';

  @override
  String get settingsKeepSynced =>
      'Синхронизация включена: коды хранятся, пока вы их не удалите';

  @override
  String get settingsKeepForever => 'Всегда';

  @override
  String get settingsKeepYear => '1 год';

  @override
  String get settingsKeepMonths3 => '3 месяца';

  @override
  String get settingsKeepMonth => '1 месяц';

  @override
  String get settingsKeepWeek => '1 неделя';

  @override
  String get settingsImages => 'Картинки кодов';

  @override
  String get settingsImagesDetail =>
      'Только сам код, как его отсканировали; выключение их удаляет';

  @override
  String get settingsPlace => 'Сохранять место';

  @override
  String get settingsPlaceDetail =>
      'Запрашивает местоположение, только когда включено';

  @override
  String get placeDeniedTitle => 'Доступ к местоположению не разрешён';

  @override
  String get placeDeniedBody =>
      'ZXScanner не может узнать ваше местоположение, поэтому «Сохранять место» остаётся выключенным. Разрешить доступ можно в Настройках — только пока приложение используется.';

  @override
  String get placeServiceOffTitle => 'Службы геолокации выключены';

  @override
  String get placeServiceOffBody =>
      'Включите службы геолокации в Настройках, чтобы сохранять место каждого сканирования.';

  @override
  String get placeUnavailable =>
      'Это устройство не может определить своё местоположение';

  @override
  String get placeTurnedOff =>
      '«Сохранять место» выключено: ZXScanner больше не может узнать ваше местоположение';

  @override
  String get settingsClear => 'Очистить историю';

  @override
  String get settingsClearTitle => 'Очистить историю?';

  @override
  String get settingsClearBody =>
      'Все отсканированные и созданные коды будут удалены из Истории на этом устройстве.';

  @override
  String get settingsClearConfirm => 'Очистить';

  @override
  String get settingsCancel => 'Отмена';

  @override
  String get settingsCleared => 'История очищена';

  @override
  String get settingsPrivacyNote =>
      'Без аккаунтов, рекламы и слежки. Ничего не покидает устройство, пока вы не включите онлайн-функцию или синхронизацию.';

  @override
  String get settingsAboutDescription =>
      'Бесплатный сканер и генератор штрихкодов и QR-кодов. Без рекламы, аккаунта и слежки.';

  @override
  String get settingsMadeWithAbout =>
      'Flutter-пакет с открытым кодом, который читает и создаёт здесь каждый код, на движке zxing-cpp';

  @override
  String get settingsSourceCode => 'Исходный код';

  @override
  String get settingsSourceCodeDetail => 'Открытый код на GitHub, лицензия MIT';

  @override
  String get settingsPrivacyPolicy => 'Политика конфиденциальности';

  @override
  String get settingsPrivacyPolicyDetail =>
      'Что остаётся на устройстве и что его покидает';

  @override
  String get settingsLicences => 'Лицензии открытого ПО';

  @override
  String get settingsOnboardingSkip => 'Пропустить';

  @override
  String get settingsOnboardingContinue => 'Продолжить';

  @override
  String get settingsOnboardingStart => 'Начать';

  @override
  String settingsOnboardingStep(int step, int total) {
    return 'Шаг $step из $total';
  }

  @override
  String get settingsOnboardingWelcome => 'Сканируйте и создавайте любые коды';

  @override
  String get settingsOnboardingWelcomeBody =>
      'QR, штрихкоды, билеты, платежи и Wi‑Fi. Бесплатно, без рекламы и аккаунта.';

  @override
  String get settingsOnboardingPrivate => 'Ваши коды — ваши';

  @override
  String get settingsOnboardingPrivateBody =>
      'То, что вы сканируете и создаёте, остаётся у вас.';

  @override
  String get settingsOnboardingDevice => 'История остаётся на этом устройстве';

  @override
  String get settingsOnboardingDeviceDetail =>
      'Синхронизация — только в ваш iCloud или Google Drive, если хотите';

  @override
  String get settingsOnboardingOffline => 'Офлайн, пока вы не решите иначе';

  @override
  String get settingsOnboardingOfflineDetail =>
      'Каждая онлайн-проверка выключена, пока вы её не включите';

  @override
  String get settingsOnboardingTracking => 'Никакой слежки';

  @override
  String get settingsOnboardingTrackingDetail =>
      'Без аккаунтов, рекламы и аналитики';

  @override
  String get settingsOnboardingCamera => 'Разрешите камеру';

  @override
  String get settingsOnboardingCameraBody =>
      'Только чтобы читать коды. Изображение с камеры не записывается, не хранится и не отправляется.';

  @override
  String get settingsOnboardingNotNow => 'Не сейчас: фото и файлы';

  @override
  String get createMyCodes => 'Мои коды';

  @override
  String get createMyCodesFirstTitle => 'Ваш Wi‑Fi или визитка в одно касание';

  @override
  String get createMyCodesFirstDetail =>
      'Покажите гостям на весь экран или с виджета на экране «Домой».';

  @override
  String get createAddCode => 'Добавить код';

  @override
  String get createNewCode => 'Новый код';

  @override
  String get createAllKinds => 'Все виды';

  @override
  String get createMadeLately => 'Недавно созданные';

  @override
  String get createInHistory => 'В Истории';

  @override
  String get createSearchKinds => 'Поиск видов и сервисов';

  @override
  String get createClearSearch => 'Очистить поиск';

  @override
  String get createNoKind => 'Ничего не нашлось';

  @override
  String createMore(int count) {
    return 'Ещё $count';
  }

  @override
  String get createReadOnlyKinds =>
      'Посадочные, права и коды умного дома только читаются: их выдают авиакомпании, государство и производители устройств.';

  @override
  String get createGroupEveryday => 'Повседневные';

  @override
  String get createGroupServices => 'Приложения и сервисы';

  @override
  String get createGroupPayments => 'Платежи';

  @override
  String get createGroupAccounts => 'Аккаунты и устройства';

  @override
  String get createGroupProducts => 'Товары';

  @override
  String get createGroupAnyData => 'Любые данные';

  @override
  String get createKindApp => 'Приложение';

  @override
  String get createKindLink => 'Ссылка';

  @override
  String get createKindText => 'Текст';

  @override
  String get createKindWifi => 'Wi‑Fi';

  @override
  String get createKindContact => 'Контакт';

  @override
  String get createKindEmail => 'Почта';

  @override
  String get createKindPhone => 'Телефон';

  @override
  String get createKindSms => 'SMS';

  @override
  String get createKindGeo => 'Место';

  @override
  String get createKindEvent => 'Событие';

  @override
  String get createKindPayment => 'Платёж';

  @override
  String get createKindSepa => 'Перевод SEPA';

  @override
  String get createKindSwiss => 'Швейцарский QR-счёт';

  @override
  String get createKindUpi => 'UPI';

  @override
  String get createKindPix => 'PIX и EMV';

  @override
  String get createKindSpayd => 'SPAYD';

  @override
  String get createKindGost => 'ГОСТ';

  @override
  String get createKindOtp => 'Аккаунт 2FA';

  @override
  String get createKindEsim => 'eSIM';

  @override
  String get createKindCrypto => 'Криптоадрес';

  @override
  String get createKindWifiDpp => 'Wi‑Fi Easy Connect';

  @override
  String get createKindProduct => 'Товар';

  @override
  String get createKindGs1 => 'GS1 с данными';

  @override
  String get createKindVin => 'VIN';

  @override
  String get createKindAnyFormat => 'Текст в любом формате';

  @override
  String get createKindFile => 'Из файла';

  @override
  String get createPreview => 'Предпросмотр';

  @override
  String get createPreviewLabel => 'Код';

  @override
  String get createFormat => 'Формат';

  @override
  String get createFillIn => 'Заполните форму';

  @override
  String createFieldsToFix(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count поля нужно исправить',
      many: '$count полей нужно исправить',
      few: '$count поля нужно исправить',
      one: '$count поле нужно исправить',
    );
    return '$_temp0';
  }

  @override
  String get createCodeAppears => 'Код появится, когда все поля будут верны.';

  @override
  String get createCannotHold => 'Этот формат не вмещает данные';

  @override
  String get createCannotHoldDetail =>
      'Сократите текст или выберите другой формат.';

  @override
  String get createMoreFormats => 'Другие форматы…';

  @override
  String get createByFormat => 'По формату';

  @override
  String get createFormatHintQrCode => 'Любой текст · ссылки, Wi-Fi, оплата';

  @override
  String get createFormatHintMicroQrCode => 'До 35 цифр · мелкие детали';

  @override
  String get createFormatHintRmqrCode => 'Короткий текст · узкие этикетки';

  @override
  String get createFormatHintDataMatrix => 'Любой текст · детали, лекарства';

  @override
  String get createFormatHintAztec => 'Любой текст · билеты, посадочные';

  @override
  String get createFormatHintAztecRune => 'Число 0–255 · метки сортировки';

  @override
  String get createFormatHintPdf417 => 'Любой текст · документы, доставка';

  @override
  String get createFormatHintCompactPdf417 => 'Любой текст · узкие этикетки';

  @override
  String get createFormatHintMicroPdf417 =>
      'Короткий текст · маленькие этикетки';

  @override
  String get createFormatHintCode128 => 'Текст · доставка, склады';

  @override
  String get createFormatHintCode39 =>
      'Заглавные, цифры · производство, пропуска';

  @override
  String get createFormatHintCode39Extended =>
      'Английский текст · производство';

  @override
  String get createFormatHintCode93 => 'Английский текст · почта, логистика';

  @override
  String get createFormatHintCodabar =>
      'Цифры между A–D · библиотеки, банки крови';

  @override
  String get createFormatHintItf => 'Цифры · коробки';

  @override
  String get createFormatHintEan13 => '12–13 цифр · товары в магазинах';

  @override
  String get createFormatHintEan8 => '7–8 цифр · мелкие товары';

  @override
  String get createFormatHintUpcA => '11–12 цифр · товары в Северной Америке';

  @override
  String get createFormatHintUpcE =>
      '6–8 цифр · мелкие товары в Северной Америке';

  @override
  String get createFormatHintIsbn => 'ISBN · книги';

  @override
  String get createFormatHintDataBarOmni => 'GTIN · свежие продукты';

  @override
  String get createFormatHintDataBarStacked => 'GTIN · маленькие упаковки';

  @override
  String get createFormatHintDataBarStackedOmni => 'GTIN · фрукты и овощи';

  @override
  String get createFormatHintDataBarLimited => 'GTIN · мелкие предметы';

  @override
  String get createFormatHintDataBarExpanded =>
      'Данные GS1 · весовые товары, купоны';

  @override
  String get createFormatHintDataBarExpandedStacked => 'Данные GS1 · купоны';

  @override
  String get createFormatHintCode32 => '8 цифр · лекарства в Италии';

  @override
  String get createFormatHintPzn => '7 цифр · лекарства в Германии';

  @override
  String get createFormatHintTelepen => 'Английский текст · библиотеки';

  @override
  String get createFormatHintDxFilmEdge => 'Номер DX · фотоплёнка';

  @override
  String get createFitTooLong => 'Слишком длинно';

  @override
  String get createFitDigits => 'Только цифры';

  @override
  String get createFitCode39 =>
      'Только заглавные латинские, цифры и - . \$ / + %';

  @override
  String get createFitAscii => 'Только английские буквы, цифры и знаки';

  @override
  String get createFitLatin1 => 'Только латинские буквы, цифры и знаки';

  @override
  String get createFitCodabar =>
      'A–D по краям, между ними цифры и - \$ : / . +';

  @override
  String get createSave => 'Сохранить';

  @override
  String get createSaveToMine => 'В Мои коды';

  @override
  String get createSaved => 'Сохранено в Историю';

  @override
  String get createAddedToMine => 'Добавлено в Мои коды';

  @override
  String createOptional(String label) {
    return '$label (необязательно)';
  }

  @override
  String get createShowPassword => 'Показать пароль';

  @override
  String get createHidePassword => 'Скрыть пароль';

  @override
  String get createMakePassword => 'Придумать надёжный пароль';

  @override
  String get createPhoneCountry => 'Код страны';

  @override
  String get createPhoneNoCountry => 'Без страны';

  @override
  String get createPhoneNoCountryDetail => 'Наберите код с +';

  @override
  String get createPhoneSearch => 'Поиск страны';

  @override
  String get createPhoneNoMatches => 'Страна не найдена';

  @override
  String get createPhoneCheck => 'Не похоже на номер этой страны';

  @override
  String get createPhoneCheckWhole =>
      'Выберите страну или наберите номер с кодом через +';

  @override
  String get createChooseFile => 'Выберите файл';

  @override
  String get createFileDetail =>
      'Его байты попадут в код: не больше нескольких КБ';

  @override
  String createFileBytes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count байта',
      many: '$count байт',
      few: '$count байта',
      one: '$count байт',
    );
    return '$_temp0';
  }

  @override
  String get createChoose => 'Выбрать';

  @override
  String get createReplace => 'Заменить';

  @override
  String get createFieldScheme => 'Система';

  @override
  String get createProblemEmpty => 'Заполните поле';

  @override
  String createProblemTooLong(int limit) {
    return 'Не больше $limit символов';
  }

  @override
  String get createProblemInvalid => 'Проверьте значение';

  @override
  String get createProblemChecksum =>
      'Контрольные цифры не сходятся. Проверьте цифры ещё раз.';

  @override
  String get createProblemOutOfRange => 'Вне допустимых пределов';

  @override
  String get createProblemConflict => 'Не сочетается с другим полем';

  @override
  String get createProblemUnsupported => 'Не поддерживается';

  @override
  String get createProblemNumber => 'Введите число';

  @override
  String get createProblemDate => 'Запишите как 2027-03-14 18:30';

  @override
  String get createFieldLinkTo => 'Ссылка на';

  @override
  String get createLinkWebsite => 'Сайт';

  @override
  String get createLinkService => 'Приложение или сервис';

  @override
  String get createFieldUrl => 'Адрес';

  @override
  String get createFieldService => 'Сервис';

  @override
  String get createFieldServiceValue => 'Телефон, имя или ID';

  @override
  String get createFieldUsername => 'Имя пользователя';

  @override
  String get createFieldServiceId => 'ID или ссылка';

  @override
  String get createFieldPlace => 'Место или адрес';

  @override
  String get createHelpWhatsAppMessage => 'Чат откроется с этим текстом.';

  @override
  String get createFieldText => 'Текст';

  @override
  String get createFieldNetwork => 'Имя сети';

  @override
  String get createFieldPassword => 'Пароль';

  @override
  String get createFieldSecurity => 'Защита';

  @override
  String get createSecurityNone => 'Нет';

  @override
  String get createFieldHidden => 'Скрытая сеть';

  @override
  String get createFieldHiddenDetail => 'Имя сети не транслируется';

  @override
  String get createFieldName => 'Имя';

  @override
  String get createFieldOrganization => 'Организация';

  @override
  String get createFieldJobTitle => 'Должность';

  @override
  String get createFieldPhone => 'Номер телефона';

  @override
  String get createFieldEmail => 'Почта';

  @override
  String get createFieldWebsite => 'Сайт';

  @override
  String get createFieldAddress => 'Адрес';

  @override
  String get createFieldNote => 'Заметка';

  @override
  String get createFieldCardFormat => 'Формат визитки';

  @override
  String get createFieldEmailTo => 'Кому';

  @override
  String get createFieldSubject => 'Тема';

  @override
  String get createFieldMessage => 'Сообщение';

  @override
  String get createFieldCallType => 'Звонок';

  @override
  String get createCallVoice => 'Телефон';

  @override
  String get createCallFaceTimeAudio => 'FaceTime аудио';

  @override
  String get createFieldLatitude => 'Широта';

  @override
  String get createFieldLongitude => 'Долгота';

  @override
  String get createFieldPlaceName => 'Название места';

  @override
  String get createFieldEventTitle => 'Название';

  @override
  String get createFieldAllDay => 'Весь день';

  @override
  String get createFieldStart => 'Начало';

  @override
  String get createFieldEnd => 'Конец';

  @override
  String get createHelpDateTime => 'Год-месяц-день и время или только день';

  @override
  String get createFieldLocation => 'Место';

  @override
  String get createFieldDescription => 'Описание';

  @override
  String get createFieldPayee => 'Получатель';

  @override
  String get createFieldAmount => 'Сумма';

  @override
  String get createFieldCreditorReference => 'Структурированная ссылка';

  @override
  String get createHelpReferenceOrText =>
      'Ссылка RF или оставьте пустым и напишите назначение ниже.';

  @override
  String get createFieldReference => 'Назначение';

  @override
  String get createFieldStreet => 'Улица';

  @override
  String get createFieldBuilding => 'Дом';

  @override
  String get createFieldPostalCode => 'Индекс';

  @override
  String get createFieldTown => 'Город';

  @override
  String get createFieldCountry => 'Код страны';

  @override
  String get createFieldCurrency => 'Валюта';

  @override
  String get createFieldUpiId => 'UPI ID';

  @override
  String get createFieldPixKey => 'Ключ PIX';

  @override
  String get createFieldVariableSymbol => 'Переменный символ';

  @override
  String get createFieldAccount => 'Счёт';

  @override
  String get createFieldBank => 'Банк';

  @override
  String get createFieldCorrespondentAccount => 'Корр. счёт';

  @override
  String get createFieldIssuer => 'Сервис';

  @override
  String get createFieldAccountName => 'Аккаунт';

  @override
  String get createFieldSecret => 'Секретный ключ';

  @override
  String get createHelpSecret => 'Base32: буквы A–Z и цифры 2–7';

  @override
  String get createFieldOtpType => 'Тип';

  @override
  String get createOtpTime => 'По времени';

  @override
  String get createOtpCounter => 'По счётчику';

  @override
  String get createFieldDigits => 'Цифр';

  @override
  String get createFieldPeriod => 'Новый код каждые';

  @override
  String get createFieldCounter => 'Счётчик';

  @override
  String get createFieldSmdp => 'Адрес SM-DP+';

  @override
  String get createFieldMatchingId => 'Код активации';

  @override
  String get createFieldConfirmationCode => 'Нужен код подтверждения';

  @override
  String get createFieldPublicKey => 'Открытый ключ';

  @override
  String get createFieldChannels => 'Каналы';

  @override
  String get createFieldDeviceInfo => 'Сведения об устройстве';

  @override
  String get createFieldNumber => 'Номер';

  @override
  String get createHelpCheckDigit =>
      'Без последней цифры она посчитается сама.';

  @override
  String get createFieldExpiry => 'Срок годности (17)';

  @override
  String get createHelpExpiry => 'Год, месяц и день: ГГММДД';

  @override
  String get createFieldBatch => 'Партия (10)';

  @override
  String get createFieldSerial => 'Серийный номер (21)';

  @override
  String get createHelpVin => '17 букв и цифр, без I, O и Q';

  @override
  String get createFieldData => 'Данные';

  @override
  String get createFieldFile => 'Файл';

  @override
  String get createStyle => 'Стиль';

  @override
  String get createClose => 'Закрыть';

  @override
  String get createReset => 'Сбросить';

  @override
  String get createDone => 'Готово';

  @override
  String get createCancel => 'Отмена';

  @override
  String get createSaveStyleShort => 'Сохранить';

  @override
  String get createStyleShape => 'Форма';

  @override
  String get createStyleColour => 'Цвет';

  @override
  String get createStyleLogo => 'Логотип';

  @override
  String get createStyleFrame => 'Рамка';

  @override
  String get createModules => 'Модули';

  @override
  String get createEyes => 'Глазки';

  @override
  String get createShapeSquare => 'Квадрат';

  @override
  String get createShapeRounded => 'Скруглённые';

  @override
  String get createShapeDots => 'Точки';

  @override
  String get createShapeCircle => 'Круг';

  @override
  String get createQuietZone => 'Поле вокруг';

  @override
  String get createQuietZoneDetail =>
      'Пустое поле, по которому камера находит код';

  @override
  String createQuietZoneModules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count модуля',
      many: '$count модулей',
      few: '$count модуля',
      one: '$count модуль',
      zero: 'Без поля',
    );
    return '$_temp0';
  }

  @override
  String createQuietZoneStandard(String value) {
    return '$value, стандарт';
  }

  @override
  String get createLogoColour => 'Цвет логотипа';

  @override
  String get createSameAsCode => 'Как у кода';

  @override
  String get createGradientStart => 'Начало';

  @override
  String get createGradientEnd => 'Конец';

  @override
  String get createLogoWeb => 'Сайт';

  @override
  String get createLogoMessage => 'Сообщение';

  @override
  String get colourCustom => 'Свой…';

  @override
  String get colourTitle => 'Свой цвет';

  @override
  String get colourHue => 'Оттенок';

  @override
  String get colourSaturation => 'Насыщенность';

  @override
  String get colourBrightness => 'Яркость';

  @override
  String get colourHex => 'Код hex';

  @override
  String get colourHexProblem =>
      'Шесть шестнадцатеричных цифр, например 1F3A5F';

  @override
  String get colourRecent => 'Недавние';

  @override
  String get colourBefore => 'Было';

  @override
  String get colourAfter => 'Стало';

  @override
  String get createCodeColour => 'Цвет кода';

  @override
  String get createSolid => 'Сплошной';

  @override
  String get createGradient => 'Градиент';

  @override
  String createColourLabel(String colour) {
    return 'Цвет $colour';
  }

  @override
  String get createDirection => 'Направление';

  @override
  String get createDiagonal => 'По диагонали';

  @override
  String get createAcross => 'Поперёк';

  @override
  String get createDown => 'Вниз';

  @override
  String get createBackground => 'Фон';

  @override
  String get createTransparent => 'Прозрачный';

  @override
  String createContrastOne(String ratio) {
    return 'Контраст $ratio:1.';
  }

  @override
  String createContrastTwo(String light, String dark) {
    return 'Контраст $light:1 у светлого края и $dark:1 у тёмного.';
  }

  @override
  String get createContrastAdvice =>
      'Код должен быть темнее фона, от 3:1, чтобы его читала любая камера.';

  @override
  String get createBuiltIn => 'Готовые';

  @override
  String get createNoLogo => 'Без логотипа';

  @override
  String get createYourImage => 'Своя картинка';

  @override
  String get createLogoSize => 'Размер';

  @override
  String get createClearBehind => 'Чистое место под логотипом';

  @override
  String get createClearBehindDetail =>
      'Логотип лежит на фоне, а не на модулях';

  @override
  String createLogoNote(String level) {
    return 'Логотип закрывает часть кода, поэтому коррекция ошибок поднимается до $level.';
  }

  @override
  String get createAbove => 'Сверху';

  @override
  String get createBelow => 'Снизу';

  @override
  String get createScanMe => 'Сканируй меня';

  @override
  String get createTextSize => 'Размер текста';

  @override
  String get createCard => 'Карточка';

  @override
  String get createCardDetail => 'Скруглённая карточка под кодом и текстом';

  @override
  String get createCardColour => 'Цвет карточки';

  @override
  String get createCorners => 'Углы';

  @override
  String get createSmall => 'Малые';

  @override
  String get createLarge => 'Большие';

  @override
  String get createRoundLogo => 'Круглый логотип';

  @override
  String get createRoundLogoDetail => 'Вырезан кругом, как фото профиля';

  @override
  String get createCardStyle => 'Стиль карточки';

  @override
  String get createTemplateNone => 'Без рамки';

  @override
  String get createTemplateProfile => 'Профиль';

  @override
  String get createTemplateLabel => 'Табличка';

  @override
  String get createProfileSample => '@ваше_имя';

  @override
  String get createLabelSample => 'Ресепшен';

  @override
  String get createLettering => 'Стиль текста';

  @override
  String get createTextBold => 'Жирный';

  @override
  String get createTextRegular => 'Обычный';

  @override
  String get createTextSpaced => 'Вразрядку';

  @override
  String get createShadow => 'Тень';

  @override
  String get createShadowDetail => 'Мягкая тень под карточкой';

  @override
  String get createSaveStyle => 'Сохранить как стиль';

  @override
  String get createKeepLogo => 'С логотипом';

  @override
  String get createKeepText => 'С текстом рамки';

  @override
  String get createKeepTextDetail => 'Обычно текст относится к одному коду';

  @override
  String get createUseForNew => 'Для всех новых кодов';

  @override
  String get createUseForNewDetail => 'Новые коды начинаются в этом стиле';

  @override
  String get createSaveStyleButton => 'Сохранить стиль';

  @override
  String get createStyleSaved => 'Стиль сохранён';

  @override
  String createDeleteStyleTitle(String name) {
    return 'Удалить стиль «$name»?';
  }

  @override
  String get createDeleteStyle => 'Удалить';

  @override
  String get createStyleClassic => 'Классика';

  @override
  String createDeleteStyleNamed(String name) {
    return 'Удалить «$name»';
  }

  @override
  String get createExport => 'Экспорт';

  @override
  String get createCheck => 'Проверка';

  @override
  String get createCheckOk => 'Готов к печати';

  @override
  String get createCheckWarn => 'Читается, но не везде';

  @override
  String get createCheckBad => 'Не читается';

  @override
  String get createCheckReads => 'Читается';

  @override
  String get createCheckReadsDetail =>
      'flutter_zxing прочитал его и получил те же данные';

  @override
  String get createCheckNotReads => 'Не читается обратно';

  @override
  String get createCheckNotReadsDetail =>
      'Попробуйте стиль проще или больше контраста';

  @override
  String createCheckLogoTooBig(String hides, String restores) {
    return 'Логотип закрывает $hides % кода, а коррекция ошибок восстанавливает не больше $restores %';
  }

  @override
  String createCheckContrast(String ratio) {
    return 'Контраст $ratio : 1 в самом светлом месте';
  }

  @override
  String get createCheckContrastOk =>
      'Выше 3 : 1, камеры телефонов его прочитают';

  @override
  String get createCheckContrastLow =>
      'Ниже 3 : 1: старые телефоны и тусклый свет могут его не прочитать';

  @override
  String get createCheckInverted =>
      'Светлый код на тёмном фоне: некоторые сканеры его не видят';

  @override
  String createCheckLogo(String hides) {
    return 'Логотип закрывает $hides % кода';
  }

  @override
  String createCheckLogoRestores(String restores) {
    return 'Коррекция ошибок восстанавливает до $restores %';
  }

  @override
  String get createCheckLogoUnknown =>
      'Этот формат не сообщает, сколько он восстанавливает';

  @override
  String createCheckSize(String cm) {
    return 'Печатается от $cm см в ширину';
  }

  @override
  String createCheckSizeDetail(int px) {
    return 'С вытянутой руки; $px пикс. на экране';
  }

  @override
  String createCheckSummary(String ratio, String cm) {
    return 'Читается · контраст $ratio : 1 · от $cm см';
  }

  @override
  String get createFixContrast => 'Сделать цвета темнее';

  @override
  String get createFixLogoSmaller => 'Уменьшить логотип';

  @override
  String get createFixLogoRemove => 'Убрать логотип';

  @override
  String get createFixClassic => 'Вернуть классический стиль';

  @override
  String get createExportAnyway => 'Экспортировать как есть';

  @override
  String get createExportOff => 'Экспорт недоступен, пока код не читается.';

  @override
  String get createImageSize => 'Размер';

  @override
  String get createBackgroundAsStyled => 'Как в стиле';

  @override
  String get createFrameAndText => 'Рамка и текст';

  @override
  String get createFileName => 'Имя файла';

  @override
  String get createSvgNote =>
      'Вектор: чёткий в любом размере, для дизайнеров и типографий.';

  @override
  String get createPaper => 'Бумага';

  @override
  String get createPaperCode => 'По размеру кода';

  @override
  String get createCodeSize => 'Размер кода';

  @override
  String createCodeSizeDetail(String cm) {
    return '$cm см — самый маленький, что читается';
  }

  @override
  String get createLess => 'Меньше';

  @override
  String get createMore2 => 'Больше';

  @override
  String get createShare => 'Поделиться';

  @override
  String get createPhotos => 'Фото';

  @override
  String get createFiles => 'Файлы';

  @override
  String get createCopy => 'Копировать';

  @override
  String get createPrint => 'Печать';

  @override
  String get createFileSaved => 'Файл сохранён';

  @override
  String get createImageCopied => 'Картинка скопирована';

  @override
  String get createSvgCopied => 'SVG скопирован';

  @override
  String get createExportFailed => 'Не удалось создать файл';

  @override
  String get createRemoveFromMine => 'Убрать из «Моих кодов»';

  @override
  String get createRemoveFromMineDetail => 'Код останется в Истории.';

  @override
  String get createMoreActions => 'Ещё';

  @override
  String createCodeOf(int index, int count) {
    return 'Код $index из $count';
  }

  @override
  String get createEdit => 'Изменить';

  @override
  String get createPickDate => 'Выбрать дату';

  @override
  String get createSaveChanges => 'Сохранить изменения';

  @override
  String get createChangesSaved => 'Изменения сохранены';

  @override
  String get createOnThePage => 'На странице';

  @override
  String get createOnePerPage => 'Один';

  @override
  String get createFillPage => 'Заполнить лист';

  @override
  String get createBrightnessUp => 'Яркость поднята, пока это открыто';

  @override
  String get createCannotRedraw =>
      'Этот код не хранит секрет, поэтому его нельзя нарисовать снова.';

  @override
  String get createCopyPassword => 'Скопировать пароль';

  @override
  String get createPasswordCopied => 'Пароль скопирован';

  @override
  String get createInTheCode => 'В коде';

  @override
  String get resultMore => 'Ещё';

  @override
  String get scanModeCheckIn => 'Вход по списку';

  @override
  String get scanResultOpen => 'Открыть';

  @override
  String get scanResultOpenCode => 'Открыть страницу кода';

  @override
  String get checkInAdmitted => 'Допущен';

  @override
  String get checkInAdmittedSub => 'Есть в списке, впервые';

  @override
  String get checkInAlready => 'Уже отмечен';

  @override
  String checkInAlreadyHere(String time) {
    return '$time, на этом устройстве';
  }

  @override
  String checkInAlreadyElsewhere(String time) {
    return '$time, на другом устройстве';
  }

  @override
  String get checkInNotOnList => 'Нет в списке';

  @override
  String checkInNotOnListSub(String list) {
    return 'Такого кода нет в «$list»';
  }

  @override
  String checkInProgress(int done, int total) {
    return 'Отмечено $done из $total';
  }

  @override
  String get checkInNext => 'Дальше';

  @override
  String get checkInUndo => 'Отменить';

  @override
  String get checkInAnyway => 'Пустить всё равно';

  @override
  String get checkInNoList => 'Сначала выберите список';

  @override
  String get checkInList => 'Список гостей';

  @override
  String get checkInChangeList => 'Сменить список';

  @override
  String get checkInUseList => 'Сделать списком для входа';

  @override
  String get factsLookUp => 'Найти';

  @override
  String factsAskTitle(String what) {
    return 'Искать $what в интернете?';
  }

  @override
  String factsAskBody(String service) {
    return 'ZXScanner отправит в $service только этот номер и сохранит ответ на устройстве. Выключить можно в Настройках › Онлайн-функции.';
  }

  @override
  String get factsTurnOn => 'Включить';

  @override
  String get factsNotNow => 'Не сейчас';

  @override
  String factsAsking(String service) {
    return 'Спрашиваем $service…';
  }

  @override
  String factsNothing(String service) {
    return '$service ничего не знает об этом номере';
  }

  @override
  String factsUnreachable(String service) {
    return 'Сейчас не удаётся связаться с $service';
  }

  @override
  String get factsRetry => 'Ещё раз';

  @override
  String factsOpen(String service) {
    return 'Открыть на $service';
  }

  @override
  String get factsProducts => 'товары';

  @override
  String get factsBooks => 'книги';

  @override
  String get factsVehicles => 'автомобили';

  @override
  String get labelsEntry => 'Нумерация, список или CSV';

  @override
  String get labelsEntryDetail => 'Листы этикеток на любой бумаге';

  @override
  String get labelsManyTitle => 'Много кодов';

  @override
  String get labelsSourceLabel => 'Откуда коды';

  @override
  String get labelsNumbered => 'Нумерация';

  @override
  String get labelsList => 'Список';

  @override
  String get labelsFormat => 'Формат';

  @override
  String labelsFirstOf(String count) {
    return 'Первый из $count';
  }

  @override
  String get labelsChecking => 'Проверяем…';

  @override
  String labelsAllFit(String count) {
    return 'Подходят все $count';
  }

  @override
  String labelsItemNotFit(String item) {
    return '«$item» не подходит';
  }

  @override
  String get labelsPattern => 'Шаблон';

  @override
  String labelsPatternHelp(String example) {
    return '$example — номер из 6 цифр; текст вокруг остаётся.';
  }

  @override
  String labelsPatternProblem(String n, String padded) {
    return 'Поставьте $n или $padded один раз там, где нужен номер';
  }

  @override
  String get labelsStart => 'Начало';

  @override
  String get labelsStep => 'Шаг';

  @override
  String get labelsCount => 'Сколько';

  @override
  String get labelsStartProblem => 'Целое число от 0';

  @override
  String get labelsStepProblem => 'Целое число, не 0';

  @override
  String get labelsCountProblem => 'От 1, и номера не могут уйти ниже 0';

  @override
  String labelsTooMany(String max) {
    return 'Не больше $max';
  }

  @override
  String get labelsCheckDigit => 'Контрольная цифра';

  @override
  String get labelsCheckDigitNone => 'Нет';

  @override
  String get labelsCheckDigitProblem =>
      'Для контрольной цифры шаблон должен состоять только из цифр';

  @override
  String get labelsOnePerLine => 'По коду в строке';

  @override
  String labelsCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кода',
      many: '$count кодов',
      few: '$count кода',
      one: '$count код',
      zero: 'Кодов пока нет',
    );
    return '$_temp0';
  }

  @override
  String labelsEmptyLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count пустой строки пропущено',
      many: '$count пустых строк пропущено',
      few: '$count пустые строки пропущены',
      one: '$count пустая строка пропущена',
    );
    return '$_temp0';
  }

  @override
  String labelsTwice(String item) {
    return '«$item» встречается дважды';
  }

  @override
  String labelsRepeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count строки повторяют коды выше',
      many: '$count строк повторяют коды выше',
      few: '$count строки повторяют коды выше',
      one: '$count строка повторяет код выше',
    );
    return '$_temp0';
  }

  @override
  String get labelsTwiceDetail => 'Оставить оба или сделать одну этикетку';

  @override
  String get labelsKeepBoth => 'Оставить оба';

  @override
  String get labelsOneLabel => 'Одна этикетка';

  @override
  String get labelsCaption => 'Текст под каждым кодом';

  @override
  String get labelsCaptionDetail => 'Сама строка';

  @override
  String labelsItemProblem(String item, String problem) {
    return '«$item»: $problem';
  }

  @override
  String labelsRowProblem(int row, String item, String problem) {
    return 'Строка $row, «$item»: $problem';
  }

  @override
  String labelsNotFit(String format) {
    return 'не подходит для $format';
  }

  @override
  String labelsLikeIt(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'И ещё $count таких',
      many: 'И ещё $count таких',
      few: 'И ещё $count таких',
      one: 'И ещё $count такой',
    );
    return '$_temp0';
  }

  @override
  String labelsLeaveOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пропустить $count кода',
      many: 'Пропустить $count кодов',
      few: 'Пропустить $count кода',
      one: 'Пропустить $count код',
    );
    return '$_temp0';
  }

  @override
  String get labelsUseCode128 => 'Взять Code 128';

  @override
  String get labelsCsvPick => 'Выбрать файл CSV';

  @override
  String get labelsCsvPickDetail =>
      'Его сохраняют Excel, Numbers и Google Таблицы';

  @override
  String get labelsCsvEmpty => 'В этом файле нет строк';

  @override
  String labelsRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count строки',
      many: '$count строк',
      few: '$count строки',
      one: '$count строка',
    );
    return '$_temp0';
  }

  @override
  String labelsSeparatedBy(String separator) {
    return 'разделитель $separator';
  }

  @override
  String get labelsReplace => 'Заменить';

  @override
  String get labelsColumn => 'Столбец с кодами';

  @override
  String get labelsHeaderRow => 'Строка заголовков';

  @override
  String get labelsSheet => 'Лист этикеток';

  @override
  String get labelsNoCodes =>
      'Для листа пока нет кодов: сделайте их в разделе «Много кодов».';

  @override
  String get labelsChange => 'Сменить';

  @override
  String labelsChangePaper(String name) {
    return 'Бумага: $name. Сменить';
  }

  @override
  String get labelsAuto => 'Авто';

  @override
  String get labelsStartAt => 'Начать с этикетки';

  @override
  String get labelsStartAtDetail =>
      'Пропускает этикетки, уже использованные на этом листе';

  @override
  String get labelsOrder => 'Порядок';

  @override
  String get labelsOrderRows => 'По строкам';

  @override
  String get labelsOrderColumns => 'По столбцам';

  @override
  String get labelsActualSize =>
      'Печатайте в масштабе 100 % (реальный размер), а не «по размеру страницы», иначе коды не попадут на этикетки.';

  @override
  String labelsPdfPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'PDF · $count страницы',
      many: 'PDF · $count страниц',
      few: 'PDF · $count страницы',
      one: 'PDF · $count страница',
    );
    return '$_temp0';
  }

  @override
  String labelsMaking(int percent) {
    return 'Готовим… $percent %';
  }

  @override
  String get labelsItemFailed =>
      'Не удалось сделать код: проверьте коды в разделе «Много кодов»';

  @override
  String get labelsNoRoom => 'На этикетках не остаётся места для кода';

  @override
  String get labelsPreviousPage => 'Предыдущая страница';

  @override
  String get labelsNextPage => 'Следующая страница';

  @override
  String labelsPageOf(int page, int pages) {
    return 'Страница $page из $pages';
  }

  @override
  String labelsPerSheet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count этикетки',
      many: '$count этикеток',
      few: '$count этикетки',
      one: '$count этикетка',
    );
    return '$_temp0';
  }

  @override
  String get labelsMm => 'мм';

  @override
  String get labelsPaper => 'Бумага';

  @override
  String get labelsPaperSearch => 'Номер на коробке: L7160, 5160, 4360';

  @override
  String get labelsClearSearch => 'Очистить поиск';

  @override
  String get labelsFilterAll => 'Все';

  @override
  String get labelsFilterMine => 'Мои';

  @override
  String get labelsPaperSize => 'Размер бумаги';

  @override
  String get labelsUsedBefore => 'Уже использовали';

  @override
  String labelsSheets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count вида',
      many: '$count видов',
      few: '$count вида',
      one: '$count вид',
    );
    return '$_temp0';
  }

  @override
  String labelsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Найдено $count',
      many: 'Найдено $count',
      few: 'Найдено $count',
      one: 'Найдена $count',
      zero: 'Ничего не найдено',
    );
    return '$_temp0';
  }

  @override
  String get labelsNoPaper =>
      'Здесь нет бумаги. Найдите её по номеру на коробке или добавьте свою ниже.';

  @override
  String labelsAlso(String numbers) {
    return 'Также $numbers';
  }

  @override
  String get labelsOwnPaper => 'Своя бумага';

  @override
  String get labelsOwnPaperDetail => 'Столбцы, строки, размер этикетки и поля';

  @override
  String get labelsOwnPaperName => 'Мои этикетки';

  @override
  String get labelsPaperName => 'Название';

  @override
  String get labelsPage => 'Лист';

  @override
  String get labelsAcross => 'По ширине';

  @override
  String get labelsDown => 'По высоте';

  @override
  String get labelsLabelWidth => 'Ширина этикетки';

  @override
  String get labelsLabelHeight => 'Высота этикетки';

  @override
  String get labelsTopMargin => 'Поле сверху';

  @override
  String get labelsLeftMargin => 'Поле слева';

  @override
  String get labelsGapAcross => 'Зазор по ширине';

  @override
  String get labelsGapDown => 'Зазор по высоте';

  @override
  String get labelsFillIn => 'Заполните все размеры';

  @override
  String labelsFits(String page, String used, String size) {
    return 'Помещается на $page: $used из $size';
  }

  @override
  String labelsTooBig(String page, String used, String size) {
    return 'Не помещается на $page: $used из $size';
  }

  @override
  String get labelsSavePaper => 'Сохранить бумагу';

  @override
  String get actionNoAppCopied =>
      'Здесь нет приложения, которое это откроет, поэтому оно скопировано';

  @override
  String get actionOtpKeyCopied =>
      'Здесь нет приложения-аутентификатора: ключ настройки скопирован';

  @override
  String get actionDirections => 'Маршрут';

  @override
  String get actionAddEsim => 'Добавить eSIM';

  @override
  String get actionEsimPaste =>
      'Код активации скопирован: на экране eSIM выберите ввод кода и вставьте его';

  @override
  String get actionWifiSaved => 'Сохранено';

  @override
  String actionWifiSavedTo(String network) {
    return '$network сохранена: разрешите в уведомлении, и телефон подключится';
  }

  @override
  String get actionSavedToPhotos => 'Сохранено в Фото';

  @override
  String get actionPhotosDenied =>
      'Приложению не разрешено добавлять в Фото: разрешите это в Настройках';

  @override
  String entryCallerTitle(String app) {
    return 'Скан для $app';
  }

  @override
  String get entryCallerTitleAny => 'Скан для другого приложения';

  @override
  String get linkOnlineCheck => 'Проверить';

  @override
  String get linkOnlineAskUnshortenTitle => 'Раскрывать короткие ссылки?';

  @override
  String linkOnlineAskUnshortenBody(String host) {
    return 'ZXScanner спросит у $host, куда ведёт ссылка, не открывая страницу. $host увидит ссылку. Выключить можно в Настройках › Онлайн-функции.';
  }

  @override
  String get linkOnlineAskSafeTitle => 'Проверять ссылки в Google?';

  @override
  String get linkOnlineAskSafeBody =>
      'ZXScanner отправит адрес в Google Safe Browsing до того, как вы его откроете. Выключить можно в Настройках › Онлайн-функции.';

  @override
  String get linkOnlineAsking => 'Спрашиваем…';

  @override
  String get linkOnlineUnreachable => 'Сейчас не удалось спросить';

  @override
  String linkOnlineLeadsTo(String host) {
    return 'Ведёт на $host';
  }

  @override
  String get linkOnlineNotShort => 'Никуда больше не ведёт';

  @override
  String get linkOnlineSafeClean => 'Нет в списках опасных сайтов Google';

  @override
  String get linkOnlineSafeListed => 'Google считает его опасным';

  @override
  String get linkOnlineSafeNoKey => 'Не настроена в этой сборке';

  @override
  String get linkOnlineMalware => 'вредоносные программы';

  @override
  String get linkOnlinePhishing => 'фишинг';

  @override
  String get linkOnlineUnwanted => 'нежелательные программы';

  @override
  String get linkOnlineHarmful => 'вредные приложения';

  @override
  String get transferTitle => 'Экспорт и импорт';

  @override
  String get transferExport => 'Экспорт';

  @override
  String get transferImport => 'Импорт';

  @override
  String get transferMode => 'Экспорт или импорт';

  @override
  String get transferWhich => 'Какие коды';

  @override
  String get transferAll => 'Вся история';

  @override
  String get transferShown => 'То, что показано сейчас';

  @override
  String get transferSelected => 'Выбранные';

  @override
  String get transferBatch => 'Этот пакет';

  @override
  String transferCodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кода',
      many: '$count кодов',
      few: '$count кода',
      one: '$count код',
      zero: 'нет кодов',
    );
    return '$_temp0';
  }

  @override
  String get transferNoFilter => 'Фильтры не выбраны';

  @override
  String transferSearched(String text) {
    return '«$text»';
  }

  @override
  String get transferFormat => 'Формат';

  @override
  String get transferCsvDetail => 'Для любой таблицы';

  @override
  String get transferExcelDetail => 'Таблица для Excel и Numbers';

  @override
  String get transferJsonDetail => 'Для разработчиков';

  @override
  String get transferBackup => 'Резервная копия';

  @override
  String get transferBackupDetail => 'Всё, для другого устройства';

  @override
  String get transferPdfDetail => 'Список для печати, с кодами';

  @override
  String get transferInclude => 'Включить';

  @override
  String get transferPictures => 'Изображения кодов';

  @override
  String get transferPicturesNone => 'История пока не хранит изображения';

  @override
  String get transferNotes => 'Заметки, папки и теги';

  @override
  String get transferPlaces => 'Места';

  @override
  String get transferPlacesDetail => 'Только у кодов, сохранённых с местом';

  @override
  String get transferBackupHolds =>
      'В резервной копии всё: коды, заметки, папки, теги, места, «Мои коды» и стили.';

  @override
  String transferExportButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Экспортировать $count кода',
      many: 'Экспортировать $count кодов',
      few: 'Экспортировать $count кода',
      one: 'Экспортировать $count код',
      zero: 'Нечего экспортировать',
    );
    return '$_temp0';
  }

  @override
  String get transferExportFoot =>
      'Файл создаётся на этом устройстве, а куда его отправить, выбираете вы.';

  @override
  String get transferMaking => 'Создаём файл…';

  @override
  String get transferSaved => 'Файл сохранён';

  @override
  String get transferFailed => 'Не удалось создать файл';

  @override
  String get transferChoose => 'Выбрать файл';

  @override
  String get transferDrop =>
      'Или перетащите его сюда на планшете или компьютере';

  @override
  String get transferReads => 'Читает';

  @override
  String get transferReadsBackup => 'Резервную копию ZXScanner';

  @override
  String get transferReadsBackupDetail =>
      'Всё: коды, заметки, папки, теги, «Мои коды» и стили';

  @override
  String get transferReadsOwn => 'CSV, Excel или JSON из ZXScanner';

  @override
  String get transferReadsOwnDetail => 'Коды, заметки и теги';

  @override
  String get transferReadsOther => 'CSV или Excel из другого сканера';

  @override
  String get transferReadsOtherDetail => 'Столбцы сопоставляются один раз';

  @override
  String get transferSkipNote =>
      'Коды, которые уже есть в истории, пропускаются, поэтому повторный импорт того же файла безопасен.';

  @override
  String get transferReading => 'Читаем файл…';

  @override
  String get transferUnreadable =>
      'Этот файл не читается. Выберите экспорт ZXScanner или таблицу CSV либо Excel.';

  @override
  String transferAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавлено $count кода',
      many: 'Добавлено $count кодов',
      few: 'Добавлено $count кода',
      one: 'Добавлен $count код',
      zero: 'Новых кодов нет',
    );
    return '$_temp0';
  }

  @override
  String transferSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count уже были в истории',
      many: '$count уже были в истории',
      few: '$count уже были в истории',
      one: '$count уже был в истории',
      zero: 'ничего не пропущено',
    );
    return '$_temp0';
  }

  @override
  String get transferOpenHistory => 'Открыть историю';

  @override
  String get transferColumnsTitle => 'Сопоставьте столбцы';

  @override
  String get transferColumnsBody =>
      'Укажите, что в каком столбце. Файлы с такими же столбцами дальше будут читаться так же.';

  @override
  String get transferColumnText => 'Текст кода';

  @override
  String get transferColumnDate => 'Дата';

  @override
  String get transferColumnNote => 'Заметка';

  @override
  String get transferColumnNone => 'Нет';

  @override
  String transferColumn(String name) {
    return 'Столбец $name';
  }

  @override
  String get transferHeaderRow => 'В первой строке названия столбцов';

  @override
  String transferImportButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Импортировать $count кода',
      many: 'Импортировать $count кодов',
      few: 'Импортировать $count кода',
      one: 'Импортировать $count код',
      zero: 'Нечего импортировать',
    );
    return '$_temp0';
  }

  @override
  String get historyExportSoon =>
      'Экспорт появится в одной из следующих версий.';

  @override
  String get trayScanArea => 'Сканировать область экрана';

  @override
  String get trayReadClipboard => 'Прочитать буфер обмена';

  @override
  String get trayWebcam => 'Сканировать веб-камерой';

  @override
  String get trayRecent => 'Недавние · нажмите, чтобы скопировать';

  @override
  String get trayQuit => 'Выйти';

  @override
  String get trayNoKeys =>
      'Ctrl+Alt+S и Ctrl+Alt+V работают только в сеансе X11';

  @override
  String get lockTitle => 'История заблокирована';

  @override
  String get lockBody =>
      'Разблокируйте, чтобы увидеть свои коды. Сканирование работает и без этого, а новые коды всё равно попадают сюда.';

  @override
  String get lockWithFaceId => 'Разблокировать с Face ID';

  @override
  String get lockWithTouchId => 'Разблокировать с Touch ID';

  @override
  String get lockWithFingerprint => 'Разблокировать отпечатком';

  @override
  String get lockWithFace => 'Разблокировать по лицу';

  @override
  String get lockWithHello => 'Разблокировать с Windows Hello';

  @override
  String get lockUnlock => 'Разблокировать';

  @override
  String get lockUsePasscode => 'Ввести код-пароль устройства';

  @override
  String get lockUsePassword => 'Ввести пароль';

  @override
  String get lockFailed => 'Не распознано. Попробуйте ещё раз.';

  @override
  String get lockLockedOut =>
      'Слишком много попыток. Разблокируйте устройство и попробуйте снова.';

  @override
  String get lockReason => 'Разблокируйте, чтобы открыть Историю';

  @override
  String get lockPromptTitle => 'Разблокировка Истории';

  @override
  String get lockSection => 'Блокировка';

  @override
  String get lockHistory => 'Блокировать Историю';

  @override
  String get lockDetailFaceId => 'С Face ID. Сканирование работает без неё';

  @override
  String get lockDetailTouchId => 'С Touch ID. Сканирование работает без неё';

  @override
  String get lockDetailFingerprint =>
      'Отпечатком пальца. Сканирование работает без неё';

  @override
  String get lockDetailFace => 'По лицу. Сканирование работает без неё';

  @override
  String get lockDetailBiometrics =>
      'Биометрией или кодом-паролем. Сканирование работает без неё';

  @override
  String get lockDetailHello =>
      'С Windows Hello. Сканирование работает без неё';

  @override
  String get lockDetailPasscode =>
      'Кодом-паролем устройства. Сканирование работает без неё';

  @override
  String get lockUnavailableSystem => 'Недоступно в этой системе';

  @override
  String get lockUnavailableDevice =>
      'Чтобы включить, задайте блокировку экрана на устройстве';

  @override
  String get lockAfter => 'Блокировать через';

  @override
  String get lockAfterImmediately => 'Сразу';

  @override
  String lockAfterMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count минуты',
      many: '$count минут',
      few: '$count минуты',
      one: '$count минуту',
    );
    return '$_temp0';
  }

  @override
  String get lockAfterHour => '1 час';

  @override
  String get lockLocked => 'Заблокировано';

  @override
  String get lockUnlocked => 'Разблокировано';

  @override
  String get settingsSync => 'Синхронизация';

  @override
  String get settingsSyncOff => 'Выключена';

  @override
  String get syncHeadline => 'История на всех ваших устройствах';

  @override
  String get syncIntro =>
      'Коды, заметки, папки и теги хранятся в вашем собственном облаке. Через наши серверы они не проходят.';

  @override
  String get syncWhere => 'Где';

  @override
  String get syncICloud => 'iCloud';

  @override
  String get syncICloudDetail => 'iPhone, iPad и Mac';

  @override
  String get syncDrive => 'Google Диск';

  @override
  String get syncDriveDetail => 'Любое устройство, и браузер тоже';

  @override
  String get syncNotSetUp => 'Не настроено в этой сборке';

  @override
  String get syncWhatDrive =>
      'Коды с заметками, папками и тегами, ваши стили, Мои коды и отметки входа попадают в скрытую папку вашего Google Диска, которую может открыть только ZXScanner. Настройки остаются на этом устройстве.';

  @override
  String get syncWhatICloud =>
      'Коды с заметками, папками и тегами, ваши стили, Мои коды и отметки входа попадают в собственное пространство ZXScanner в вашем iCloud. Настройки остаются на этом устройстве.';

  @override
  String get syncTurnOn => 'Включить синхронизацию';

  @override
  String get syncTurnOff => 'Выключить синхронизацию';

  @override
  String syncLast(String when) {
    return 'Последняя синхронизация: $when';
  }

  @override
  String get syncNever => 'Ещё не синхронизировано';

  @override
  String get syncRunning => 'Синхронизация…';

  @override
  String get syncNow => 'Синхронизировать';

  @override
  String syncCodesIn(int count, String place) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count кода',
      many: '$count кодов',
      few: '$count кода',
      one: '$count код',
    );
    return '$_temp0 · $place';
  }

  @override
  String get syncJustNow => 'только что';

  @override
  String syncMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count минуты назад',
      many: '$count минут назад',
      few: '$count минуты назад',
      one: '$count минуту назад',
    );
    return '$_temp0';
  }

  @override
  String get syncAccount => 'Аккаунт';

  @override
  String get syncGoogleAccount => 'Аккаунт Google';

  @override
  String get syncSignIn => 'Войти';

  @override
  String get syncSignOut => 'Выйти';

  @override
  String get syncTryAgain => 'Повторить';

  @override
  String get syncDevices => 'Устройства';

  @override
  String syncThisDevice(String name) {
    return '$name · это устройство';
  }

  @override
  String get syncDeviceWeb => 'Браузер';

  @override
  String get syncProblemSignedOut => 'Войдите снова, чтобы синхронизировать';

  @override
  String get syncProblemSecretStore =>
      'Системное хранилище паролей не смогло сохранить вход: проверьте, что оно доступно и разблокировано, и войдите снова';

  @override
  String syncProblemOffline(String place) {
    return '$place недоступен';
  }

  @override
  String syncProblemFull(String place) {
    return '$place: нет свободного места';
  }

  @override
  String get syncProblemTooNew =>
      'На другом устройстве более новый ZXScanner: обновите приложение, чтобы синхронизировать';

  @override
  String get syncProblemIncomplete =>
      'Часть изменений ещё не пришла: синхронизируйте позже';

  @override
  String get syncProblemFailed => 'Синхронизация не завершилась';

  @override
  String get lockHideInSwitcher => 'Скрывать в переключателе приложений';

  @override
  String get lockHideInSwitcherDetail =>
      'Пока блокировка включена, переключатель показывает приложение закрытым';

  @override
  String get settingsWhatsNew => 'Что нового в 2.0';

  @override
  String get settingsRate => 'Оценить ZXScanner';

  @override
  String get settingsTellFriend => 'Рассказать другу';

  @override
  String settingsTellFriendText(String link) {
    return 'ZXScanner сканирует и создаёт QR-коды и штрихкоды. Бесплатно, без рекламы, аккаунтов и слежки, с открытым кодом: $link';
  }

  @override
  String get whatsNewIntro => 'ZXScanner 2.0 создан заново.';

  @override
  String get whatsNewReads => 'Читает 17 видов кодов';

  @override
  String get whatsNewReadsDetail =>
      'С камеры, фото, PDF и из буфера обмена, по одному или пачкой';

  @override
  String get whatsNewKnows => 'Понимает, что в коде';

  @override
  String get whatsNewKnowsDetail =>
      'Ссылки, Wi‑Fi, контакты, события, платежи, 2FA, eSIM и многое другое';

  @override
  String get whatsNewHistory => 'История в порядке';

  @override
  String get whatsNewHistoryDetail =>
      'Поиск, папки, теги, заметки, блокировка, экспорт и импорт';

  @override
  String get whatsNewMakes => 'Создаёт коды в вашем стиле';

  @override
  String get whatsNewMakesDetail =>
      'Более 20 видов кодов, с печатью и этикетками';

  @override
  String get whatsNewWidgets => 'Виджеты, быстрые команды и синхронизация';

  @override
  String get whatsNewWidgetsDetail =>
      'Синхронизация через ваш Google Диск или iCloud, только если вы её включите';

  @override
  String get whatsNewFree => 'По-прежнему бесплатно';

  @override
  String get whatsNewFreeDetail => 'Без рекламы, аккаунта и слежки';

  @override
  String get scanCameraRegion => 'Камера';

  @override
  String get scanCameraAskTitle => 'Разрешите ZXScanner пользоваться камерой';

  @override
  String get scanCameraAskBody =>
      'Коды читаются на этом устройстве. Изображение с камеры не записывается и не отправляется.';

  @override
  String get scanCameraAllow => 'Разрешить камеру';

  @override
  String get scanOrReadFrom => 'Или прочитайте код из';

  @override
  String get scanPhotoOrFile => 'Фото или файл';

  @override
  String get menuMyCodes => 'Мои коды';

  @override
  String fileTooLarge(String file, int size) {
    return '$file больше $size МБ — ZXScanner не читает файлы больше.';
  }

  @override
  String get settingsMenuBar => 'Строка меню';

  @override
  String get settingsTray => 'Трей';

  @override
  String get settingsMenuBarIcon => 'Значок в строке меню';

  @override
  String get settingsTrayIcon => 'Значок в трее';

  @override
  String get settingsMenuBarIconDetail =>
      'Сканируйте из него область экрана или буфер обмена';

  @override
  String get settingsOpenAtLogin => 'Открывать при входе';

  @override
  String get settingsOpenAtLoginMenuBar => 'Тихо запускается в строке меню';

  @override
  String get settingsOpenAtLoginTray => 'Тихо запускается в трее';

  @override
  String get settingsOpenAtLoginWindow => 'Открывает окно при входе в систему';

  @override
  String get settingsOpenAtLoginApproval =>
      'Разрешите в Системных настройках › Объекты входа';

  @override
  String get settingsOpenAtLoginSystem =>
      'Включите в Параметрах › Приложения › Автозагрузка';

  @override
  String createEccAutoChose(String level) {
    return 'Авто выбрал $level: рекомендуется';
  }

  @override
  String createEccAutoChoseLogo(String level) {
    return 'Авто выбрал $level: столько нужно для логотипа';
  }

  @override
  String get createEcc => 'Коррекция ошибок';

  @override
  String createEccAuto(String level) {
    return 'Авто · $level';
  }

  @override
  String createEccRestores(int percent) {
    return 'Восстанавливает $percent % кода';
  }

  @override
  String get createEccTooLittle => 'Мало для такого логотипа';

  @override
  String get createEccDetail =>
      'Больше — читается с царапинами и под логотипом; меньше — код реже';

  @override
  String createEccTooLow(String chosen, String level) {
    return '$chosen мало для этого логотипа: используется $level';
  }

  @override
  String createEccFixed(String level) {
    return '$level, как требует платёжный стандарт';
  }

  @override
  String get createEccAutoPlain => 'Авто';
}
