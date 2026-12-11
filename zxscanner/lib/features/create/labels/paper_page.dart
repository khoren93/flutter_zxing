import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart' show PaperSize;
import 'package:flutter_zxing/scanner.dart' show ScannerIcon;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/l10n.dart';
import '../../../app/routes.dart';
import '../../../ui/buttons.dart';
import '../../../ui/controls.dart';
import '../../../ui/dropdown.dart';
import '../../../ui/fields.dart';
import '../../../ui/icons.dart';
import '../../../ui/surfaces.dart';
import '../../../ui/theme.dart';
import '../../../ui/tokens.dart';
import '../create_widgets.dart';
import 'label_batch.dart';
import 'label_papers.dart';
import 'label_sheet_page.dart' show usesLetter;
import 'label_widgets.dart';

/// The catalogue of label paper (board ZxsCreatePaper): searched by the
/// number on the box, filtered by maker and page size; picking a paper
/// goes back to the sheet.
class PaperPage extends ConsumerStatefulWidget {
  const PaperPage({super.key});

  @override
  ConsumerState<PaperPage> createState() => _PaperPageState();
}

class _PaperPageState extends ConsumerState<PaperPage> {
  final TextEditingController _query = TextEditingController();
  PaperFilter _filter = PaperFilter.all;
  PaperSize? _size;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _pick(LabelPaper paper) {
    ref.read(paperChoiceProvider.notifier).pick(paper);
    context.pop();
  }

  Future<void> _custom() async {
    final bool? saved = await context.push<bool>(labelPaperNewPath);
    if (saved == true && mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final PaperChoice choice = ref.watch(paperChoiceProvider);
    final LabelPaper current = choice.paper(letter: usesLetter(context));
    final PaperSize size =
        _size ?? (isLetter(current.paper) ? PaperSize.letter : PaperSize.a4);
    final String query = _query.text;
    final List<LabelPaper> all = <LabelPaper>[
      ...choice.mine,
      ...paperCatalogue,
    ];
    final List<LabelPaper> found = filterPapers(
      all,
      filter: _filter,
      query: query,
      size: size,
    );
    final List<LabelPaper> recent = <LabelPaper>[
      for (final String id in choice.recent) ?paperById(id, mine: choice.mine),
    ];
    Widget row(LabelPaper p) {
      final bool on = p.id == current.id;
      return Semantics(
        selected: on,
        child: ZxRow(
          key: ValueKey<String>('paper-${p.id}'),
          leading: PaperTile(p),
          title: p.name,
          detail: <String>[
            paperSummary(context, p),
            if (query.trim().isNotEmpty) paperSizeName(context, p.paper),
            if (p.also.isNotEmpty) l.labelsAlso(p.also.join(', ')),
          ].join(' · '),
          trailing: on
              ? ScannerIcon(
                  ZxIcons.check,
                  size: 20,
                  color: ZxTheme.of(context).colors.lockInk,
                )
              : null,
          onTap: () => _pick(p),
        ),
      );
    }

    return LabelsScaffold(
      title: l.labelsPaper,
      children: <Widget>[
        ZxSearchField(
          controller: _query,
          hint: l.labelsPaperSearch,
          clearLabel: l.labelsClearSearch,
          onChanged: (_) => setState(() {}),
        ),
        Row(
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    for (final PaperFilter f in PaperFilter.values) ...<Widget>[
                      ZxChip(
                        label: switch (f) {
                          PaperFilter.all => l.labelsFilterAll,
                          PaperFilter.avery => 'Avery',
                          PaperFilter.herma => 'Herma',
                          PaperFilter.averyUs => 'Avery US',
                          PaperFilter.mine => l.labelsFilterMine,
                        },
                        selected: f == _filter,
                        onTap: () => setState(() {
                          _filter = f;
                          // US sheets are Letter; the others mostly A4.
                          if (f == PaperFilter.averyUs) {
                            _size = PaperSize.letter;
                          } else if (f == PaperFilter.avery ||
                              f == PaperFilter.herma) {
                            _size = PaperSize.a4;
                          }
                        }),
                      ),
                      const SizedBox(width: space2),
                    ],
                  ],
                ),
              ),
            ),
            ZxSegmented<PaperSize>(
              semanticLabel: l.labelsPaperSize,
              segments: const <ZxSegment<PaperSize>>[
                ZxSegment<PaperSize>(PaperSize.a4, 'A4'),
                ZxSegment<PaperSize>(PaperSize.letter, 'Letter'),
              ],
              value: size,
              onChanged: (PaperSize s) => setState(() => _size = s),
            ),
          ],
        ),
        if (recent.isNotEmpty && query.trim().isEmpty) ...<Widget>[
          ZxSectionLabel(l.labelsUsedBefore),
          ZxGroup(
            children: <Widget>[for (final LabelPaper p in recent) row(p)],
          ),
        ],
        ZxSectionLabel(
          query.trim().isEmpty
              ? '${paperSizeName(context, size)} · ${l.labelsSheets(found.length)}'
              : l.labelsFound(found.length),
        ),
        if (found.isEmpty)
          CreateNote(text: l.labelsNoPaper)
        else
          ZxGroup(children: <Widget>[for (final LabelPaper p in found) row(p)]),
        ZxGroup(
          children: <Widget>[
            ZxRow(
              leading: const ZxIconTile(ZxIcons.plus),
              title: l.labelsOwnPaper,
              detail: l.labelsOwnPaperDetail,
              chevron: true,
              onTap: () => unawaited(_custom()),
            ),
          ],
        ),
      ],
    );
  }
}

