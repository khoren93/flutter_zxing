import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/core.dart';

import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/library.dart';
import '../../data/providers.dart';
import '../../platform/code_maker.dart';
import 'code_design.dart';
import 'create_draft.dart';
import 'create_kinds.dart';

/// How many codes made lately Create shows.
const int madeLatelyShown = 5;

/// The codes made lately, newest first: the few Create shows, not every
/// code ever made.
final StreamProvider<List<CodeRow>> madeLatelyProvider =
    StreamProvider<List<CodeRow>>(
      (Ref ref) => ref
          .watch(historyProvider)
          .watchNewest(
            const HistoryFilter(origins: <CodeOrigin>{CodeOrigin.created}),
            madeLatelyShown,
          ),
    );

/// My codes in their order, with their codes.
final StreamProvider<List<(MyCodeRow, CodeRow)>> myCodesProvider =
    StreamProvider<List<(MyCodeRow, CodeRow)>>(
      (Ref ref) => ref.watch(libraryProvider).watchMyCodes(),
    );

/// What `Codes.design` keeps of a made code: its style, and the kind and
/// values of its form so it can be edited again.
final class SavedDesign {
  const SavedDesign({required this.style, this.kind, this.values});

  /// Reads `Codes.design`; a missing or unknown one is the classic style.
  factory SavedDesign.decode(String? text) {
    CreateKind? kind;
    Map<String, String>? values;
    if (text != null) {
      try {
        final Object? json = jsonDecode(text);
        if (json is Map<String, Object?>) {
          kind = CreateKind.values.asNameMap()[json['kind']];
          if (json['values'] case final Map<String, Object?> v) {
            values = <String, String>{
              for (final MapEntry<String, Object?> e in v.entries)
                if (e.value is String) e.key: e.value! as String,
            };
          }
        }
      } on FormatException {
        // Drawn classic below.
      }
    }
    return SavedDesign(
      style: CodeDesign.decode(text),
      kind: kind,
      values: values,
    );
  }

  final CodeDesign style;
  final CreateKind? kind;
  final Map<String, String>? values;

  String encode() => jsonEncode(<String, Object?>{
    'v': 1,
    'kind': ?kind?.name,
    'values': ?values,
    'style': style.toJson(),
  });
}

/// The format a row names, or `null` for one this version does not know.
BarcodeFormat? formatNamed(String name) =>
    BarcodeFormat.values.asNameMap()[name];

/// How to draw a History row again; `null` when it cannot be: a one-time
/// password keeps no secret, so it has no payload. The error correction is
/// the one its kind's standard fixes, else the one of its design.
CodeSpec? specOfRow(CodeRow row) {
  final BarcodeFormat? format = formatNamed(row.format);
  final Uint8List? bytes = row.kind == 'binary' ? row.bytes : null;
  if (format == null || !format.canWrite) {
    return null;
  }
  if (bytes == null && row.payload.isEmpty) {
    return null;
  }
  return CodeSpec(
    format: format,
    payload: bytes == null ? row.payload : null,
    bytes: bytes,
    gs1: row.kind == 'gs1',
    errorCorrection: _fixedOf(row),
  ).withErrorCorrection(
    CodeDesign.decode(row.design).errorCorrectionFor(format),
  );
}

/// The error correction [row]'s kind fixes: M for EPC and QR-bill codes,
/// and for payments saved before their kind was kept.
ErrorCorrection? _fixedOf(CodeRow row) {
  final SavedDesign saved = SavedDesign.decode(row.design);
  return saved.kind == null
      ? (row.kind == 'payment' ? ErrorCorrection.medium : null)
      : fixedErrorCorrection(saved.kind);
}

/// Saves a made code into History (origin `created`) with its design, and
/// into My codes when [mine]. With [replacing], the id of a made code
/// being edited, it takes that code's place instead of adding one (a new
/// one when that code is gone). Returns the History row.
Future<CodeRow> saveMadeCode(
  HistoryRepository history,
  LibraryRepository library, {
  required CreateDraft draft,
  required DraftBuild build,
  required CodeDesign design,
  bool mine = false,
  String? replacing,
}) async {
  // A one-time password keeps no secret in History (D-04), so its form
  // values go without it too.
  final bool secret = draft.kind == CreateKind.otp;
  final NewCode code = NewCode(
    origin: CodeOrigin.created,
    format: draft.format.name,
    payload: secret ? '' : build.payload ?? '',
    bytes: build.bytes,
    kind: historyKind(draft, build),
    title: historyTitle(draft, build),
    sourceDetail: draft.fileName,
    design: SavedDesign(
      style: design,
      kind: draft.kind,
      values: <String, String>{
        for (final MapEntry<String, String> e in draft.values.entries)
          if (!(secret && e.key == 'secret')) e.key: e.value,
      },
    ).encode(),
  );
  final CodeRow row =
      (replacing == null ? null : await history.replace(replacing, code)) ??
      await history.add(code);
  if (mine) {
    await library.addMyCode(row.id);
  }
  return row;
}
