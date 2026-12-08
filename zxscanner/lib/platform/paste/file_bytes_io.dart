import 'dart:io';
import 'dart:typed_data';

/// The bytes of the file at [path], `null` when it cannot be read.
Future<Uint8List?> readFileBytes(String path) async {
  try {
    return await File(path).readAsBytes();
  } on FileSystemException {
    return null;
  }
}