/// The page sizes the user's own paper can have.
const List<PaperSize> _pageSizes = <PaperSize>[
  PaperSize.a4,
  PaperSize.letter,
  PaperSize.a5,
  PaperSize.legal,
];

/// The user's own label paper, measured (board ZxsCreatePaper, custom):
/// the grid, the label size, the margins and gaps, and whether it fits.
class CustomPaperPage extends ConsumerStatefulWidget {
  const CustomPaperPage({super.key});

  @override
  ConsumerState<CustomPaperPage> createState() => _CustomPaperPageState();
}

class _CustomPaperPageState extends ConsumerState<CustomPaperPage> {
  late final TextEditingController _name = TextEditingController(
    text: context.l10n.labelsOwnPaperName,
  );
  PaperSize _page = PaperSize.a4;
  int _columns = 3;
  int _rows = 8;
  final Map<String, TextEditingController> _mm =
      <String, TextEditingController>{
        'width': TextEditingController(text: '70'),
        'height': TextEditingController(text: '37'),
        'top': TextEditingController(text: '0.5'),
        'left': TextEditingController(text: '0'),
        'columnGap': TextEditingController(text: '0'),
        'rowGap': TextEditingController(text: '0'),
      };

  @override
  void dispose() {
    _name.dispose();
    for (final TextEditingController c in _mm.values) {
      c.dispose();
    }
    super.dispose();
  }

  double? _value(String key) =>
      double.tryParse(_mm[key]!.text.trim().replaceAll(',', '.'));

  /// The paper the fields describe; `null` while a number is missing.
  LabelPaper? get _paper {
    final double? w = _value('width');
    final double? h = _value('height');
    final double? top = _value('top');
    final double? left = _value('left');
    final double? cg = _value('columnGap');
    final double? rg = _value('rowGap');
    if (w == null || h == null || top == null || left == null) {
      return null;
    }
    if (cg == null || rg == null) {
      return null;
    }
    return LabelPaper(
      id: 'mine-${DateTime.now().microsecondsSinceEpoch}',
      maker: PaperMaker.mine,
      code: _name.text.trim(),
      paper: _page,
      columns: _columns,
      rows: _rows,
      labelWidth: w,
      labelHeight: h,
      left: left,
      top: top,
      columnGap: cg,
      rowGap: rg,
    );
  }

