import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon, ScannerIconData;
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../platform/capabilities.dart';
import '../../platform/code_files.dart';
import '../../platform/code_maker.dart';
import '../../platform/system_actions.dart';
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/dropdown.dart';
import '../../ui/fields.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../import/import_start.dart' show showNotice;
import 'code_check.dart';
import 'code_design.dart';
import 'code_image.dart';
import 'create_widgets.dart';

/// Checks [design] for the code: encodes it and runs the check.
typedef CheckRunner = Future<CodeCheck> Function(CodeDesign design);

/// A number with one decimal in the user's language: 2,1 or 2.1.
String _decimal(BuildContext context, double value) {
  final String text = value.toStringAsFixed(1);
  final String lang = Localizations.localeOf(context).languageCode;
  return lang == 'en' ? text : text.replaceAll('.', ',');
}

String _percent(double fraction) => '${(fraction * 100).round()}';

/// Opens the check (board ZxsCreateCheck); `true` when the user goes on to
/// export. Fixes change the design through [onDesign].
Future<bool> showCheck(
  BuildContext context, {
  required CodeSpec spec,
  required CodeDesign design,
  required CodeCheck check,
  required bool fixed,
  required CheckRunner run,
  required ValueChanged<CodeDesign> onDesign,
}) async {
  final bool? go = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    showDragHandle: false,
    builder: (BuildContext context) => CheckSheet(
      spec: spec,
      design: design,
      check: check,
      fixed: fixed,
      run: run,
      onDesign: onDesign,
    ),
  );
  return go ?? false;
}

/// The check's verdict, its points and the fixes.
class CheckSheet extends StatefulWidget {
  const CheckSheet({
    required this.spec,
    required this.design,
    required this.check,
    required this.run,
    required this.onDesign,
    this.fixed = false,
    super.key,
  });

  final CodeSpec spec;
  final CodeDesign design;
  final CodeCheck check;
  final CheckRunner run;
  final ValueChanged<CodeDesign> onDesign;

  /// The style cannot change: a Swiss QR-bill.
  final bool fixed;

  @override
  State<CheckSheet> createState() => _CheckSheetState();
}

class _CheckSheetState extends State<CheckSheet> {
  late CodeDesign _design = widget.design;
  late CodeCheck _check = widget.check;
  bool _busy = false;

