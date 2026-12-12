import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/l10n.dart';
import '../../../app/routes.dart';
import '../../../platform/code_files.dart';
import '../../../platform/code_maker.dart';
import '../../../platform/file_limits.dart';
import '../../../ui/buttons.dart';
import '../../../ui/controls.dart';
import '../../../ui/dropdown.dart';
import '../../../ui/fields.dart';
import '../../../ui/icons.dart';
import '../../../ui/surfaces.dart';
import '../../../ui/theme.dart';
import '../../../ui/tokens.dart';
import '../../import/import_start.dart' show showNotice;
import '../../settings/pdf_font.dart';
import '../code_design.dart';
import '../code_image.dart';
import '../create_kinds.dart';
import '../create_widgets.dart';
import '../style_editor.dart';
import 'label_batch.dart';
import 'label_widgets.dart';

/// Formats that print their digits under the bars themselves: no caption.
const Set<BarcodeFormat> _retail = <BarcodeFormat>{
  BarcodeFormat.ean13,
  BarcodeFormat.ean8,
  BarcodeFormat.upcA,
  BarcodeFormat.upcE,
  BarcodeFormat.isbn,
};

/// Many codes at once (board ZxsCreateMany): numbered from a pattern, a
/// list typed or pasted, or a column of a CSV file; checked as they
/// change, then put on a label sheet or saved as a PDF.
class ManyCodesPage extends ConsumerStatefulWidget {
  const ManyCodesPage({super.key});

  @override
  ConsumerState<ManyCodesPage> createState() => ManyCodesPageState();
}

class ManyCodesPageState extends ConsumerState<ManyCodesPage> {
  BatchSource _source = BatchSource.numbered;
  BarcodeFormat _format = BarcodeFormat.qrCode;
  String _style = _builtIn('Classic');
  bool _caption = true;

  final TextEditingController _pattern = TextEditingController(text: 'AA{n:6}');
  final TextEditingController _start = TextEditingController(text: '1');
  final TextEditingController _step = TextEditingController(text: '1');
  final TextEditingController _count = TextEditingController(text: '1000');
  BatchCheckDigit _checkDigit = BatchCheckDigit.none;

  final TextEditingController _list = TextEditingController();
  bool _unique = false;
  bool _keepRepeats = false;

  CsvBatch? _csv;
  bool _header = true;
  int _column = 0;

  /// Codes left out after a check found they do not fit.
  final Set<String> _skip = <String>{};

  /// The problems of the codes; `null` while they are checked.
  List<BarcodeItemIssue>? _issues = const <BarcodeItemIssue>[];
  int _checking = 0;
  bool _busy = false;

  static String _builtIn(String name) => 'builtin:$name';

