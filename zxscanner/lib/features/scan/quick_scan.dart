import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';

import '../../app/preferences.dart';
import '../../data/code_picture.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../data/scanned.dart';
import '../../platform/code_readers.dart';
import '../../platform/system_actions.dart';

/// What a scan without a page found: the codes saved to History, the
/// first of them copied.
final class QuickScan {
  const QuickScan(this.saved);

  /// The codes saved, in the order read.
  final List<CodeRow> saved;

  CodeRow? get first => saved.firstOrNull;
}

/// Reads [picture] without opening a page, as the menu bar does while the
/// window may be hidden: every code goes into History with [origin], and
/// the first one's text onto the clipboard (not a secret's). `null` for a
/// file that is not a picture.
Future<QuickScan?> quickScan(
  WidgetRef ref,
  Uint8List picture,
  CodeOrigin origin,
) async {
  final List<Barcode> codes;
  try {
    codes = await ref.read(codeReadersProvider).readImage(picture);
  } on ImageDecodeException {
    return null;
  }
  // From a picture only a matrix code's modules are kept: there is no
  // cut-out of a camera frame.
  final bool pictures = ref.read(picturesProvider);
  final List<NewCode> entries = <NewCode>[
    for (final Barcode code in codes)
      if (scannedCode(
            code,
            origin,
            picture: pictures ? ModulePicture.of(code)?.bytes : null,
          )
          case final NewCode entry)
        entry,
  ];
  if (entries.isEmpty) {
    return const QuickScan(<CodeRow>[]);
  }
  final List<CodeRow> saved = await ref.read(historyProvider).addAll(entries);
  final String text = saved.first.payload;
  if (text.isNotEmpty) {
    await ref.read(systemActionsProvider).copy(text);
  }
  return QuickScan(saved);
}
