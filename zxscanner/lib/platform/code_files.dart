import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:share_plus/share_plus.dart';

import 'file_limits.dart';
import 'host/host.dart' as host;
import 'system_channel.dart';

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
  /// Any file: a backup, a table, a list or a file for a code; `null` when
  /// the user cancels. Throws [FileTooLarge] for one larger than
  /// [FileLimit.data].
  Future<PickedFile?> pickFile();

  /// A picture for a logo, made at most [side] pixels and PNG; `null` when
  /// the user cancels or it is not a picture. Throws [FileTooLarge] for one
  /// larger than [FileLimit.picture].
  Future<Uint8List?> pickLogo({int side = 256});

  /// Opens the share sheet with a file.
  Future<void> share(Uint8List bytes, String name, String mimeType);

  /// Asks where to save a file; `false` when the user cancels.
  Future<bool> save(Uint8List bytes, String name, String mimeType);

  /// Puts a PNG into the photo library: `true` when saved, `false` when
  /// the user keeps the library closed to the app, `null` when it went to
  /// the share sheet instead (an older Android).
  Future<bool?> saveToPhotos(Uint8List png, String name);

  /// Prints a PDF: the system's print dialog on phones and Macs; the PDF
  /// opened in the default app (Windows, Linux) or a browser tab, which
  /// print it. Throws when nothing took it.
  Future<void> printPdf(Uint8List pdf, String name);

  /// Puts a PNG on the clipboard; `false` where the system cannot.
  Future<bool> copyImage(Uint8List png);
}

/// The system's [CodeFiles]. The photo library and the print dialog come
/// from the runners over [systemChannel].
class SystemCodeFiles implements CodeFiles {
  const SystemCodeFiles({
    this._platform,
    this._isWeb = kIsWeb,
    this._channel = systemChannel,
    this._handFile = host.handFile,
  });

  final TargetPlatform? _platform;
  final bool _isWeb;
  final MethodChannel _channel;
  final Future<bool> Function(
    Uint8List bytes,
    String name,
    String mimeType, {
    bool view,
  })
  _handFile;

  TargetPlatform get _system => _platform ?? defaultTargetPlatform;

  @override
  Future<PickedFile?> pickFile() async {
    try {
      final List<PlatformFile> picked = await FilePicker.pickFiles();
      if (picked.isEmpty) {
        return null;
      }
      final PlatformFile file = picked.first;
      final Uint8List? bytes = await readWithin(
        FileLimit.data,
        name: file.name,
        size: await file.length(),
        read: file.readAsBytes,
      );
      return bytes == null ? null : PickedFile(file.name, bytes);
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
    final PlatformFile file = picked.first;
    final Uint8List? bytes = await readWithin(
      FileLimit.picture,
      name: file.name,
      size: await file.length(),
      read: file.readAsBytes,
    );
    if (bytes == null) {
      return null;
    }
    try {
      final ui.Codec codec = await ui.instantiateImageCodec(
        bytes,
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
  Future<bool?> saveToPhotos(Uint8List png, String name) async {
    final String? answer = await _channel.invokeMethod<String>(
      'saveToPhotos',
      <String, Object?>{'bytes': png, 'name': name},
    );
    switch (answer) {
      case 'done':
        return true;
      case 'denied':
        return false;
      default:
        await share(png, name, 'image/png');
        return null;
    }
  }

  @override
  Future<void> printPdf(Uint8List pdf, String name) async {
    final bool dialog =
        !_isWeb &&
        (_system == TargetPlatform.android ||
            _system == TargetPlatform.iOS ||
            _system == TargetPlatform.macOS);
    if (dialog) {
      final String? answer = await _channel.invokeMethod<String>(
        'printPdf',
        <String, Object?>{'bytes': pdf, 'name': name},
      );
      if (answer == 'failed') {
        throw StateError('This device does not print');
      }
      return;
    }
    if (!await _handFile(pdf, name, 'application/pdf', view: true)) {
      throw StateError('No app opens a PDF here');
    }
  }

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
