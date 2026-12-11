import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pasteboard/pasteboard.dart';

import '../features/import/import_models.dart';
import 'file_limits.dart';
import 'paste/file_bytes.dart';

/// Where files to read come from: the photo library, the file picker and
/// the clipboard. Tests put a fake in its place. Files larger than
/// [FileLimit.picture] come unread, as [ImportFile.tooLarge].
abstract interface class ImportSources {
  /// Photos picked from the library, one or several; empty when the user
  /// cancels.
  Future<List<ImportFile>> photos();

  /// Pictures and PDFs picked from files; empty when the user cancels.
  Future<List<ImportFile>> files();

  /// The pictures and PDFs copied as files, else a copied picture, else
  /// the copied text; [name] names what has no file name. Empty when the
  /// clipboard holds none of these.
  Future<List<ImportFile>> clipboard(String name);
}

/// The last part of [path], the file's name.
String _fileName(String path) => path.split(RegExp(r'[/\\]')).last;

/// The system's sources.
class SystemImportSources implements ImportSources {
  const SystemImportSources();

  @override
  Future<List<ImportFile>> photos() async {
    final List<XFile> picked;
    try {
      picked = await ImagePicker().pickMultiImage();
    } on PlatformException {
      return const <ImportFile>[];
    }
    return <ImportFile>[
      for (final XFile file in picked)
        ?await importFileWithin(
          name: file.name,
          kind: ImportKind.image,
          size: await file.length(),
          read: file.readAsBytes,
        ),
    ];
  }

  @override
  Future<List<ImportFile>> files() async {
    final List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: <String>[...imageExtensions, 'pdf'],
      );
    } on PlatformException {
      return const <ImportFile>[];
    }
    return <ImportFile>[
      for (final PlatformFile file in picked)
        if (importKindOf(file.name) case final ImportKind kind)
          ?await importFileWithin(
            name: file.name,
            kind: kind,
            size: await file.length(),
            read: file.readAsBytes,
          ),
    ];
  }

  @override
  Future<List<ImportFile>> clipboard(String name) async {
    // Files copied in the Finder, the Explorer or a file manager.
    if (!kIsWeb) {
      final List<ImportFile> copied = <ImportFile>[];
      for (final String path
          in await _guard(Pasteboard.files) ?? const <String>[]) {
        final ImportKind? kind = importKindOf(path);
        final ImportFile? file = kind == null
            ? null
            : await importFileWithin(
                name: _fileName(path),
                kind: kind,
                size: await fileSize(path),
                read: () => readFileBytes(path),
              );
        if (file != null) {
          copied.add(file);
        }
      }
      if (copied.isNotEmpty) {
        return copied;
      }
    }
    final Uint8List? image = await _guard(() => Pasteboard.image);
    if (image != null && image.isNotEmpty) {
      return <ImportFile>[
        ?await importFileWithin(
          name: name,
          kind: ImportKind.image,
          size: image.length,
          read: () async => image,
        ),
      ];
    }
    final String? text = (await _guard(
      () => Clipboard.getData(Clipboard.kTextPlain),
    ))?.text?.trim();
    return text == null || text.isEmpty
        ? const <ImportFile>[]
        : <ImportFile>[ImportFile.text(text, name: name)];
  }

  /// [read], or `null` where the system refuses or has no such clipboard.
  static Future<T?> _guard<T>(Future<T?> Function() read) async {
    try {
      return await read();
    } on Object {
      return null;
    }
  }
}

/// The app's [ImportSources]; tests override it.
final Provider<ImportSources> importSourcesProvider = Provider<ImportSources>(
  (Ref ref) => const SystemImportSources(),
);
