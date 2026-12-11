import 'dart:io';

import '../../features/import/import_models.dart';

/// What was shared to the installed web app; only browsers have this
/// (`shared_files_web.dart`).
Future<List<ImportFile>> takeSharedFiles() async => const <ImportFile>[];

/// The picture or PDF at [path], named [name] (the file's own name when
/// `null`); `null` when it cannot be read. A [temporary] file is the
/// runner's copy and is deleted once read.
Future<ImportFile?> readSharedFile(
  String path, {
  String? name,
  String? mime,
  bool temporary = false,
}) async {
  final File file = File(path);
  final String fileName = name ?? file.uri.pathSegments.last;
  try {
    return ImportFile.data(
      name: fileName,
      kind:
          mime == 'application/pdf' || importKindOf(fileName) == ImportKind.pdf
          ? ImportKind.pdf
          : ImportKind.image,
      bytes: await file.readAsBytes(),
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
