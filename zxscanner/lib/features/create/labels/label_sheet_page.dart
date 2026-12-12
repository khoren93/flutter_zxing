import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/l10n.dart';
import '../../../app/routes.dart';
import '../../../platform/capabilities.dart';
import '../../../platform/code_files.dart';
import '../../../platform/code_maker.dart';
import '../../../ui/buttons.dart';
import '../../../ui/controls.dart';
import '../../../ui/icons.dart';
import '../../../ui/surfaces.dart';
import '../../../ui/theme.dart';
import '../../../ui/tokens.dart';
import '../../import/import_start.dart' show showNotice;
import '../../settings/pdf_font.dart';
import '../code_image.dart';
import '../create_widgets.dart';
import 'label_batch.dart';
import 'label_papers.dart';
import 'label_widgets.dart';

/// Whether the user's country prints on US Letter: the device's region,
/// which the app's language (`en`, `ru`, `hy`, with no country) does not
/// carry.
bool usesLetter(BuildContext context) {
  final PlatformDispatcher d = View.of(context).platformDispatcher;
  for (final Locale locale in <Locale>[d.locale, ...d.locales]) {
    if (locale.countryCode case final String country? when country.isNotEmpty) {
      return _letterCountries.contains(country.toUpperCase());
    }
  }
  return false;
}

const Set<String> _letterCountries = <String>{
  'US',
  'CA',
  'MX',
  'PH',
  'CL',
  'CO',
  'VE',
};

/// The codes of Many codes on label paper (board ZxsCreateSheet): the
/// paper, a page of the sheet as it prints, and the PDF to print or share.
class LabelSheetPage extends ConsumerStatefulWidget {
  const LabelSheetPage({super.key});

  @override
  ConsumerState<LabelSheetPage> createState() => _LabelSheetPageState();
}

class _LabelSheetPageState extends ConsumerState<LabelSheetPage> {
  int _page = 0;

  /// The longer side of each code in millimetres; `null` as large as fits.
  double? _codeSize;
  LabelOrder _order = LabelOrder.rows;

  /// The label the first code goes on, from 1: the ones before it are
  /// already used. Kept within the paper's labels.
  int _startAt = 1;
  bool _busy = false;
  double? _progress;

  BarcodeLabelSheet _sheet(LabelBatch batch, LabelPaper paper) => paper.sheet(
    writer: batch.writer,
    style: batch.style,
    caption: batch.caption,
    codeSize: _codeSize,
    order: _order,
    startAt: math.min(_startAt, paper.columns * paper.rows),
  );

