import 'dart:io';

import '../../features/import/import_models.dart';
import '../file_limits.dart';

/// What was shared to the installed web app; only browsers have this
/// (`shared_files_web.dart`).
Future<List<ImportFile>> takeSharedFiles() async => const <ImportFile>[];

/// The picture or PDF at [path], named [name] (the file's own name when
/// `null`); `null` when it cannot be read, [ImportFile.tooLarge] when it is
/// larger than [FileLimit.picture]. A [temporary] file is the runner's copy
/// and is deleted once read.
Future<ImportFile?> readSharedFile(
  String path, {
  String? name,
  String? mime,
  bool temporary = false,
}) async {
  final File file = File(path);
  final String fileName = name ?? file.uri.pathSegments.last;
  try {
    return await importFileWithin(
      name: fileName,
      kind:
          mime == 'application/pdf' || importKindOf(fileName) == ImportKind.pdf
          ? ImportKind.pdf
          : ImportKind.image,
      size: await file.length(),
      read: file.readAsBytes,
    );
  } on FileSystemException {
    return null;
  } finally {
    if (temporary) {
      try {
        await file.delete();
      } on FileSystemException {
        // Gone already; the system clears its cache anyway.
      }
    }
  }
}
