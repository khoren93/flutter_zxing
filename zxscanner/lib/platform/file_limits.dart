import 'dart:typed_data';

import '../features/import/import_models.dart';

/// How large a file the app reads: every file is read whole into memory,
/// and then decoded, which takes several times its size again.
enum FileLimit {
  /// Pictures and PDFs. A photo of a phone is 2 to 25 MB (a 48-megapixel
  /// JPEG or HEIC), a scanned sheet of labels a few MB a page: 50 MB holds
  /// any of these, and keeps a picture's decoding within a phone's memory.
  picture(50),

  /// Backups, tables and the other data files the app reads as text. A
  /// backup of 10,000 codes with their pictures is about 10 MB; 32 MB leaves
  /// room for three times that, while the JSON or the spreadsheet, parsed,
  /// still fits in a phone's memory.
  data(32);

  const FileLimit(this.megabytes);

  /// The limit as people read it.
  final int megabytes;

  /// The limit in bytes.
  int get bytes => megabytes * 1024 * 1024;

  /// Whether a file of [size] bytes is within the limit.
  bool allows(int size) => size <= bytes;
}

/// A file larger than its [limit]: not read.
final class FileTooLarge implements Exception {
  const FileTooLarge(this.name, this.limit);

  /// The file's name.
  final String name;
  final FileLimit limit;

  @override
  String toString() => 'FileTooLarge: $name is over ${limit.megabytes} MB';
}

/// Reads a file of [size] bytes with [read] if it is within [limit]: a
/// file whose size is known is not read at all when larger. Throws
/// [FileTooLarge]; `null` when [read] gives nothing.
Future<Uint8List?> readWithin(
  FileLimit limit, {
  required String name,
  required int? size,
  required Future<Uint8List?> Function() read,
}) async {
  if (size != null && !limit.allows(size)) {
    throw FileTooLarge(name, limit);
  }
  final Uint8List? bytes = await read();
  // A size not told before, or told wrong.
  if (bytes != null && !limit.allows(bytes.length)) {
    throw FileTooLarge(name, limit);
  }
  return bytes;
}

/// A picture or a PDF to read, read within [FileLimit.picture]: one that
/// is larger comes as [ImportFile.tooLarge], which the import names among
/// its problems. `null` when [read] gives nothing.
Future<ImportFile?> importFileWithin({
  required String name,
  required ImportKind kind,
  required int? size,
  required Future<Uint8List?> Function() read,
}) async {
  try {
    final Uint8List? bytes = await readWithin(
      FileLimit.picture,
      name: name,
      size: size,
      read: read,
    );
    return bytes == null
        ? null
        : ImportFile.data(name: name, kind: kind, bytes: bytes);
  } on FileTooLarge {
    return ImportFile.tooLarge(name: name, kind: kind);
  }
}