  Widget _field(String key, String label) => Expanded(
    child: ZxTextField(
      key: ValueKey<String>('paper-$key'),
      label: label,
      controller: _mm[key],
      unit: context.l10n.labelsMm,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() {}),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final LabelPaper? paper = _paper;
    final bool fits = paper != null && paper.fits;
    final String pageName = paperSizeName(context, _page);
    final String fit = paper == null
        ? l.labelsFillIn
        : l.labelsFits(
            pageName,
            '${mmText(context, paper.labelsWidth)} × '
                '${mmText(context, paper.labelsHeight)} ${l.labelsMm}',
            '${mmText(context, _page.width)} × ${mmText(context, _page.height)}',
          );
    final String tooBig = paper == null
        ? fit
        : l.labelsTooBig(
            pageName,
            '${mmText(context, paper.left + paper.labelsWidth)} × '
                '${mmText(context, paper.top + paper.labelsHeight)} '
                '${l.labelsMm}',
            '${mmText(context, _page.width)} × ${mmText(context, _page.height)}',
          );
    return LabelsScaffold(
      title: l.labelsPaper,
      footer: ZxButton(
        label: l.labelsSavePaper,
        kind: ZxButtonKind.primary,
        large: true,
        expand: true,
        onPressed: fits && _name.text.trim().isNotEmpty
            ? () {
                ref.read(paperChoiceProvider.notifier).addMine(paper);
                context.pop(true);
              }
            : null,
      ),
      children: <Widget>[
        ZxTextField(
          key: const ValueKey<String>('paper-name'),
          label: l.labelsPaperName,
          controller: _name,
          onChanged: (_) => setState(() {}),
        ),
        CreateLabelled(
          label: l.labelsPage,
          child: ZxDropdown<PaperSize>(
            semanticLabel: l.labelsPage,
            value: _page,
            items: <ZxDropdownItem<PaperSize>>[
              for (final PaperSize s in _pageSizes)
                ZxDropdownItem<PaperSize>(
                  s,
                  '${paperSizeName(context, s)} · '
                  '${mmText(context, s.width)} × ${mmText(context, s.height)} '
                  '${l.labelsMm}',
                  icon: ZxIcons.file,
                ),
            ],
            onChanged: (PaperSize s) => setState(() => _page = s),
          ),
        ),
        Row(
          children: <Widget>[
            Container(
              width: 96,
              height: 132,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ZxTheme.of(context).colors.raised,
                borderRadius: BorderRadius.circular(radiusLg),
                border: Border.all(color: ZxTheme.of(context).colors.line),
              ),
              child: paper == null ? null : PaperGlyph(paper, height: 110),
            ),
            const SizedBox(width: space3),
            Expanded(
              child: ZxGroup(
                children: <Widget>[
                  ZxRow(
                    title: l.labelsAcross,
                    trailing: LabelStepper(
                      label: l.labelsAcross,
                      value: '$_columns',
                      width: 32,
                      onLess: _columns > 1
                          ? () => setState(() => _columns--)
                          : null,
                      onMore: _columns < 20
                          ? () => setState(() => _columns++)
                          : null,
                    ),
                  ),
                  ZxRow(
                    title: l.labelsDown,
                    trailing: LabelStepper(
                      label: l.labelsDown,
                      value: '$_rows',
                      width: 32,
                      onLess: _rows > 1 ? () => setState(() => _rows--) : null,
                      onMore: _rows < 40 ? () => setState(() => _rows++) : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        Row(
          children: <Widget>[
            _field('width', l.labelsLabelWidth),
            const SizedBox(width: space2),
            _field('height', l.labelsLabelHeight),
          ],
        ),
        Row(
          children: <Widget>[
            _field('top', l.labelsTopMargin),
            const SizedBox(width: space2),
            _field('left', l.labelsLeftMargin),
          ],
        ),
        Row(
          children: <Widget>[
            _field('columnGap', l.labelsGapAcross),
            const SizedBox(width: space2),
            _field('rowGap', l.labelsGapDown),
          ],
        ),
        CreateNote(
          icon: fits ? ZxIcons.okcircle : ZxIcons.warn,
          tone: fits ? CreateNoteTone.ok : CreateNoteTone.bad,
          text: fits ? fit : tooBig,
        ),
      ],
    );
  }
}
