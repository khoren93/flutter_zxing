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
}
