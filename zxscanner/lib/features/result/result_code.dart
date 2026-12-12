import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Offset;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_zxing/content.dart';

import '../../data/code_details.dart';
import '../../data/code_picture.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/providers.dart';

/// One code as the result page shows it: the barcode and its content, and,
/// for a code in History, its row with the folder and tags.
@immutable
final class ResultCode {
  const ResultCode({
    required this.barcode,
    required this.content,
    this.row,
    this.folder,
    this.tags = const <String>[],
  });

  /// A code just read, not (or not yet) in History: everything the engine
  /// told is known, such as the version and the error correction.
  factory ResultCode.read(Barcode barcode) =>
      ResultCode(barcode: barcode, content: barcode.content);

  /// A code from History. History keeps the format, the text, for binary
  /// data the bytes, the picture of a matrix code's modules, and what the
  /// engine told of a scanned code (version, error correction, rotation…);
  /// the barcode is built again from them, so its position is not known,
  /// nor the engine's details of codes saved before they were kept.
  factory ResultCode.stored(
    CodeRow row, {
    String? folder,
    List<String> tags = const <String>[],
  }) {
    final Barcode barcode = barcodeOfRow(row);
    return ResultCode(
      barcode: barcode,
      content: barcode.content,
      row: row,
      folder: folder,
      tags: tags,
    );
  }

  /// The barcode.
  final Barcode barcode;

  /// What it holds.
  final BarcodeContent content;

  /// Its row in History; `null` for a code not kept there.
  final CodeRow? row;

  /// The name of its folder in History.
  final String? folder;

  /// The names of its tags in History.
  final List<String> tags;

  /// A one-time password kept without its secret (D-04): only who it is
  /// for is known, from the row's title.
  bool get otpWithoutSecret =>
      row != null && row!.kind == 'otp' && row!.payload.isEmpty;
}

/// [row] as a barcode: what the content parser needs to read it as it was
/// read the first time, with the modules History kept of a matrix code and
/// what the engine told of it.
/// GS1 and binary data are known only from the barcode, so they come from
/// the kind History filed the code under.
Barcode barcodeOfRow(CodeRow row) {
  final BarcodeContentType type = switch (row.kind) {
    'binary' => BarcodeContentType.binary,
    'gs1' => BarcodeContentType.gs1,
    _ => BarcodeContentType.text,
  };
  final Uint8List bytes =
      row.bytes ??
      (type == BarcodeContentType.gs1
          // The text is the human readable form: parse that.
          ? Uint8List(0)
          : Uint8List.fromList(utf8.encode(row.payload)));
  final BarcodeFormat format = _format(row.format);
  return withCodeDetails(
    Barcode(
      format: format,
      text: row.payload,
      bytes: bytes,
      contentType: type,
      position: const BarcodePosition(
        topLeft: Offset.zero,
        topRight: Offset.zero,
        bottomRight: Offset.zero,
        bottomLeft: Offset.zero,
      ),
      symbol: keptSymbol(row.picture, format),
    ),
    row.details,
  );
}

BarcodeFormat _format(String name) {
  for (final BarcodeFormat f in BarcodeFormat.values) {
    if (f.name == name) {
      return f;
    }
  }
  return BarcodeFormat.unknown;
}

/// The code [id] of History with its folder and tags, as it changes;
/// `null` once it is deleted or when there is none.
final StreamProviderFamily<ResultCode?, String> storedResultProvider =
    StreamProvider.autoDispose.family<ResultCode?, String>(
      (Ref ref, String id) => _stored(ref.watch(historyProvider), id),
    );

Stream<ResultCode?> _stored(HistoryRepository history, String id) async* {
  // Changing the tags touches the code, so the row's stream covers them.
  await for (final CodeRow? row in history.watchById(id)) {
    if (row == null) {
      yield null;
      continue;
    }
    final List<TagRow> tags = await history.tagsOf(id);
    String? folder;
    if (row.folderId case final String folderId) {
      final List<FolderRow> folders = await history.watchFolders().first;
      for (final FolderRow f in folders) {
        if (f.id == folderId) {
          folder = f.name;
        }
      }
    }
    yield ResultCode.stored(
      row,
      folder: folder,
      tags: <String>[for (final TagRow t in tags) t.name],
    );
  }
}
