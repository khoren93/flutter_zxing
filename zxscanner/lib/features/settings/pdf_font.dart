import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../data/pdf_font.dart';
import '../../platform/pdf_font.dart';
import '../../ui/buttons.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../result/online_facts_panel.dart' show OnlineAskDialog;

/// Whether the downloadable PDF font has [rune]: Latin Extended-A,
/// Cyrillic, Armenian, punctuation and currency signs (what the site cuts
/// it down to).
bool pdfFontCovers(int rune) =>
    (rune >= 0x20 && rune <= 0x17F) ||
    (rune >= 0x0400 && rune <= 0x058F) ||
    (rune >= 0xFB13 && rune <= 0xFB17) ||
    (rune >= 0x2010 && rune <= 0x203A) ||
    (rune >= 0x20A0 && rune <= 0x20C0) ||
    rune == 0x2116 ||
    rune == 0x2122 ||
    rune == 0x2212;

/// Whether [texts] have a letter that a PDF's built-in fonts lack
/// ([builtIn] says which they show) and the PDF font has.
bool needsPdfFont(Iterable<String> texts, bool Function(int rune) builtIn) {
  for (final String t in texts) {
    for (final int r in t.runes) {
      if (!builtIn(r) && pdfFontCovers(r)) {
        return true;
      }
    }
  }
  return false;
}

/// What the label sheets of the library show without a font: Latin-1.
bool labelSheetShows(int rune) =>
    PdfFont.builtInCanShow(String.fromCharCode(rune));

/// The PDF font for a PDF of [texts]: `null` when they do not need it
/// (see [needsPdfFont]). Else the downloaded font, or, when the user
/// agrees, the font downloaded now; `null` when they say Not now or the
/// download fails, and the PDF is made without it, with `?` for those
/// letters.
Future<PdfFont?> pdfFontFor(
  BuildContext context,
  WidgetRef ref,
  Iterable<String> texts,
  bool Function(int rune) builtIn,
) async {
  if (!needsPdfFont(texts, builtIn)) {
    return null;
  }
  final PdfFontState have = await ref.read(pdfFontProvider.future);
  if (have.font != null) {
    return have.font;
  }
  if (!context.mounted) {
    return null;
  }
  final bool yes = await askPdfFont(context);
  if (!yes || !context.mounted) {
    return null;
  }
  return _download(context, ref);
}

/// Asks before the font is downloaded: what is requested and from where.
Future<bool> askPdfFont(BuildContext context) async {
  final AppLocalizations l10n = context.l10n;
  final bool? yes = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => OnlineAskDialog(
      title: l10n.pdfFontAskTitle,
      body: l10n.pdfFontAskBody(kilobytes(pdfFontExpectedSize)),
      confirm: l10n.pdfFontDownload,
    ),
  );
  return yes ?? false;
}

/// Downloads the font; says so when it fails.
Future<PdfFont?> _download(BuildContext context, WidgetRef ref) async {
  final AppLocalizations l10n = context.l10n;
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  try {
    return await ref.read(pdfFontProvider.notifier).download();
  } on Object {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.pdfFontFailed),
          behavior: SnackBarBehavior.floating,
        ),
      );
    return null;
  }
}

/// [bytes] in whole kilobytes, at least 1.
int kilobytes(int bytes) => bytes <= 1024 ? 1 : (bytes / 1024).round();

/// The row of Settings › Online features that downloads or deletes the PDF
/// font.
class PdfFontRow extends ConsumerWidget {
  const PdfFontRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final PdfFontState? state = ref.watch(pdfFontProvider).value;
    final bool busy = state == null || state.downloading;
    final bool saved = state?.font != null;
    return ZxRow(
      leading: const ZxIconTile(ZxIcons.text),
      title: l10n.pdfFontTitle,
      detail: switch (state) {
        PdfFontState(downloading: true) => l10n.pdfFontDownloading,
        PdfFontState(font: PdfFont(), :final int size) => l10n.pdfFontSaved(
          kilobytes(size),
        ),
        _ => l10n.pdfFontMissing(kilobytes(pdfFontExpectedSize)),
      },
      trailing: saved
          ? ZxButton(
              label: l10n.pdfFontDelete,
              kind: ZxButtonKind.text,
              onPressed: () =>
                  unawaited(ref.read(pdfFontProvider.notifier).delete()),
            )
          : ZxButton(
              label: l10n.pdfFontDownload,
              kind: ZxButtonKind.text,
              onPressed: busy
                  ? null
                  : () async {
                      if (await askPdfFont(context) && context.mounted) {
                        await _download(context, ref);
                      }
                    },
            ),
    );
  }
}
