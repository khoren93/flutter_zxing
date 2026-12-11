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
}
