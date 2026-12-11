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

/// The size of the file at [path] in bytes, `null` when it cannot be told.
Future<int?> fileSize(String path) async {
  try {
    return await File(path).length();
  } on FileSystemException {
    return null;
  }
}