  @override
  void initState() {
    super.initState();
    for (final TextEditingController c in <TextEditingController>[
      _pattern,
      _start,
      _step,
      _count,
      _list,
    ]) {
      c.addListener(_changed);
    }
    scheduleMicrotask(() => unawaited(_check()));
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _pattern,
      _start,
      _step,
      _count,
      _list,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed() {
    if (mounted) {
      setState(() {});
      unawaited(_check());
    }
  }

  void _update(VoidCallback change) {
    setState(change);
    unawaited(_check());
  }

  /// The codes the form makes now.
  List<String> get items => switch (_source) {
    BatchSource.numbered => _numbering.items ?? const <String>[],
    BatchSource.list =>
      _listBatch.items.where((String i) => !_skip.contains(i)).toList(),
    BatchSource.csv => <String>[
      for (final ({int row, String item}) r in _csvItems)
        if (!_skip.contains(r.item)) r.item,
    ],
  };

  ({SerialItems? items, NumberingProblem? problem}) get _numbering => numbering(
    pattern: _pattern.text,
    start: _start.text,
    step: _step.text,
    count: _count.text,
    checkDigit: _checkDigit,
  );

  ListBatch get _listBatch => ListBatch.of(_list.text, unique: _unique);

  List<({int row, String item})> get _csvItems =>
      _csv?.items(column: _column, header: _header) ??
      const <({int row, String item})>[];

  BarcodeWriter get _writer => BarcodeWriter(
    _format,
    errorCorrection: _design.errorCorrectionFor(_format),
  );

  CodeDesign get _design {
    if (_style.startsWith('builtin:')) {
      return builtInDesigns[_style.substring(8)] ?? const CodeDesign();
    }
    for (final SavedStyle s
        in ref.read(savedStylesProvider).value ?? const <SavedStyle>[]) {
      if ('saved:${s.row.id}' == _style) {
        return s.design;
      }
    }
    return const CodeDesign();
  }

  /// Checks the codes against the format; a later check wins.
  Future<void> _check() async {
    if (!mounted) {
      return;
    }
    final int run = ++_checking;
    final List<String> all = items;
    if (all.isEmpty) {
      setState(() => _issues = const <BarcodeItemIssue>[]);
      return;
    }
    setState(() => _issues = null);
    final CodeMaker maker = ref.read(codeMakerProvider);
    List<BarcodeItemIssue> found;
    try {
      found = await itemIssues(maker, _writer, all);
    } on Object catch (e) {
      found = <BarcodeItemIssue>[BarcodeItemIssue(0, all.first, '$e')];
    }
    if (mounted && run == _checking) {
      setState(() => _issues = found);
    }
  }

  void _setFormat(BarcodeFormat f) => _update(() {
    _format = f;
    _caption = !_retail.contains(f);
    _skip.clear();
  });

  Future<void> _pickCsv() async {
    final AppLocalizations l = context.l10n;
    final PickedFile? file;
    try {
      file = await ref.read(codeFilesProvider).pickFile();
    } on FileTooLarge catch (e) {
      if (mounted) {
        showNotice(context, l.fileTooLarge(e.name, e.limit.megabytes));
      }
      return;
    }
    if (file == null || !mounted) {
      return;
    }
    final CsvBatch csv = CsvBatch.parse(
      file.name,
      utf8.decode(file.bytes, allowMalformed: true),
    );
    if (csv.rows.isEmpty) {
      showNotice(context, l.labelsCsvEmpty);
      return;
    }
    _update(() {
      _csv = csv;
      _header = true;
      _column = csv.guessColumn(header: true);
      _skip.clear();
    });
  }

  /// Hands the codes to the label sheet.
  void _toSheet() {
    ref
        .read(labelBatchProvider.notifier)
        .set(
          LabelBatch(
            items: items,
            format: _format,
            design: _design,
            caption: _caption,
          ),
        );
    unawaited(context.push(labelSheetPath));
  }

  /// Saves the codes as one PDF, one code a page.
  Future<void> _files() async {
    if (_busy) {
      return;
    }
    final AppLocalizations l = context.l10n;
    // Read now: the page may be gone once the PDF is made.
    final CodeMaker maker = ref.read(codeMakerProvider);
    final CodeFiles files = ref.read(codeFilesProvider);
    setState(() => _busy = true);
    try {
      final bool linear = _format.isLinear;
      final BarcodeLabelSheet sheet = BarcodeLabelSheet(
        paper: linear ? const PaperSize(70, 40) : const PaperSize(50, 56),
        columns: 1,
        rows: 1,
        margin: const EdgeInsets.all(3),
        padding: 0,
        caption: _caption,
        writer: _writer,
        style: _design.copyWith(frame: () => null).toStyle(),
      );
      final PdfFont? font = _caption
          ? await pdfFontFor(context, ref, items, labelSheetShows)
          : null;
      if (!mounted) {
        return;
      }
      final Uint8List pdf = await maker.labelSheetPdf(sheet, items, font: font);
      final bool saved = await files.save(pdf, 'codes.pdf', 'application/pdf');
      if (mounted && saved) {
        showNotice(context, l.createFileSaved);
      }
    } on Object {
      if (mounted) {
        showNotice(context, l.createExportFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  /// A number with the user's thousands separator: 1 000.
  String _n(int n) => NumberFormat.decimalPattern(
    Localizations.localeOf(context).toLanguageTag(),
  ).format(n);

  /// What a code's problem says: the library's words in English, a short
  /// sentence in other languages.
  String _problem(BarcodeItemIssue issue) {
    final AppLocalizations l = context.l10n;
    return Localizations.localeOf(context).languageCode == 'en'
        ? issue.message
        : l.labelsNotFit(_format.displayName);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final List<String> all = items;
    final bool ready =
        all.isNotEmpty && _issues != null && _issues!.isEmpty && !_busy;
    return LabelsScaffold(
      title: l.labelsManyTitle,
      footer: Row(
        children: <Widget>[
          Expanded(
            child: ZxButton(
              label: l.createFiles,
              icon: ZxIcons.file,
              expand: true,
              onPressed: ready ? () => unawaited(_files()) : null,
            ),
          ),
          const SizedBox(width: space2),
          Expanded(
            child: ZxButton(
              label: l.labelsSheet,
              icon: ZxIcons.sheet,
              kind: ZxButtonKind.primary,
              expand: true,
              onPressed: ready ? _toSheet : null,
            ),
          ),
        ],
      ),
      children: <Widget>[
        ZxSegmented<BatchSource>(
          semanticLabel: l.labelsSourceLabel,
          expand: true,
          segments: <ZxSegment<BatchSource>>[
            ZxSegment<BatchSource>(BatchSource.numbered, l.labelsNumbered),
            ZxSegment<BatchSource>(BatchSource.list, l.labelsList),
            const ZxSegment<BatchSource>(BatchSource.csv, 'CSV'),
          ],
          value: _source,
          onChanged: (BatchSource s) => _update(() {
            _source = s;
            _skip.clear();
          }),
        ),
        _formatAndStyle(context),
        ...switch (_source) {
          BatchSource.numbered => _numbered(context, all),
          BatchSource.list => _listed(context),
          BatchSource.csv => _fromCsv(context),
        },
      ],
    );
  }

  Widget _formatAndStyle(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final List<SavedStyle> saved =
        ref.watch(savedStylesProvider).value ?? const <SavedStyle>[];
    return Row(
      children: <Widget>[
        Expanded(
          child: ZxDropdown<BarcodeFormat>(
            key: const ValueKey<String>('labels-format'),
            semanticLabel: l.labelsFormat,
            value: _format,
            items: <ZxDropdownItem<BarcodeFormat>>[
              for (final BarcodeFormat f in writableFormats)
                ZxDropdownItem<BarcodeFormat>(
                  f,
                  f.displayName,
                  icon: f.isLinear ? ZxIcons.barcode : ZxIcons.qr,
                ),
            ],
            onChanged: _setFormat,
          ),
        ),
        const SizedBox(width: space2),
        Expanded(
          child: ZxDropdown<String>(
            semanticLabel: l.createStyle,
            value: _style,
            items: <ZxDropdownItem<String>>[
              for (final String name in builtInDesigns.keys)
                ZxDropdownItem<String>(
                  _builtIn(name),
                  name == 'Classic' ? l.createStyleClassic : name,
                  icon: ZxIcons.palette,
                ),
              for (final SavedStyle s in saved)
                ZxDropdownItem<String>(
                  'saved:${s.row.id}',
                  s.row.name,
                  icon: ZxIcons.palette,
                ),
            ],
            onChanged: (String s) => setState(() => _style = s),
          ),
        ),
      ],
    );
  }

  List<Widget> _numbered(BuildContext context, List<String> all) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final NumberingProblem? problem = _numbering.problem;
    String? error(NumberingProblem p) => problem == p
        ? switch (p) {
            NumberingProblem.pattern => l.labelsPatternProblem('{n}', '{n:6}'),
            NumberingProblem.start => l.labelsStartProblem,
            NumberingProblem.step => l.labelsStepProblem,
            NumberingProblem.count => l.labelsCountProblem,
            NumberingProblem.tooMany => l.labelsTooMany(_n(maxBatch)),
            NumberingProblem.checkDigit => l.labelsCheckDigitProblem,
          }
        : null;
    final List<BarcodeItemIssue>? issues = _issues;
    return <Widget>[
      if (all.isNotEmpty)
        _FirstCode(
          item: all.first,
          format: _format,
          style: _design.copyWith(frame: () => null).toStyle(),
          of: l.labelsFirstOf(_n(all.length)),
          pill: issues == null
              ? LabelPill(text: l.labelsChecking)
              : issues.isEmpty
              ? LabelPill(
                  text: l.labelsAllFit(_n(all.length)),
                  icon: ZxIcons.check,
                  tone: CreateNoteTone.ok,
                )
              : LabelPill(
                  text: l.labelsItemNotFit(issues.first.item),
                  icon: ZxIcons.warn,
                  tone: CreateNoteTone.bad,
                ),
        ),
      if (issues != null && issues.isNotEmpty)
        CreateNote(
          icon: ZxIcons.warn,
          tone: CreateNoteTone.bad,
          text: _problem(issues.first),
        ),
      ZxTextField(
        key: const ValueKey<String>('labels-pattern'),
        label: l.labelsPattern,
        controller: _pattern,
        mono: true,
        help: l.labelsPatternHelp('{n:6}'),
        error: error(NumberingProblem.pattern),
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: ZxTextField(
              key: const ValueKey<String>('labels-start'),
              label: l.labelsStart,
              controller: _start,
              keyboardType: TextInputType.number,
              error: error(NumberingProblem.start),
            ),
          ),
          const SizedBox(width: space2),
          Expanded(
            child: ZxTextField(
              key: const ValueKey<String>('labels-step'),
              label: l.labelsStep,
              controller: _step,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              error: error(NumberingProblem.step),
            ),
          ),
          const SizedBox(width: space2),
          Expanded(
            child: ZxTextField(
              key: const ValueKey<String>('labels-count'),
              label: l.labelsCount,
              controller: _count,
              keyboardType: TextInputType.number,
              error:
                  error(NumberingProblem.count) ??
                  error(NumberingProblem.tooMany),
            ),
          ),
        ],
      ),
      CreateLabelled(
        label: l.labelsCheckDigit,
        child: ZxSegmented<BatchCheckDigit>(
          semanticLabel: l.labelsCheckDigit,
          segments: <ZxSegment<BatchCheckDigit>>[
            ZxSegment<BatchCheckDigit>(
              BatchCheckDigit.none,
              l.labelsCheckDigitNone,
            ),
            const ZxSegment<BatchCheckDigit>(BatchCheckDigit.gs1, 'GS1'),
            const ZxSegment<BatchCheckDigit>(BatchCheckDigit.luhn, 'Luhn'),
          ],
          value: _checkDigit,
          onChanged: (BatchCheckDigit d) => _update(() => _checkDigit = d),
        ),
      ),
      if (error(NumberingProblem.checkDigit) case final String e)
        CreateNote(icon: ZxIcons.warn, tone: CreateNoteTone.bad, text: e),
      if (all.isNotEmpty)
        Text(
          '${all.take(3).join(' · ')}'
          '${all.length > 3 ? ' … ${all.last}' : ''}',
          key: const ValueKey<String>('labels-series'),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: zx.text.payload.copyWith(color: zx.colors.inkMuted),
        ),
    ];
  }

  List<Widget> _listed(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ListBatch batch = _listBatch;
    final List<String> all = items;
    final String? repeated = batch.repeated;
    return <Widget>[
      ZxTextField(
        key: const ValueKey<String>('labels-list'),
        label: l.labelsOnePerLine,
        controller: _list,
        mono: true,
        maxLines: 10,
        help: <String>[
          l.labelsCodes(all.length),
          if (batch.emptyLines > 0) l.labelsEmptyLeftOut(batch.emptyLines),
        ].join(' · '),
      ),
      if (repeated != null && !_unique && !_keepRepeats)
        IssueCard(
          tone: CreateNoteTone.warn,
          title: batch.repeats == 1
              ? l.labelsTwice(repeated)
              : l.labelsRepeats(batch.repeats),
          detail: l.labelsTwiceDetail,
          actions: <Widget>[
            _Chip(
              label: l.labelsKeepBoth,
              onTap: () => setState(() => _keepRepeats = true),
            ),
            _Chip(
              label: l.labelsOneLabel,
              onTap: () => _update(() => _unique = true),
            ),
          ],
        ),
      ?_issueCard(context, null),
      ZxGroup(
        children: <Widget>[
          ZxRow(
            title: l.labelsCaption,
            detail: l.labelsCaptionDetail,
            trailing: ZxSwitch(
              value: _caption,
              semanticLabel: l.labelsCaption,
              onChanged: (bool on) => setState(() => _caption = on),
            ),
          ),
        ],
      ),
    ];
  }

  /// The first code that does not fit and the ways out; `null` when all
  /// fit. [rowOf] gives an item's row in the CSV file.
  Widget? _issueCard(BuildContext context, int? Function(String)? rowOf) {
    final AppLocalizations l = context.l10n;
    final List<BarcodeItemIssue>? issues = _issues;
    if (issues == null || issues.isEmpty) {
      return null;
    }
    final BarcodeItemIssue first = issues.first;
    final int? row = rowOf?.call(first.item);
    final int bad = issues.map((BarcodeItemIssue i) => i.item).toSet().length;
    return IssueCard(
      key: const ValueKey<String>('labels-issue'),
      tone: CreateNoteTone.bad,
      title: row == null
          ? l.labelsItemProblem(first.item, _problem(first))
          : l.labelsRowProblem(row, first.item, _problem(first)),
      detail: issues.length > 1 ? l.labelsLikeIt(issues.length - 1) : null,
      actions: <Widget>[
        _Chip(
          label: l.labelsLeaveOut(issues.length),
          onTap: () => _update(
            () => _skip.addAll(<String>[
              for (final BarcodeItemIssue i in issues) i.item,
            ]),
          ),
        ),
        if (bad > 0 && _format != BarcodeFormat.code128 && _format.isLinear)
          _Chip(
            label: l.labelsUseCode128,
            onTap: () => _setFormat(BarcodeFormat.code128),
          ),
      ],
    );
  }

  List<Widget> _fromCsv(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final CsvBatch? csv = _csv;
    if (csv == null) {
      return <Widget>[
        ZxGroup(
          children: <Widget>[
            ZxRow(
              leading: const ZxIconTile(ZxIcons.table),
              title: l.labelsCsvPick,
              detail: l.labelsCsvPickDetail,
              chevron: true,
              onTap: () => unawaited(_pickCsv()),
            ),
          ],
        ),
      ];
    }
    final List<String> names = csv.columnNames(header: _header);
    final List<({int row, String item})> cells = _csvItems;
    int? rowOf(String item) {
      for (final ({int row, String item}) c in cells) {
        if (c.item == item) {
          return c.row;
        }
      }
      return null;
    }

    final List<BarcodeItemIssue>? issues = _issues;
    final int? badRow = issues == null || issues.isEmpty
        ? null
        : rowOf(issues.first.item);
    return <Widget>[
      ZxGroup(
        children: <Widget>[
          ZxRow(
            leading: const ZxIconTile(ZxIcons.table),
            title: csv.name,
            detail:
                '${l.labelsRows(csv.rows.length)} · '
                '${l.labelsSeparatedBy(csv.separator == '\t' ? 'Tab' : csv.separator)}',
            trailing: Text(
              l.labelsReplace,
              style: zx.text.label.copyWith(
                color: zx.colors.lockInk,
                letterSpacing: 0,
              ),
            ),
            onTap: () => unawaited(_pickCsv()),
          ),
        ],
      ),
      Row(
        children: <Widget>[
          Expanded(child: ZxSectionLabel(l.labelsColumn)),
          Text(
            l.labelsHeaderRow,
            style: zx.text.label.copyWith(
              color: zx.colors.inkMuted,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(width: space2),
          ZxSwitch(
            value: _header,
            semanticLabel: l.labelsHeaderRow,
            onChanged: (bool on) => _update(() {
              _header = on;
              _skip.clear();
            }),
          ),
        ],
      ),
      Wrap(
        spacing: space2,
        runSpacing: space2,
        children: <Widget>[
          for (int i = 0; i < names.length && i < 24; i++)
            ZxChip(
              label: names[i],
              selected: i == _column,
              onTap: () => _update(() {
                _column = i;
                _skip.clear();
              }),
            ),
        ],
      ),
      _CsvTable(csv: csv, header: _header, column: _column, badRow: badRow),
      ?_issueCard(context, rowOf),
    ];
  }
}

/// A plain chip that does one thing.
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      ZxChip(label: label, selected: false, onTap: onTap);
}

/// The first code of the batch beside what it says of the rest.
class _FirstCode extends StatelessWidget {
  const _FirstCode({
    required this.item,
    required this.format,
    required this.style,
    required this.of,
    required this.pill,
  });

  final String item;
  final BarcodeFormat format;
  final BarcodeStyle style;
  final String of;
  final Widget pill;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Container(
      padding: const EdgeInsets.all(space3),
      decoration: BoxDecoration(
        color: c.raised,
        borderRadius: BorderRadius.circular(radiusLg),
        border: Border.all(color: c.line, width: zx.edgeWidth),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 100,
            height: 100,
            padding: const EdgeInsets.all(6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: CodeImage(
              spec: CodeSpec(format: format, payload: item),
              style: style,
              size: 88,
              semanticLabel: context.l10n.createPreviewLabel,
            ),
          ),
          const SizedBox(width: space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: zx.text.payload.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: space1),
                Text(of, style: zx.text.rowDetail.copyWith(color: c.inkMuted)),
                const SizedBox(height: space2),
                pill,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The first rows of a CSV file with the column of codes marked, and the
/// row whose code does not fit.
class _CsvTable extends StatelessWidget {
  const _CsvTable({
    required this.csv,
    required this.header,
    required this.column,
    required this.badRow,
  });

  final CsvBatch csv;
  final bool header;
  final int column;

  /// The number in the file of the row that does not fit.
  final int? badRow;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final List<String> names = csv.columnNames(header: header);
    // Three columns at most, the column of codes among them.
    final List<int> shown = <int>[
      for (int i = 0; i < names.length && i < 3; i++) i,
    ];
    if (!shown.contains(column) && shown.isNotEmpty) {
      shown[shown.length - 1] = column;
    }
    final int first = header ? 1 : 0;
    final List<int> rows = <int>[
      for (int i = first; i < csv.rows.length && i < first + 3; i++) i,
    ];
    final int? bad = badRow == null ? null : badRow! - 1;
    if (bad != null && !rows.contains(bad)) {
      if (rows.length >= 3) {
        rows.removeLast();
      }
      rows.add(bad);
    }
    TextStyle cell({bool strong = false}) =>
        (strong ? zx.text.label : zx.text.rowDetail).copyWith(
          color: strong ? c.inkMuted : c.ink,
          letterSpacing: 0,
        );
    Widget text(String s, TextStyle style) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: space3, vertical: 8),
      child: Text(
        s,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.raised,
        borderRadius: BorderRadius.circular(radiusMd),
        border: Border.all(color: c.line, width: zx.edgeWidth),
      ),
      child: Table(
        // The codes get the most room.
        columnWidths: <int, TableColumnWidth>{
          for (int i = 0; i < shown.length; i++)
            i: FlexColumnWidth(shown[i] == column ? 1.6 : 1),
        },
        children: <TableRow>[
          TableRow(
            decoration: BoxDecoration(color: c.surface),
            children: <Widget>[
              for (final int i in shown)
                text(
                  names[i],
                  cell(strong: true)
                      .copyWith(color: i == column ? c.lockInk : c.inkMuted),
                ),
            ],
          ),
          for (final int r in rows)
            TableRow(
              decoration: BoxDecoration(
                color: r == bad ? c.dangerSoft : null,
                border: Border(
                  top: BorderSide(color: c.line, width: zx.edgeWidth),
                ),
              ),
              children: <Widget>[
                for (final int i in shown)
                  text(
                    i < csv.rows[r].length ? csv.rows[r][i] : '',
                    i == column
                        ? zx.text.payload.copyWith(
                            color: r == bad ? c.danger : c.ink,
                            fontSize: 13,
                          )
                        : cell(),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// The entry to Many codes in the Create tab (board ZxsCreateHome).
class ManyCodesEntry extends StatelessWidget {
  const ManyCodesEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    return ZxGroup(
      children: <Widget>[
        ZxRow(
          leading: const ZxIconTile(ZxIcons.stack),
          title: l.labelsEntry,
          detail: l.labelsEntryDetail,
          chevron: true,
          onTap: () => unawaited(context.push(createManyPath)),
        ),
      ],
    );
  }
}