  /// Makes the PDF and hands it to [send].
  Future<void> _run(
    LabelBatch batch,
    LabelPaper paper,
    Future<bool> Function(Uint8List pdf, String name) send, {
    String? done,
  }) async {
    if (_busy) {
      return;
    }
    final AppLocalizations l = context.l10n;
    setState(() {
      _busy = true;
      _progress = 0;
    });
    try {
      // Cyrillic or Armenian captions need the downloaded font.
      final PdfFont? font = batch.caption
          ? await pdfFontFor(context, ref, batch.items, labelSheetShows)
          : null;
      if (!mounted) {
        return;
      }
      final Uint8List pdf = await ref
          .read(codeMakerProvider)
          .labelSheetPdf(
            _sheet(batch, paper),
            batch.items,
            onProgress: (int done, int total) {
              if (mounted && total > 0) {
                setState(() => _progress = done / total);
              }
            },
            font: font,
          );
      final String name =
          'labels-${paper.code.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}.pdf';
      final bool ok = await send(pdf, name);
      if (mounted && ok && done != null) {
        showNotice(context, done);
      }
    } on BarcodeWriteException {
      if (mounted) {
        showNotice(context, l.labelsItemFailed);
      }
    } on ArgumentError {
      if (mounted) {
        showNotice(context, l.labelsNoRoom);
      }
    } on Object {
      if (mounted) {
        showNotice(context, l.createExportFailed);
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final LabelBatch? batch = ref.watch(labelBatchProvider);
    final LabelPaper paper = ref
        .watch(paperChoiceProvider)
        .paper(letter: usesLetter(context));
    if (batch == null || batch.items.isEmpty) {
      return LabelsScaffold(
        title: l.labelsSheet,
        children: <Widget>[
          CreateNote(text: l.labelsNoCodes),
          ZxButton(
            label: l.labelsManyTitle,
            kind: ZxButtonKind.primary,
            expand: true,
            onPressed: () => context.go(createManyPath),
          ),
        ],
      );
    }
    final BarcodeLabelSheet sheet = _sheet(batch, paper);
    final int pages = sheet.pageCount(batch.items.length);
    final int page = math.min(_page, pages - 1);
    final CodeFiles files = ref.watch(codeFilesProvider);
    final bool canShare = ref.watch(capabilitiesProvider).canShare;
    Future<bool> save(Uint8List b, String n) =>
        files.save(b, n, 'application/pdf');
    Future<bool> share(Uint8List b, String n) async {
      await files.share(b, n, 'application/pdf');
      return true;
    }

    // The code can be as long as the label's longer side.
    final double longest = math.max(paper.labelWidth, paper.labelHeight);
    final double step = longest > 60 ? 5 : 2;
    final double? size = _codeSize;
    final int startAt = sheet.startAt;
    final String pdfLabel = _progress != null
        ? l.labelsMaking((_progress! * 100).round())
        : l.labelsPdfPages(pages);
    return LabelsScaffold(
      title: l.labelsSheet,
      actions: <Widget>[
        ZxIconButton(
          icon: ZxIcons.folder,
          tooltip: l.createFiles,
          onPressed: _busy
              ? null
              : () => unawaited(
                  _run(batch, paper, save, done: l.createFileSaved),
                ),
        ),
      ],
      footer: Row(
        children: <Widget>[
          Expanded(
            child: ZxButton(
              label: l.createPrint,
              icon: ZxIcons.printer,
              expand: true,
              onPressed: _busy
                  ? null
                  : () => unawaited(
                      _run(batch, paper, (Uint8List b, String n) async {
                        await files.printPdf(b, n);
                        return true;
                      }),
                    ),
            ),
          ),
          const SizedBox(width: space2),
          Expanded(
            child: ZxButton(
              key: const ValueKey<String>('labels-pdf'),
              label: pdfLabel,
              icon: canShare ? ZxIcons.share : ZxIcons.folder,
              kind: ZxButtonKind.primary,
              expand: true,
              onPressed: _busy
                  ? null
                  : () => unawaited(
                      canShare
                          ? _run(batch, paper, share)
                          : _run(batch, paper, save, done: l.createFileSaved),
                    ),
            ),
          ),
        ],
      ),
      children: <Widget>[
        ZxGroup(
          children: <Widget>[
            ZxRow(
              leading: PaperTile(paper),
              title: paper.name,
              detail:
                  '${paperSummary(context, paper)} · '
                  '${paperSizeName(context, paper.paper)}',
              trailing: Text(
                l.labelsChange,
                style: ZxTheme.of(context).text.label.copyWith(
                  color: ZxTheme.of(context).colors.lockInk,
                  letterSpacing: 0,
                ),
              ),
              semanticLabel: l.labelsChangePaper(paper.name),
              onTap: () => unawaited(context.push(labelPaperPath)),
            ),
          ],
        ),
        _Stage(
          sheet: sheet,
          items: batch.items,
          page: page,
          pages: pages,
          onPage: (int p) => setState(() => _page = p),
        ),
        ZxGroup(
          children: <Widget>[
            ZxRow(
              title: l.labelsStartAt,
              detail: l.labelsStartAtDetail,
              trailing: LabelStepper(
                key: const ValueKey<String>('labels-start-at'),
                label: l.labelsStartAt,
                value: '$startAt',
                onLess: startAt > 1
                    ? () => setState(() => _startAt = startAt - 1)
                    : null,
                onMore: startAt < sheet.labelsPerPage
                    ? () => setState(() => _startAt = startAt + 1)
                    : null,
              ),
            ),
            ZxRow(
              title: l.createCodeSize,
              trailing: LabelStepper(
                label: l.createCodeSize,
                width: 72,
                value: size == null
                    ? l.labelsAuto
                    : '${mmText(context, size)} ${l.labelsMm}',
                onLess: size == null
                    ? null
                    : () => setState(
                        () =>
                            _codeSize = size - step < step ? null : size - step,
                      ),
                onMore: size != null && size + step > longest
                    ? null
                    : () => setState(
                        () => _codeSize = size == null
                            ? math.min(longest, step * 5).floorToDouble()
                            : size + step,
                      ),
              ),
            ),
            ZxRow(
              title: l.labelsCaption,
              trailing: ZxSwitch(
                value: batch.caption,
                semanticLabel: l.labelsCaption,
                onChanged: (bool on) =>
                    ref.read(labelBatchProvider.notifier).caption(on: on),
              ),
            ),
            ZxRow(
              title: l.labelsOrder,
              trailing: ZxSegmented<LabelOrder>(
                semanticLabel: l.labelsOrder,
                segments: <ZxSegment<LabelOrder>>[
                  ZxSegment<LabelOrder>(LabelOrder.rows, l.labelsOrderRows),
                  ZxSegment<LabelOrder>(
                    LabelOrder.columns,
                    l.labelsOrderColumns,
                  ),
                ],
                value: _order,
                onChanged: (LabelOrder o) => setState(() => _order = o),
              ),
            ),
          ],
        ),
        CreateNote(text: l.labelsActualSize),
      ],
    );
  }
}

/// A page of the sheet on a dotted stage, with buttons to turn the pages.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.sheet,
    required this.items,
    required this.page,
    required this.pages,
    required this.onPage,
  });

  final BarcodeLabelSheet sheet;
  final List<String> items;
  final int page;
  final int pages;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l = context.l10n;
    return Container(
      height: 410,
      decoration: BoxDecoration(
        color: c.raised,
        borderRadius: BorderRadius.circular(radiusLg + 6),
        border: Border.all(color: c.line, width: zx.edgeWidth),
      ),
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 66),
              child: Center(
                child: AspectRatio(
                  aspectRatio: sheet.paper.width / sheet.paper.height,
                  child: LabelSheetPreview(
                    sheet: sheet,
                    items: items,
                    page: page,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 10,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: ShapeDecoration(
                  color: c.raised,
                  shape: StadiumBorder(
                    side: BorderSide(color: c.line, width: zx.edgeWidth),
                  ),
                  shadows: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x1F0E1218),
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ZxIconButton(
                      icon: ZxIcons.back,
                      tooltip: l.labelsPreviousPage,
                      flat: true,
                      onPressed: page > 0 ? () => onPage(page - 1) : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          l.labelsPageOf(page + 1, pages),
                          style: zx.text.label.copyWith(
                            color: c.ink,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ),
                    ZxIconButton(
                      icon: ZxIcons.chev,
                      tooltip: l.labelsNextPage,
                      flat: true,
                      onPressed: page < pages - 1
                          ? () => onPage(page + 1)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One page of [sheet] as it prints: white paper, each label with its code
/// and caption where the PDF puts them. The codes are made through the
/// app's code maker, as every other preview.
class LabelSheetPreview extends StatelessWidget {
  const LabelSheetPreview({
    required this.sheet,
    required this.items,
    required this.page,
    super.key,
  });

  final BarcodeLabelSheet sheet;
  final List<String> items;
  final int page;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double k = box.maxWidth / sheet.paper.width;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(3),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x240E1218),
                blurRadius: 28,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: <Widget>[
              for (int slot = 0; slot < sheet.labelsPerPage; slot++)
                _label(zx, slot, k),
            ],
          ),
        );
      },
    );
  }

  Widget _label(ZxTheme zx, int slot, double k) {
    final Rect r = sheet.labelRect(slot);
    final int? index = sheet.itemAt(page, slot, items.length);
    final bool used = page == 0 && slot < sheet.startAt - 1;
    final String? item = index == null ? null : items[index];
    final double pad = sheet.padding * k;
    final double caption = sheet.caption ? sheet.captionSize * k : 0;
    final double? side = sheet.codeSize == null ? null : sheet.codeSize! * k;
    return Positioned(
      left: r.left * k,
      top: r.top * k,
      width: r.width * k,
      height: r.height * k,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(math.min(4, r.height * k / 6)),
          border: Border.all(color: const Color(0x380E1218), width: 0.5),
        ),
        clipBehavior: Clip.antiAlias,
        padding: used ? null : EdgeInsets.all(pad),
        child: used
            ? const CustomPaint(
                key: ValueKey<String>('labels-used'),
                painter: _UsedLabel(),
                child: SizedBox.expand(),
              )
            : item == null
            ? null
            : Column(
                children: <Widget>[
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        child: SizedBox(
                          width: side ?? math.max(1, r.width * k - 2 * pad),
                          child: CodeImage(
                            spec: CodeSpec(
                              format: sheet.writer.format,
                              payload: item,
                            ),
                            style: sheet.style,
                            size: side ?? math.max(1, r.width * k - 2 * pad),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (caption > 0)
                    SizedBox(
                      height: caption,
                      child: FittedBox(
                        child: Text(
                          item,
                          maxLines: 1,
                          style: zx.text.payload.copyWith(
                            color: const Color(0xFF0E1218),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// A label already used: thin diagonal hatching, as on the board.
class _UsedLabel extends CustomPainter {
  const _UsedLabel();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint line = Paint()
      ..color = const Color(0x120E1218)
      ..strokeWidth = 2.1;
    // 45° lines 4.2 apart along the width, across the whole label.
    for (double x = -size.height; x < size.width; x += 4.2) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), line);
    }
  }

  @override
  bool shouldRepaint(_UsedLabel oldDelegate) => false;
}
