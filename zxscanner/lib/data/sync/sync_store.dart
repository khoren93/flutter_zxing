import 'package:flutter/foundation.dart';

/// A file in the user's cloud storage.
@immutable
final class SyncFile {
  const SyncFile({required this.id, required this.name, this.modified});

  /// The storage's own id: Drive's file id, or the name in iCloud.
  final String id;

  final String name;

  /// When the storage last saw it written, to say when a device synced.
  final DateTime? modified;
}

/// A file listed a moment ago is gone: another device compacted its files.
class SyncFileGone implements Exception {
  const SyncFileGone(this.name);

  final String name;

  @override
  String toString() => 'SyncFileGone($name)';
}

/// The user's own storage that sync writes its files to: Google Drive's
/// hidden app folder, or iCloud. Each device writes and deletes only its
/// own files, so two devices never write the same file and no locking is
/// needed. Failures throw `SyncException`.
abstract interface class SyncStore {
  /// The app's files.
  Future<List<SyncFile>> list();

  /// The text of [file]; throws [SyncFileGone] when it was deleted.
  Future<String> read(SyncFile file);

  /// Writes a new file [name] with [text].
  Future<void> write(String name, String text);

  /// Deletes [file]; a file already gone is fine.
  Future<void> remove(SyncFile file);
}
