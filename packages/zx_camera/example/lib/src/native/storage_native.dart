// The app's files: in its documents.
import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<File> _file(String name) async =>
    File('${(await getApplicationDocumentsDirectory()).path}/$name');

/// The text kept as [name], if there is one.
Future<String?> loadText(String name) async {
  final file = await _file(name);
  return file.existsSync() ? file.readAsString() : null;
}

/// Keeps [text] as [name].
Future<void> saveText(String name, String text) async =>
    (await _file(name)).writeAsString(text);
