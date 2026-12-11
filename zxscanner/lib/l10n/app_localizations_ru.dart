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
}