  Future<void> _fix(CodeDesign design) async {
    setState(() => _busy = true);
    widget.onDesign(design);
    final CodeCheck check = await widget.run(design);
    if (mounted) {
      setState(() {
        _design = design;
        _check = check;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final CodeCheck k = _check;
    final CheckLevel verdict = k.verdict;
    final bool hasLogo = _design.logo != null && !widget.fixed;
    final bool lowContrast =
        k.contrastLevel == CheckLevel.warn && !widget.fixed;
    final List<Widget> fixes = <Widget>[
      if (verdict == CheckLevel.ok)
        ZxButton(
          label: l.createExport,
          kind: ZxButtonKind.primary,
          icon: ZxIcons.share,
          large: true,
          expand: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      if (verdict != CheckLevel.ok && lowContrast)
        ZxButton(
          label: l.createFixContrast,
          kind: ZxButtonKind.primary,
          expand: true,
          onPressed: _busy
              ? null
              : () => unawaited(_fix(withContrast(_design))),
        ),
      // The logo is offered as the cause when the colours are not.
      if (verdict != CheckLevel.ok &&
          hasLogo &&
          ((verdict == CheckLevel.bad && !lowContrast) ||
              k.logoLevel == CheckLevel.warn))
        ZxButton(
          label: l.createFixLogoSmaller,
          kind: lowContrast ? ZxButtonKind.secondary : ZxButtonKind.primary,
          expand: true,
          onPressed: _busy
              ? null
              : () => unawaited(_fix(withSmallerLogo(_design))),
        ),
      if (verdict == CheckLevel.bad && hasLogo && !lowContrast)
        ZxButton(
          label: l.createFixLogoRemove,
          expand: true,
          onPressed: _busy
              ? null
              : () => unawaited(_fix(_design.copyWith(logo: () => null))),
        ),
      if (verdict == CheckLevel.bad &&
          !hasLogo &&
          !lowContrast &&
          !widget.fixed &&
          _design != const CodeDesign())
        ZxButton(
          label: l.createFixClassic,
          kind: ZxButtonKind.primary,
          expand: true,
          onPressed: _busy
              ? null
              : () => unawaited(
                  _fix(const CodeDesign().copyWith(frame: () => _design.frame)),
                ),
        ),
      if (verdict == CheckLevel.warn)
        ZxButton(
          label: l.createExportAnyway,
          expand: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      if (verdict == CheckLevel.bad)
        Text(
          l.createExportOff,
          textAlign: TextAlign.center,
          style: zx.text.rowDetail.copyWith(color: c.inkMuted),
        ),
    ];
    return CreateSheet(
      title: l.createCheck,
      action: ZxIconButton(
        icon: ZxIcons.close,
        tooltip: l.createClose,
        onPressed: () => Navigator.of(context).pop(false),
      ),
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 112,
              height: 112,
              padding: const EdgeInsets.all(8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(radiusMd),
                border: Border.all(color: c.line, width: zx.edgeWidth),
              ),
              child: CodeImage(
                spec: widget.fixed
                    ? widget.spec
                    : widget.spec.withErrorCorrection(
                        _design.errorCorrectionFor(widget.spec.format),
                      ),
                style: widget.fixed
                    ? BarcodeStyle.swissQrBill
                    : _design.toStyle(),
                size: 96,
                semanticLabel: l.createPreviewLabel,
              ),
            ),
            const SizedBox(width: space4),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(switch (verdict) {
                  CheckLevel.ok => l.createCheckOk,
                  CheckLevel.warn => l.createCheckWarn,
                  CheckLevel.bad => l.createCheckBad,
                }, style: zx.text.heading.copyWith(color: c.ink)),
              ),
            ),
          ],
        ),
        CheckPoints(check: k),
        ...fixes,
      ],
    );
  }
}

/// The points of a check, each with its verdict.
class CheckPoints extends StatelessWidget {
  const CheckPoints({required this.check, super.key});

  final CodeCheck check;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final CodeCheck k = check;
    final String ratio = _decimal(context, k.contrast);
    final double? hides = k.logoHides;
    final double? can = k.logoRestores;
    return ZxGroup(
      children: <Widget>[
        _Point(
          level: k.readLevel,
          title: k.reads ? l.createCheckReads : l.createCheckNotReads,
          detail: k.reads
              ? l.createCheckReadsDetail
              : hides != null && can != null && hides > can
              ? l.createCheckLogoTooBig(_percent(hides), _percent(can))
              : l.createCheckNotReadsDetail,
        ),
        _Point(
          level: k.contrastLevel,
          title: l.createCheckContrast(ratio),
          detail: k.inverted
              ? l.createCheckInverted
              : k.contrast < minContrast
              ? l.createCheckContrastLow
              : l.createCheckContrastOk,
        ),
        if (hides != null)
          _Point(
            level: k.logoLevel!,
            title: l.createCheckLogo(_percent(hides)),
            detail: can == null
                ? l.createCheckLogoUnknown
                : l.createCheckLogoRestores(_percent(can)),
          ),
        _Point(
          level: CheckLevel.ok,
          title: l.createCheckSize(_decimal(context, k.minWidthMm / 10)),
          detail: l.createCheckSizeDetail(k.minPixels),
        ),
      ],
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({
    required this.level,
    required this.title,
    required this.detail,
  });

  final CheckLevel level;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final ZxColors c = ZxTheme.of(context).colors;
    final (ScannerIconData icon, Color ink) = switch (level) {
      CheckLevel.ok => (ZxIcons.okcircle, c.lockInk),
      CheckLevel.warn => (ZxIcons.warn, c.signalInk),
      CheckLevel.bad => (ZxIcons.xcircle, c.danger),
    };
    return ZxRow(
      leading: ScannerIcon(icon, size: 22, color: ink),
      title: title,
      detail: detail,
    );
  }
}

