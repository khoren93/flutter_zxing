import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:zxscanner/features/import/import_models.dart';
import 'package:zxscanner/platform/code_readers.dart';
import 'package:zxscanner/platform/import_sources.dart';

/// A file whose bytes are its name, so the fake reader knows it.
ImportFile fakeFile(String name) => ImportFile.data(
  name: name,
  kind: importKindOf(name) ?? ImportKind.image,
  bytes: Uint8List.fromList(utf8.encode(name)),
);

/// [CodeReaders] that answer from tables keyed by file name.
class FakeCodeReaders implements CodeReaders {
  FakeCodeReaders({
    this.images = const <String, List<Barcode>>{},
    this.pdfs = const <String, List<List<Barcode>>>{},
    this.passwords = const <String, String>{},
    this.parts = const <String, List<Barcode>>{},
  });

  /// The codes of each picture; a name missing here is not a picture.
  final Map<String, List<Barcode>> images;

  /// The codes of each page of each PDF.
  final Map<String, List<List<Barcode>>> pdfs;

  /// The password of each locked PDF.
  final Map<String, String> passwords;

  /// The codes in a part of each picture, wherever the part is.
  final Map<String, List<Barcode>> parts;

  /// The last part read.
  Rect? lastPart;

  /// Called before each page is read, with its index.
  void Function(int page)? beforePage;

  @override
  Future<List<Barcode>> readImage(Uint8List bytes) async {
    final List<Barcode>? codes = images[utf8.decode(bytes)];
    if (codes == null) {
      throw const ImageDecodeException('not a picture');
    }
    return codes;
  }

  @override
  Future<List<Barcode>> readPart(Uint8List bytes, Rect part) async {
    lastPart = part;
    final String name = utf8.decode(bytes);
    if (!images.containsKey(name)) {
      throw const ImageDecodeException('not a picture');
    }
    return parts[name] ?? const <Barcode>[];
  }

  @override
  Future<OpenPdf> openPdf(Uint8List bytes, {String? password}) async {
    final String name = utf8.decode(bytes);
    final List<List<Barcode>>? pages = pdfs[name];
    if (pages == null) {
      throw const FormatException('not a PDF');
    }
    final String? wanted = passwords[name];
    if (wanted != null && password != wanted) {
      throw PdfPasswordNeeded(wrong: password != null);
    }
    return _FakePdf(pages, this);
  }
}

class _FakePdf implements OpenPdf {
  _FakePdf(this._pages, this._readers);

  final List<List<Barcode>> _pages;
  final FakeCodeReaders _readers;

  @override
  int get pageCount => _pages.length;

  @override
  Future<PageRead> readPage(int index) async {
    _readers.beforePage?.call(index);
    return PageRead(codes: _pages[index]);
  }

  @override
  Future<void> close() async {}
}

/// [ImportSources] that give what a test set.
class FakeImportSources implements ImportSources {
  List<ImportFile> nextPhotos = const <ImportFile>[];
  List<ImportFile> nextFiles = const <ImportFile>[];

  /// The clipboard: pictures, PDFs or text; empty when unset.
  List<ImportFile> Function(String name)? nextClipboard;

  /// Holds the photo picker open until completed, as a person takes time
  /// to pick; `null` answers at once.
  Completer<void>? photosOpen;

  /// How many times each source was asked.
  int photosAsked = 0;
  int filesAsked = 0;
  int clipboardAsked = 0;

  @override
  Future<List<ImportFile>> photos() async {
    photosAsked++;
    await photosOpen?.future;
    return nextPhotos;
  }

  @override
  Future<List<ImportFile>> files() async {
    filesAsked++;
    return nextFiles;
  }

  @override
  Future<List<ImportFile>> clipboard(String name) async {
    clipboardAsked++;
    return nextClipboard?.call(name) ?? const <ImportFile>[];
  }
}
