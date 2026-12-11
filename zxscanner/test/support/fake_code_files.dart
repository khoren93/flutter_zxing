import 'dart:typed_data';

import 'package:zxscanner/platform/code_files.dart';

/// [CodeFiles] that only record what was asked.
class FakeCodeFiles implements CodeFiles {
  /// The file [pickFile] gives; `null` is a cancel.
  PickedFile? file;

  /// The picture [pickLogo] gives.
  Uint8List? logo;

  /// What [saveToPhotos] answers: saved, refused, or the share sheet.
  bool? photosSaved = true;

  /// Every file handed on, as (how, name).
  final List<(String, String)> sent = <(String, String)>[];

  /// The bytes of the last file handed on.
  Uint8List? last;

  @override
  Future<PickedFile?> pickFile() async => file;

  @override
  Future<Uint8List?> pickLogo({int side = 256}) async => logo;

  @override
  Future<void> share(Uint8List bytes, String name, String mimeType) async {
    sent.add(('share', name));
    last = bytes;
  }

  @override
  Future<bool> save(Uint8List bytes, String name, String mimeType) async {
    sent.add(('save', name));
    last = bytes;
    return true;
  }

  @override
  Future<bool?> saveToPhotos(Uint8List png, String name) async {
    sent.add(('photos', name));
    last = png;
    return photosSaved;
  }

  @override
  Future<void> printPdf(Uint8List pdf, String name) async {
    sent.add(('print', name));
    last = pdf;
  }

  @override
  Future<bool> copyImage(Uint8List png) async {
    sent.add(('copy', ''));
    last = png;
    return true;
  }
}