/// What an export makes.
enum ExportFormat { png, svg, pdf }

/// Paper of a PDF: the code's own size or a sheet.
enum ExportPaper { code, a4, letter, a5 }

/// A page full of copies of [spec], each [width] mm wide, in a grid with
/// [gap] mm between the codes to cut along, centred on [paper]: the
/// library's label sheet with the code in its style and no captions.
/// `null` for a code of bytes, which the sheet cannot hold.
BarcodeLabelSheet? fillPageSheet(
  CodeSpec spec,
  BarcodeSymbol symbol,
  BarcodeStyle style,
  PaperSize paper,
  double width, {
  double margin = 10,
  double gap = 5,
}) {
  if (spec.payload == null) {
    return null;
  }
  final int q = symbol.quietZone;
  final bool text = (symbol.text ?? '').isNotEmpty;
  // The code's height for its width, as the sheet lays it out: the
  // quiet zone around, and the digits under the bars of a linear code.
  final double height =
      width *
      (symbol.height + 2 * q + (text ? 12 : 0)) /
      (symbol.width + 2 * q);
  int fit(double room, double size) =>
      math.max(1, ((room + gap) / (size + gap)).floor());
  final int columns = fit(paper.width - 2 * margin, width);
  final int rows = fit(paper.height - 2 * margin, height);
  final double usedWide = columns * width + (columns - 1) * gap;
  final double usedHigh = rows * height + (rows - 1) * gap;
  return BarcodeLabelSheet(
    paper: paper,
    columns: columns,
    rows: rows,
    margin: EdgeInsets.symmetric(
      horizontal: math.max(0, (paper.width - usedWide) / 2),
      vertical: math.max(0, (paper.height - usedHigh) / 2),
    ),
    columnGap: gap,
    rowGap: gap,
    padding: 0,
    caption: false,
    codeSize: math.max(width, height),
    writer: spec.writer,
    style: style,
  );
}

/// The PNG sizes offered, in pixels.
const List<int> pngSizes = <int>[512, 1024, 2048];

/// What the export sheet needs of the code.
final class ExportJob {
  const ExportJob({
    required this.spec,
    required this.design,
    required this.check,
    required this.fileName,
    this.fixed = false,
  });

  final CodeSpec spec;
  final CodeDesign design;
  final CodeCheck check;

  /// Without the extension.
  final String fileName;

  /// A Swiss QR-bill: its own style, no background or frame to choose.
  final bool fixed;
}

/// A file name for [title]: lower case words joined by hyphens.
String exportFileName(String title, String kind) {
  final String words = '$title $kind'
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  final String name = words.isEmpty ? 'code' : words;
  return name.length > 60 ? name.substring(0, 60) : name;
}

/// Opens the export (board ZxsCreateExport).
Future<void> showExport(BuildContext context, ExportJob job) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (BuildContext context) => ExportSheet(job: job),
    );

/// PNG, SVG or PDF with their options, then where the file goes.
class ExportSheet extends ConsumerStatefulWidget {
  const ExportSheet({required this.job, super.key});

  final ExportJob job;

