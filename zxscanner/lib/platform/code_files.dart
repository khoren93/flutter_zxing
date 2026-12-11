import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:share_plus/share_plus.dart';

/// A file picked to put into a code.
@immutable
final class PickedFile {
  const PickedFile(this.name, this.bytes);

  final String name;
  final Uint8List bytes;
}

/// Where made codes go and what Create picks: share, save, the photo
/// library, print, the clipboard; a file for a code, a picture for a logo.
/// Tests put a recorder in its place.
abstract interface class CodeFiles {
  /// Any file; `null` when the user cancels.
  Future<PickedFile?> pickFile();

  /// A picture for a logo, made at most [side] pixels and PNG; `null` when
  /// the user cancels or it is not a picture.
  Future<Uint8List?> pickLogo({int side = 256});

  /// Opens the share sheet with a file.
  Future<void> share(Uint8List bytes, String name, String mimeType);

  /// Asks where to save a file; `false` when the user cancels.
  Future<bool> save(Uint8List bytes, String name, String mimeType);

  /// Puts a PNG into the photo library.
  Future<void> saveToPhotos(Uint8List png, String name);

  /// Prints a PDF.
  Future<void> printPdf(Uint8List pdf, String name);

  /// Puts a PNG on the clipboard; `false` where the system cannot.
  Future<bool> copyImage(Uint8List png);
}

/// The system's [CodeFiles].
///
/// Saving to Photos and printing go through the share sheet for now: it
/// offers "Save Image" and "Print" on iOS, iPadOS and macOS. A photo
/// library and a print dialog of their own need packages the app does
/// not have yet.
class SystemCodeFiles implements CodeFiles {
  const SystemCodeFiles();

  @override
  Future<PickedFile?> pickFile() async {
    try {
      final List<PlatformFile> picked = await FilePicker.pickFiles();
      if (picked.isEmpty) {
        return null;
      }
      final PlatformFile file = picked.first;
      return PickedFile(file.name, await file.readAsBytes());
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<Uint8List?> pickLogo({int side = 256}) async {
    final List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles(type: FileType.image);
    } on PlatformException {
      return null;
    }
    if (picked.isEmpty) {
      return null;
    }
    try {
      final ui.Codec codec = await ui.instantiateImageCodec(
        await picked.first.readAsBytes(),
        targetWidth: side,
      );
      final ui.FrameInfo frame = await codec.getNextFrame();
      final ByteData? png = await frame.image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      return png?.buffer.asUint8List();
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> share(Uint8List bytes, String name, String mimeType) async {
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile.fromData(bytes, mimeType: mimeType, name: name)],
        fileNameOverrides: <String>[name],
      ),
    );
  }

  @override
  Future<bool> save(Uint8List bytes, String name, String mimeType) async {
    try {
      return await FilePicker.saveFile(
            fileName: name,
            bytes: bytes,
            mimeType: mimeType,
          ) !=
          null;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> saveToPhotos(Uint8List png, String name) =>
      share(png, name, 'image/png');

  @override
  Future<void> printPdf(Uint8List pdf, String name) =>
      share(pdf, name, 'application/pdf');

  @override
  Future<bool> copyImage(Uint8List png) async {
    if (kIsWeb) {
      return false;
    }
    try {
      await Pasteboard.writeImage(png);
      return true;
    } on Exception {
      return false;
    }
  }
}

/// The app's [CodeFiles]; tests override it.
final Provider<CodeFiles> codeFilesProvider = Provider<CodeFiles>(
  (Ref ref) => const SystemCodeFiles(),
);
