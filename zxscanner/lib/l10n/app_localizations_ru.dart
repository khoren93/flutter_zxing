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
  String get settingsVibration => 'Вибрация';

  @override
  String get settingsNoVibration => 'Это устройство не вибрирует';

  @override
  String get settingsAfterScan => 'После сканирования';

  @override
  String get afterScanResult => 'Показать результат';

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
  String get resultShare => 'Поделиться';

  @override
  String get resultShowAsCode => 'Показать кодом';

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
      'История хранит формат и текст: версия и коррекция ошибок известны только сразу после сканирования.';

  @override
  String get resultCopyText => 'Копировать текст';

  @override
  String get resultBatchEmpty => 'В этой папке нет кодов.';

  @override
  String get resultBatchFoot => 'Нажмите на код, чтобы открыть его страницу';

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
  String get historyExportSoon =>
      'Экспорт появится в одной из следующих версий.';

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
      'Сохранено, потому что в Настройках включено «Место»';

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
  String get settingsPrivacy => 'Конфиденциальность';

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
      'Пакет с открытым кодом, который читает и создаёт коды';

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
  String get settingsOnlineProductsDetail => 'Open Food Facts, по штрихкоду';

  @override
  String get settingsOnlineBooks => 'Книги';

  @override
  String get settingsOnlineBooksDetail => 'Open Library, по ISBN';

  @override
  String get settingsOnlineVehicles => 'Автомобили';

  @override
  String get settingsOnlineVehiclesDetail => 'NHTSA vPIC, по VIN';

  @override
  String get settingsOnlineFoot =>
      'Сканированию, Истории и Созданию интернет не нужен.';

  @override
  String get settingsPrivacyKeeps => 'Что хранит История';

  @override
  String get settingsKeep => 'Хранить коды';

  @override
  String get settingsKeepDetail =>
      'Более старые удаляются; избранное и Мои коды остаются';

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
  String get settingsPlace => 'Сохранять место';

  @override
  String get settingsPlaceDetail =>
      'Запрашивает местоположение, только когда включено';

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
      'Сканируйте и создавайте коды. Бесплатно, без рекламы, аккаунтов и слежки. Открытый код.';

  @override
  String get settingsMadeWithAbout =>
      'Flutter-пакет с открытым кодом, который читает и создаёт здесь каждый код';

  @override
  String get settingsSourceCode => 'Исходный код';

  @override
  String get settingsSourceCodeDetail => 'GitHub';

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
      'Только чтобы читать коды. Ничего не записывается и не сохраняется, если вы сами не сохраните картинку с кодом.';

  @override
  String get settingsOnboardingNotNow => 'Не сейчас: фото и файлы';
}
