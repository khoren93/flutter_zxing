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