  @override
  ConsumerState<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<ExportSheet> {
  ExportFormat _format = ExportFormat.png;
  int _size = 1024;
  bool _transparent = false;
  late bool _frame = widget.job.design.frame != null;
  ExportPaper _paper = ExportPaper.code;

  /// A sheet of paper full of copies, not one code in its middle.
  bool _fill = false;
  late double _widthCm = _startWidth;
  late final TextEditingController _name = TextEditingController(
    text: widget.job.fileName,
  );
  bool _busy = false;

  /// The smallest print width rounded up to half a centimetre.
  double get _minCm => (widget.job.check.minWidthMm / 5).ceil() / 2;

  double get _startWidth => _minCm > 5 ? _minCm : 5;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  BarcodeStyle get _style {
    final ExportJob job = widget.job;
    if (job.fixed) {
      return BarcodeStyle.swissQrBill;
    }
    CodeDesign d = job.design;
    if (!_frame) {
      d = d.copyWith(frame: () => null);
    }
    // A PDF is opaque; PNG and SVG may leave the ground out.
    if (_transparent && _format != ExportFormat.pdf) {
      d = d.copyWith(background: const Color(0x00000000));
    }
    return d.toStyle();
  }

  String get _baseName {
    final String name = _name.text.trim();
    return name.isEmpty ? widget.job.fileName : name;
  }

  PaperSize? get _paperSize => switch (_paper) {
    ExportPaper.code => null,
    ExportPaper.a4 => PaperSize.a4,
    ExportPaper.letter => PaperSize.letter,
    ExportPaper.a5 => PaperSize.a5,
  };

  /// Makes the file and hands it to [send].
  Future<void> _run(
    Future<bool?> Function(Uint8List bytes, String name, String mime) send, {
    String? done,
  }) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    final CodeMaker maker = ref.read(codeMakerProvider);
    final AppLocalizations l = context.l10n;
    try {
      final BarcodeStyle style = _style;
      final BarcodeSymbol symbol = await encodeCached(
        maker,
        widget.job.spec,
        style,
      );
      final (Uint8List bytes, String ext, String mime) = switch (_format) {
        ExportFormat.png => (
          await maker.png(symbol, style, _size),
          'png',
          'image/png',
        ),
        ExportFormat.svg => (
          Uint8List.fromList(utf8.encode(await maker.svg(symbol, style))),
          'svg',
          'image/svg+xml',
        ),
        ExportFormat.pdf => (
          await _pdf(maker, symbol, style),
          'pdf',
          'application/pdf',
        ),
      };
      final bool? ok = await send(bytes, '$_baseName.$ext', mime);
      if (mounted && ok != false && done != null) {
        showNotice(context, done);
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

  /// Whether the page can be filled: on a sheet of paper, with a code
  /// of text.
  bool get _canFill => _paperSize != null && widget.job.spec.payload != null;

  bool get _filling => _fill && _canFill;

  Future<Uint8List> _pdf(
    CodeMaker maker,
    BarcodeSymbol symbol,
    BarcodeStyle style,
  ) async {
    final PaperSize? paper = _paperSize;
    final BarcodeLabelSheet? sheet = _filling && paper != null
        ? fillPageSheet(widget.job.spec, symbol, style, paper, _widthCm * 10)
        : null;
    if (sheet == null) {
      return maker.pdf(symbol, style, width: _widthCm * 10, paper: paper);
    }
    return maker.labelSheetPdf(
      sheet,
      List<String>.filled(sheet.labelsPerPage, widget.job.spec.payload!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ExportJob job = widget.job;
    final CodeFiles files = ref.watch(codeFilesProvider);
    final Capabilities can = ref.watch(capabilitiesProvider);
    final SystemActions system = ref.watch(systemActionsProvider);
    final FrameDesign? frame = job.design.frame;
    final CodeCheck k = job.check;

    Widget act(
      String label,
      ScannerIconData icon,
      VoidCallback run, {
      bool main = false,
    }) => ZxButton(
      label: label,
      icon: icon,
      kind: main ? ZxButtonKind.primary : ZxButtonKind.secondary,
      large: main,
      expand: true,
      onPressed: _busy ? null : run,
    );

    Future<bool?> share(Uint8List b, String n, String m) async {
      await files.share(b, n, m);
      return null;
    }

    Future<bool?> save(Uint8List b, String n, String m) => files.save(b, n, m);

    final List<Widget> actions = switch (_format) {
      ExportFormat.png => <Widget>[
        if (can.canShare)
          act(
            l.createShare,
            ZxIcons.share,
            () => unawaited(_run(share)),
            main: true,
          ),
        if (can.canPickPhotos)
          act(
            l.createPhotos,
            ZxIcons.image,
            () => unawaited(
              _run((Uint8List b, String n, String m) async {
                final bool? saved = await files.saveToPhotos(b, n);
                if (saved == false && context.mounted) {
                  showNotice(context, l.actionPhotosDenied);
                }
                // The notice only when it is in the library.
                return saved ?? false;
              }, done: l.actionSavedToPhotos),
            ),
          )
        else
          act(
            l.createFiles,
            ZxIcons.folder,
            () => unawaited(_run(save, done: l.createFileSaved)),
            main: !can.canShare,
          ),
        act(
          l.createCopy,
          ZxIcons.copy,
          () => unawaited(
            _run(
              (Uint8List b, String n, String m) => files.copyImage(b),
              done: l.createImageCopied,
            ),
          ),
        ),
      ],
      ExportFormat.svg => <Widget>[
        if (can.canShare)
          act(
            l.createShare,
            ZxIcons.share,
            () => unawaited(_run(share)),
            main: true,
          ),
        act(
          l.createFiles,
          ZxIcons.folder,
          () => unawaited(_run(save, done: l.createFileSaved)),
          main: !can.canShare,
        ),
        act(
          l.createCopy,
          ZxIcons.copy,
          () => unawaited(
            _run((Uint8List b, String n, String m) async {
              await system.copy(utf8.decode(b));
              return null;
            }, done: l.createSvgCopied),
          ),
        ),
      ],
      ExportFormat.pdf => <Widget>[
        act(
          l.createPrint,
          ZxIcons.printer,
          () => unawaited(
            _run((Uint8List b, String n, String m) async {
              await files.printPdf(b, n);
              return null;
            }),
          ),
          main: true,
        ),
        if (can.canShare)
          act(l.createShare, ZxIcons.share, () => unawaited(_run(share))),
        act(
          l.createFiles,
          ZxIcons.folder,
          () => unawaited(_run(save, done: l.createFileSaved)),
        ),
      ],
    };

    final Widget background = CreateLabelled(
      label: l.createBackground,
      child: ZxSegmented<bool>(
        segments: <ZxSegment<bool>>[
          ZxSegment<bool>(false, l.createBackgroundAsStyled),
          ZxSegment<bool>(true, l.createTransparent),
        ],
        value: _transparent,
        onChanged: (bool v) => setState(() => _transparent = v),
      ),
    );
    final Widget? frameRow = frame == null || job.fixed
        ? null
        : ZxGroup(
            children: <Widget>[
              ZxRow(
                title: l.createFrameAndText,
                detail: <String>[
                  frame.above.trim(),
                  frame.below.trim(),
                ].where((String t) => t.isNotEmpty).join(' · '),
                trailing: ZxSwitch(
                  value: _frame,
                  semanticLabel: l.createFrameAndText,
                  onChanged: (bool on) => setState(() => _frame = on),
                ),
              ),
            ],
          );
    final Widget name = ZxTextField(
      key: const ValueKey<String>('create-export-name'),
      label: l.createFileName,
      controller: _name,
      unit: '.${_format.name}',
    );

    return CreateSheet(
      title: l.createExport,
      action: ZxIconButton(
        icon: ZxIcons.close,
        tooltip: l.createClose,
        onPressed: () => Navigator.of(context).pop(),
      ),
      children: <Widget>[
        CreateNote(
          icon: k.verdict == CheckLevel.ok ? ZxIcons.okcircle : ZxIcons.warn,
          tone: k.verdict == CheckLevel.ok
              ? CreateNoteTone.ok
              : CreateNoteTone.warn,
          text: l.createCheckSummary(
            _decimal(context, k.contrast),
            _decimal(context, k.minWidthMm / 10),
          ),
        ),
        ZxSegmented<ExportFormat>(
          segments: const <ZxSegment<ExportFormat>>[
            ZxSegment<ExportFormat>(ExportFormat.png, 'PNG'),
            ZxSegment<ExportFormat>(ExportFormat.svg, 'SVG'),
            ZxSegment<ExportFormat>(ExportFormat.pdf, 'PDF'),
          ],
          value: _format,
          onChanged: (ExportFormat f) => setState(() => _format = f),
        ),
        ...switch (_format) {
          ExportFormat.png => <Widget>[
            CreateLabelled(
              label: l.createImageSize,
              child: ZxDropdown<int>(
                semanticLabel: l.createImageSize,
                value: _size,
                items: <ZxDropdownItem<int>>[
                  for (final int s in pngSizes)
                    ZxDropdownItem<int>(s, '$s × $s px'),
                ],
                onChanged: (int s) => setState(() => _size = s),
              ),
            ),
            if (!job.fixed) background,
            ?frameRow,
            name,
          ],
          ExportFormat.svg => <Widget>[
            CreateNote(text: l.createSvgNote),
            if (!job.fixed) background,
            ?frameRow,
            name,
          ],
          ExportFormat.pdf => <Widget>[
            CreateLabelled(
              label: l.createPaper,
              child: ZxDropdown<ExportPaper>(
                semanticLabel: l.createPaper,
                value: _paper,
                items: <ZxDropdownItem<ExportPaper>>[
                  ZxDropdownItem<ExportPaper>(
                    ExportPaper.code,
                    l.createPaperCode,
                  ),
                  const ZxDropdownItem<ExportPaper>(
                    ExportPaper.a4,
                    'A4 · 210 × 297 mm',
                  ),
                  const ZxDropdownItem<ExportPaper>(
                    ExportPaper.letter,
                    'Letter · 8.5 × 11 in',
                  ),
                  const ZxDropdownItem<ExportPaper>(
                    ExportPaper.a5,
                    'A5 · 148 × 210 mm',
                  ),
                ],
                onChanged: (ExportPaper p) => setState(() => _paper = p),
              ),
            ),
            ZxGroup(
              children: <Widget>[
                ZxRow(
                  title: l.createCodeSize,
                  detail: l.createCodeSizeDetail(
                    _decimal(context, k.minWidthMm / 10),
                  ),
                  trailing: _Stepper(
                    label: l.createCodeSize,
                    value: '${_decimal(context, _widthCm)} cm',
                    onLess: _widthCm - 0.5 >= _minCm
                        ? () => setState(() => _widthCm -= 0.5)
                        : null,
                    onMore: _widthCm + 0.5 <= 18
                        ? () => setState(() => _widthCm += 0.5)
                        : null,
                  ),
                ),
                if (_canFill)
                  ZxRow(
                    title: l.createOnThePage,
                    trailing: ZxSegmented<bool>(
                      semanticLabel: l.createOnThePage,
                      segments: <ZxSegment<bool>>[
                        ZxSegment<bool>(false, l.createOnePerPage),
                        ZxSegment<bool>(true, l.createFillPage),
                      ],
                      value: _fill,
                      onChanged: (bool v) => setState(() => _fill = v),
                    ),
                  ),
              ],
            ),
            // The copies of a full page go without the frame and its text.
            if (!_filling) ?frameRow,
            name,
          ],
        },
        // The main action on its own line, the others under it.
        actions.first,
        if (actions.length > 1)
          Row(
            children: <Widget>[
              for (int i = 1; i < actions.length; i++) ...<Widget>[
                if (i > 1) const SizedBox(width: space2),
                Expanded(child: actions[i]),
              ],
            ],
          ),
      ],
    );
  }
}

/// − value +.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.onLess,
    required this.onMore,
  });

  final String label;
  final String value;
  final VoidCallback? onLess;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final AppLocalizations l = context.l10n;
    return Semantics(
      label: label,
      value: value,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ZxIconButton(
            icon: ZxIcons.minus,
            tooltip: l.createLess,
            onPressed: onLess,
          ),
          SizedBox(
            width: 64,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: zx.text.bodyStrong.copyWith(color: zx.colors.ink),
            ),
          ),
          ZxIconButton(
            icon: ZxIcons.plus,
            tooltip: l.createMore2,
            onPressed: onMore,
          ),
        ],
      ),
    );
  }
}
