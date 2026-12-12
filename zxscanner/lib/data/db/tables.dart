import 'package:drift/drift.dart';

/// A moment as milliseconds since the epoch in UTC: precise enough to merge
/// synced changes by `updatedAt`.
class EpochMs extends TypeConverter<DateTime, int> {
  const EpochMs();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMillisecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.toUtc().millisecondsSinceEpoch;
}

/// Columns every synced row has: a UUID, when it was made and last changed,
/// and when it was deleted. Rows are never erased while sync may still need
/// to tell other devices about the deletion.
mixin Synced on Table {
  TextColumn get id => text()();

  IntColumn get createdAt => integer().map(const EpochMs())();

  IntColumn get updatedAt => integer().map(const EpochMs())();

  /// `null` while the row is alive.
  IntColumn get deletedAt => integer().map(const EpochMs()).nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Where a code came from.
enum CodeOrigin {
  /// The camera.
  camera,

  /// A picture: from the photo library, a file, a drop or a paste.
  image,

  /// A PDF.
  pdf,

  /// An area of the screen.
  screen,

  /// Shared to the app or opened with it.
  shared,

  /// Made in Create.
  created,

  /// Read from an export file.
  imported,
}

/// Every code in History: scanned and created.
@DataClassName('CodeRow')
class Codes extends Table with Synced {
  TextColumn get origin => textEnum<CodeOrigin>()();

  /// The library's format name, such as `qrCode` or `ean13`.
  TextColumn get format => text()();

  /// The decoded text, or the text the code was made from.
  TextColumn get payload => text().withDefault(const Constant<String>(''))();

  /// The raw bytes, for codes that carry binary data.
  BlobColumn get bytes => blob().nullable()();

  /// What the content is: `url`, `wifi`, `product`, `text`…
  TextColumn get kind => text().withDefault(const Constant<String>('text'))();

  /// The line shown in lists: a host, a network, a product.
  TextColumn get title => text().withDefault(const Constant<String>(''))();

  BoolColumn get favourite =>
      boolean().withDefault(const Constant<bool>(false))();

  TextColumn get note => text().nullable()();

  /// A code is in at most one folder.
  TextColumn get folderId => text().nullable().references(Folders, #id)();

  /// The file, page or app the code came from.
  TextColumn get sourceDetail => text().nullable()();

  /// Where it was scanned; only when Place is on in Settings.
  RealColumn get latitude => real().nullable()();

  RealColumn get longitude => real().nullable()();

  /// For created codes: how to draw it again (style, size, frame) as JSON.
  TextColumn get design => text().nullable()();

  /// The picture of the code as it was scanned (`code_picture.dart`): the
  /// modules of a matrix code, or the camera's cut-out of a code that is
  /// not drawn again exactly. Only while Settings › Privacy keeps pictures.
  BlobColumn get picture => blob().nullable()();

  /// What the engine told of a scanned code (`code_details.dart`): the
  /// version, the error correction, the AIM identifier, how it was turned
  /// and mirrored, its part of a sequence; as JSON. `null` for codes made
  /// in Create or imported from tables, and for codes saved before it was
  /// kept.
  TextColumn get details => text().nullable()();
}

/// Folders of History. A check-in list is a folder.
@DataClassName('FolderRow')
class Folders extends Table with Synced {
  TextColumn get name => text()();

  IntColumn get position => integer().withDefault(const Constant<int>(0))();

  /// A saved batch: the codes of one batch scan, shown in History as one
  /// row that opens the batch.
  BoolColumn get batch => boolean().withDefault(const Constant<bool>(false))();
}

/// Tags: as many as wanted on a code.
@DataClassName('TagRow')
class Tags extends Table with Synced {
  TextColumn get name => text()();
}

/// Which tags are on which codes. Removing a tag marks the link deleted, so
/// sync can carry the removal.
@DataClassName('CodeTagRow')
class CodeTags extends Table {
  TextColumn get codeId => text().references(Codes, #id)();

  TextColumn get tagId => text().references(Tags, #id)();

  IntColumn get createdAt => integer().map(const EpochMs())();

  IntColumn get updatedAt => integer().map(const EpochMs())();

  IntColumn get deletedAt => integer().map(const EpochMs()).nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{codeId, tagId};
}

/// The user's own styles for Create.
@DataClassName('StylePresetRow')
class StylePresets extends Table with Synced {
  TextColumn get name => text()();

  /// The style as JSON.
  TextColumn get style => text()();

  IntColumn get position => integer().withDefault(const Constant<int>(0))();
}

/// My codes: the user's own Wi-Fi or card, shown full screen in one tap.
@DataClassName('MyCodeRow')
class MyCodes extends Table with Synced {
  TextColumn get codeId => text().references(Codes, #id)();

  IntColumn get position => integer().withDefault(const Constant<int>(0))();
}

/// The app's settings on this device, one row a setting: its key and its
/// value as JSON. Settings stay with the device, so rows are not synced.
@DataClassName('SettingRow')
class SettingsEntries extends Table {
  @override
  String get tableName => 'settings';

  TextColumn get key => text()();

  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}

/// Who was let in at the door: one row an admission from a check-in list
/// (a folder), ready to sync so several devices can share one list. Undo
/// marks the row deleted.
@DataClassName('CheckInRow')
class CheckIns extends Table with Synced {
  /// The folder used as the list.
  TextColumn get folderId => text().references(Folders, #id)();

  /// The entry of the list the code matched; `null` for a code let in
  /// though it is not on the list.
  TextColumn get codeId => text().nullable().references(Codes, #id)();

  /// What the scanned code holds.
  TextColumn get payload => text()();

  /// The device that let the guest in: its own id, made once.
  TextColumn get device => text()();

  /// Let in although the list said no: checked in before, or not on it.
  BoolColumn get anyway => boolean().withDefault(const Constant<bool>(false))();
}

/// What online services answered (Settings › Online features), kept so a
/// code's facts show again without the internet. Answers stay on the
/// device, so rows are not synced.
@DataClassName('OnlineFactRow')
class OnlineFacts extends Table {
  @override
  String get tableName => 'online_facts';

  /// What was asked: the kind and the number, `product:5901234123457`.
  TextColumn get key => text()();

  /// The answer as JSON; `null` when no service knew the number.
  TextColumn get value => text().nullable()();

  /// When it was asked.
  IntColumn get fetchedAt => integer().map(const EpochMs())();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}
