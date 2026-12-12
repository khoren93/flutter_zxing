import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:flutter_zxing/scanner.dart' show LinkService, ScannerIcon;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart' show IsoCode;

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/routes.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/qr_format.dart';
import '../../platform/code_files.dart';
import '../../platform/code_maker.dart';
import '../../platform/file_limits.dart';
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/date_pickers.dart';
import '../../ui/dropdown.dart';
import '../../ui/fields.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../history/history_state.dart' show formatOf;
import '../import/import_start.dart' show showNotice;
import '../result/result_code.dart' show barcodeOfRow;
import 'by_format.dart';
import 'code_check.dart';
import 'code_design.dart';
import 'code_image.dart';
import 'create_data.dart';
import 'create_draft.dart';
import 'create_fields.dart';
import 'create_kinds.dart';
import 'create_widgets.dart';
import 'export_sheet.dart';
import 'format_fit.dart';
import 'frame_caption.dart';
import 'mask_picker.dart';
import 'phone_field.dart';
import 'phone_input.dart';
import 'scanned_draft.dart';
import 'service_picker.dart';
import 'service_preset.dart';
import 'style_editor.dart';

/// A kind's form (boards ZxsCreateForm and ZxsCreateDesktop): the live code
/// on top, the fields under it, checked as they are typed. While a field is
/// wrong there is no code and nothing can be saved.
class CreateFormPage extends ConsumerStatefulWidget {
  const CreateFormPage({
    required this.kind,
    this.service,
    this.from,
    this.app = false,
    this.scan,
    this.format,
    this.data,
    super.key,
  });

  final CreateKind kind;

  /// The format the form starts with, when [kind] has it.
  final BarcodeFormat? format;

  /// For Any format: the text it starts with, carried over from another
  /// kind's "More formats…".
  final String? data;

  /// For a link: the service it opens, picked in the list of kinds.
  final LinkService? service;

  /// The id of a made code whose values and style the form starts with.
  final String? from;

  /// For a link: it opens an app or service, the App card of Create.
  final bool app;

  /// The id of a code of History whose content a new code is copied from
  /// ("Edit a copy"); the code itself is not changed.
  final String? scan;

  @override
  ConsumerState<CreateFormPage> createState() => CreateFormPageState();
}

class CreateFormPageState extends ConsumerState<CreateFormPage> {
  late CreateDraft _draft;
  late DraftBuild _build;
  CodeDesign _design = const CodeDesign();

  /// The style a new code starts from: the default style, or the classic
  /// one. A link to a service with a logo starts as its profile code on
  /// top of it ([servicePreset]).
  CodeDesign _base = const CodeDesign();

  /// Whether the user picked a style: a default style loaded late does not
  /// replace it then.
  bool _designPicked = false;

  /// Fields the user has changed: only their problems are shown.
  final Set<String> _touched = <String>{};
  final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{};

  /// Secrets shown in clear.
  final Set<String> _revealed = <String>{};

  /// The writer could not make the code: the format cannot hold it.
  Object? _encodeError;
  BarcodeSymbol? _symbol;

  /// Set once a save was tried: every problem is shown then.
  bool _showAll = false;
  bool _saving = false;

  /// The History row of this code as it is now, once saved: an export
  /// saves it once, and My codes takes the same row.
  (CodeSpec, CodeDesign, CodeRow)? _saved;

  /// The id of the made code being edited, once its values are in the
  /// form: saving puts the code in its place instead of adding one.
  String? _editing;

  /// Whether the form edits a made code.
  bool get editing => _editing != null;

  CreateDraft get draft => _draft;
  CodeDesign get design => _design;

  @override
  void initState() {
    super.initState();
    _base = _defaultOf(ref.read(savedStylesProvider).value) ?? _base;
    _design = _base;
    _start(widget.kind);
    if (widget.format case final BarcodeFormat format
        when widget.kind.formats.contains(format)) {
      _draft = _draft.withFormat(format);
    }
    if (widget.data case final String data
        when widget.kind == CreateKind.anyFormat && data.isNotEmpty) {
      _draft = _draft.withValue('data', data);
    }
    _build = buildDraft(_draft);
    if (widget.kind == CreateKind.link &&
        (widget.app || widget.service != null)) {
      _draft = _draft.withValue('linkTo', 'service');
      if (widget.service case final LinkService service) {
        _draft = _draft.withValue('service', service.name);
      }
      _build = buildDraft(_draft);
    }
    if (widget.from case final String id) {
      unawaited(_startFrom(id));
    }
    if (widget.scan case final String id) {
      unawaited(_startScan(id));
    }
  }

  bool _presetDone = false;

  /// The fields and the style, on a phone held upright.
  final ScrollController _settings = ScrollController();

  /// The code in the list of fields while the keyboard is up.
  final GlobalKey _typingPreview = GlobalKey();

  /// Whether the keyboard was up at the last build.
  bool _wasTyping = false;

  /// With the keyboard up the code moves into the list, above the fields:
  /// the list moves down by as much, so that the field typed in stays where
  /// it was instead of going under the keyboard, then shows above it.
  void _keepFocusedField() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final double? moved = _typingPreview.currentContext?.size?.height;
      if (!mounted || moved == null || !_settings.hasClients) {
        return;
      }
      final ScrollPosition p = _settings.position;
      if (p.pixels <= 0) {
        return;
      }
      _settings.jumpTo((p.pixels + moved).clamp(0, p.maxScrollExtent));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final BuildContext? field = FocusManager.instance.primaryFocus?.context;
        if (mounted && field != null && field.mounted) {
          unawaited(
            Scrollable.ensureVisible(
              field,
              alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
            ),
          );
        }
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The profile card's sample handle is in the app's language.
    if (!_presetDone) {
      _presetDone = true;
      _design = _fresh(_base);
    }
  }

  /// Whether the style is still the one a new code starts with: not a
  /// made code being edited, nothing picked in the style editor.
  bool get _freshDesign =>
      !_designPicked && widget.from == null && _editing == null;

  /// The style a new code of the form as it is now starts with: [base],
  /// or a service's profile code on top of it.
  CodeDesign _fresh(CodeDesign base) {
    if (!_freshDesign ||
        _draft.kind != CreateKind.link ||
        _draft.value('linkTo') != 'service') {
      return base;
    }
    return servicePreset(
      base,
      serviceOf(_draft.values),
      caption: suggestedCaption(_draft) ?? context.l10n.createProfileSample,
    );
  }

  /// Fills the form with a made code's values and style.
  Future<void> _startFrom(String id) async {
    final CodeRow? row = await ref.read(historyProvider).byId(id);
    if (row == null || !mounted) {
      return;
    }
    final SavedDesign saved = SavedDesign.decode(row.design);
    if (saved.kind != widget.kind) {
      return;
    }
    setState(() {
      for (final MapEntry<String, String> e
          in (saved.values ?? const <String, String>{}).entries) {
        _draft = _draft.withValue(e.key, e.value);
        _controllers[e.key]?.text = e.value;
      }
      // A number kept whole, by a code made before the country picker:
      // its country and its digits grouped.
      for (final String id in _phoneIds(_draft.kind)) {
        final String number = _draft.value(id);
        if (isInternational(number)) {
          final (String text, String country) = phoneFieldOf(number);
          if (country.isNotEmpty) {
            _draft = _draft
                .withValue(id, text)
                .withValue(phoneCountryKey(id), country);
            _controllers[id]?.text = text;
          }
        }
      }
      final BarcodeFormat? format = formatOf(row.format);
      if (format != null && _draft.kind.formats.contains(format)) {
        _draft = _draft.withFormat(format);
      }
      _build = buildDraft(_draft);
      _design = saved.style;
      _designPicked = true;
      _editing = row.id;
    });
  }

  /// Fills the form with the content of a code of History, as a new code
  /// in a new style ([draftOfScan]).
  Future<void> _startScan(String id) async {
    final CodeRow? row = await ref.read(historyProvider).byId(id);
    if (row == null || !mounted) {
      return;
    }
    final Barcode scanned = barcodeOfRow(row);
    final CreateDraft? read = draftOfScan(scanned);
    if (read == null || read.kind != widget.kind) {
      return;
    }
    // The scanned code's mask, so the copy looks the same until changed.
    final int? mask = read.format == BarcodeFormat.qrCode
        ? qrMaskOf(scanned, row.picture)
        : null;
    final CreateDraft copy = mask == null
        ? read
        : read.withValue(maskValue, '$mask');
    setState(() {
      _follow(() => _draft = copy);
      for (final MapEntry<String, TextEditingController> c
          in _controllers.entries) {
        c.value.text = copy.value(c.key);
      }
      // A link to a service: its profile code, while the style is new.
      if (_freshDesign &&
          copy.kind == CreateKind.link &&
          copy.value('linkTo') == 'service') {
        _design = _fresh(_base);
      }
      _build = buildDraft(_draft);
      _encodeError = null;
    });
  }

  void _start(CreateKind kind) {
    for (final TextEditingController c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
    _touched.clear();
    _showAll = false;
    _encodeError = null;
    _symbol = null;
    _draft = CreateDraft.start(kind);
    // A phone number starts in the country of the device's region.
    final String country =
        deviceCountry(WidgetsBinding.instance.platformDispatcher)?.name ?? '';
    for (final String id in _phoneIds(kind)) {
      _draft = _draft.withValue(phoneCountryKey(id), country);
    }
    _build = buildDraft(_draft);
  }

  /// The phone number fields of [kind].
  static Iterable<String> _phoneIds(CreateKind kind) =>
      fieldsOf(kind)
          .whereType<TextSpec>()
          .where((TextSpec f) => f.input == FieldInput.phone)
          .map((TextSpec f) => f.id);

  void _setPhone(String id, String text, IsoCode? country) {
    setState(() {
      _touched.add(id);
      _follow(
        () => _draft = _draft
            .withValue(id, text)
            .withValue(phoneCountryKey(id), country?.name ?? ''),
      );
      _build = buildDraft(_draft);
      _encodeError = null;
    });
  }

  @override
  void dispose() {
    for (final TextEditingController c in _controllers.values) {
      c.dispose();
    }
    _settings.dispose();
    super.dispose();
  }

  TextEditingController _controller(String id) => _controllers.putIfAbsent(
    id,
    () => TextEditingController(text: _draft.value(id)),
  );

  void _set(String id, String value) {
    setState(() {
      _touched.add(id);
      _follow(() => _draft = _draft.withValue(id, value));
      // Another service: its own profile code, while the style is new.
      if (_freshDesign && (id == 'service' || id == 'linkTo')) {
        _design = _fresh(_base);
      }
      _build = buildDraft(_draft);
      _encodeError = null;
    });
  }

  /// Changes the form with [change]; the text under the code follows the
  /// form while it is still the form's ([followCaption]).
  void _follow(VoidCallback change) {
    final String? before = suggestedCaption(_draft);
    change();
    final AppLocalizations l = context.l10n;
    _design = followCaption(
      _design,
      before: before,
      now: suggestedCaption(_draft),
      samples: <String>{l.createProfileSample, l.createLabelSample},
      fallback: switch (FrameTemplate.of(_design)) {
        FrameTemplate.profile => l.createProfileSample,
        FrameTemplate.label => l.createLabelSample,
        _ => '',
      },
    );
  }

  void _setFormat(BarcodeFormat format) => setState(() {
    _draft = _draft.withFormat(format);
    _build = buildDraft(_draft);
    _encodeError = null;
  });

  /// "More formats…": Any format, with this code's text and format when
  /// there is a text already.
  void _moreFormats() {
    final BarcodeFormat format = writableFormats.contains(_draft.format)
        ? _draft.format
        : writableFormats.first;
    unawaited(
      context.push(
        createFormPath(
          CreateKind.anyFormat.name,
          format: format.name,
          // Over Edit a copy, it stays over the code's page.
          overPage: formOverPage(GoRouterState.of(context).uri),
        ),
        extra: _build.payload,
      ),
    );
  }

  /// The text the format menu checks each format against: what is
  /// encoded, or for Any format what is typed, which the chosen format may
  /// refuse.
  String? get _fitText => _draft.kind == CreateKind.anyFormat
      ? _draft.value('data')
      : _build.payload;

  /// Updates the style; the style editor calls it.
  void setDesign(CodeDesign design) => setState(() {
    _design = design;
    _designPicked = true;
  });

  static CodeDesign? _defaultOf(List<SavedStyle>? styles) {
    for (final SavedStyle s in styles ?? const <SavedStyle>[]) {
      if (s.isDefault) {
        return s.design;
      }
    }
    return null;
  }

  /// The code with the error correction its kind's standard fixes, if
  /// any: what the style editor and the check apply a design to.
  CodeSpec? get _rawSpec => _build.ok
      ? CodeSpec(
          format: _draft.format,
          payload: _build.payload,
          bytes: _build.bytes,
          gs1: _build.gs1,
          errorCorrection: _build.errorCorrection,
          mask: _mask,
        )
      : null;

  /// The QR mask picked at the bottom of the form; `null` for Auto.
  int? get _mask => _draft.format == BarcodeFormat.qrCode
      ? int.tryParse(_draft.value(maskValue))
      : null;

  /// The code as it is drawn: with the error correction of its design.
  CodeSpec? get _spec =>
      _rawSpec?.withErrorCorrection(_design.errorCorrectionFor(_draft.format));

  /// The style the code is drawn with: a Swiss QR-bill always shows its
  /// cross and nothing else.
  BarcodeStyle get _style => _draft.kind == CreateKind.swiss
      ? BarcodeStyle.swissQrBill
      : _design.toStyle();

  Map<String, FieldProblem> get _shownProblems => <String, FieldProblem>{
    for (final MapEntry<String, FieldProblem> e in _build.problems.entries)
      if (_showAll || _touched.contains(e.key) || e.key == generalField)
        e.key: e.value,
  };

  /// The field the writer's problems are shown on.
  String get _mainField => switch (_draft.kind) {
    CreateKind.text => 'text',
    CreateKind.anyFormat => 'data',
    CreateKind.product => 'number',
    CreateKind.vin => 'vin',
    CreateKind.file => 'file',
    _ => generalField,
  };

  bool get _ready => _build.ok && _encodeError == null && _symbol != null;

  /// Saves the code into History once for what it is now; [mine] puts it
  /// into My codes too.
  Future<CodeRow?> _saveOnce({bool mine = false}) async {
    final CodeSpec? spec = _spec;
    if (spec == null) {
      return null;
    }
    final (CodeSpec, CodeDesign, CodeRow)? saved = _saved;
    if (saved != null && saved.$1 == spec && saved.$2 == _design) {
      if (mine) {
        await ref.read(libraryProvider).addMyCode(saved.$3.id);
      }
      return saved.$3;
    }
    final CodeDesign design = _design;
    final CodeRow row = await saveMadeCode(
      ref.read(historyProvider),
      ref.read(libraryProvider),
      draft: _draft,
      build: _build,
      design: design,
      mine: mine,
      replacing: _editing,
    );
    _saved = (spec, design, row);
    return row;
  }

  Future<void> _saveMine() async {
    if (!_ready) {
      setState(() => _showAll = true);
      return;
    }
    if (_saving) {
      return;
    }
    setState(() => _saving = true);
    try {
      await _saveOnce(mine: true);
      if (mounted) {
        showNotice(context, context.l10n.createAddedToMine);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  /// Saves the code being edited in its place.
  Future<void> _saveChanges() async {
    if (!_ready) {
      setState(() => _showAll = true);
      return;
    }
    if (_saving) {
      return;
    }
    setState(() => _saving = true);
    try {
      await _saveOnce();
      if (mounted) {
        showNotice(context, context.l10n.createChangesSaved);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  bool get _fixedStyle => _draft.kind == CreateKind.swiss;

  /// The design the check looks at: a QR-bill is black on white.
  CodeDesign get _checkedDesign => _fixedStyle ? const CodeDesign() : _design;

  Future<CodeCheck> _checkWith(CodeSpec raw, CodeDesign design) async {
    final CodeMaker maker = ref.read(codeMakerProvider);
    final BarcodeStyle style = _fixedStyle
        ? BarcodeStyle.swissQrBill
        : design.toStyle();
    final CodeSpec spec = raw.withErrorCorrection(
      design.errorCorrectionFor(raw.format),
    );
    final BarcodeSymbol symbol = await encodeCached(maker, spec, style);
    return CodeCheck.run(
      maker,
      spec: spec,
      symbol: symbol,
      style: style,
      design: _fixedStyle ? const CodeDesign() : design,
    );
  }

  /// Checks the code, shows the check unless all is well, saves it into
  /// History and opens the export.
  Future<void> _export() async {
    final CodeSpec? spec = _rawSpec;
    if (!_ready || spec == null) {
      setState(() => _showAll = true);
      return;
    }
    if (_saving) {
      return;
    }
    setState(() => _saving = true);
    try {
      CodeCheck check = await _checkWith(spec, _checkedDesign);
      if (!mounted) {
        return;
      }
      if (check.verdict != CheckLevel.ok) {
        final bool go = await showCheck(
          context,
          spec: spec,
          design: _checkedDesign,
          check: check,
          fixed: _fixedStyle,
          run: (CodeDesign d) => _checkWith(spec, d),
          onDesign: setDesign,
        );
        if (!go || !mounted) {
          return;
        }
        check = await _checkWith(spec, _checkedDesign);
        if (check.verdict == CheckLevel.bad || !mounted) {
          return;
        }
      }
      final CodeRow? row = await _saveOnce();
      if (row == null || !mounted) {
        return;
      }
      await showExport(
        context,
        ExportJob(
          spec: _spec ?? spec,
          design: _design,
          check: check,
          fixed: _fixedStyle,
          fileName: exportFileName(row.title, _draft.kind.name),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _pickFile() async {
    final PickedFile? file;
    try {
      file = await ref.read(codeFilesProvider).pickFile();
    } on FileTooLarge catch (e) {
      if (mounted) {
        showNotice(
          context,
          context.l10n.fileTooLarge(e.name, e.limit.megabytes),
        );
      }
      return;
    }
    if (file == null || !mounted) {
      return;
    }
    final PickedFile chosen = file;
    setState(() {
      _touched.add('file');
      _draft = _draft.withFile(chosen.name, chosen.bytes);
      _build = buildDraft(_draft);
      _encodeError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final bool wide = isWideLayout(context);
    ref.listen<AsyncValue<List<SavedStyle>>>(savedStylesProvider, (
      AsyncValue<List<SavedStyle>>? before,
      AsyncValue<List<SavedStyle>> now,
    ) {
      // New codes start in the default style, once it has loaded.
      if (!_designPicked && before?.value == null) {
        if (_defaultOf(now.value) case final CodeDesign d) {
          setState(() {
            _base = d;
            _design = _fresh(d);
          });
        }
      }
    });
    final List<Widget> fields = _fields(context);
    final Widget footer = _Footer(
      ready: _ready,
      saving: _saving,
      editing: editing,
      onExport: () => unawaited(_export()),
      onMine: () => unawaited(editing ? _saveChanges() : _saveMine()),
    );
    final String title = tileName(l, _draft.kind);
    final double bottom = MediaQuery.paddingOf(context).bottom;
    if (wide) {
      return _wide(context, title: title, fields: fields, footer: footer);
    }
    // The code stays at the top while the fields and the style scroll under
    // it, so a change of style shows at once. With the keyboard up it
    // scrolls with them: the field typed in needs the room.
    final bool typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (typing && !_wasTyping) {
      _keepFocusedField();
    }
    _wasTyping = typing;
    final double height = MediaQuery.sizeOf(context).height;
    final Widget preview = _previewOf(fill: !typing);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CreateHeader(title: title),
            if (!typing)
              Padding(
                key: const ValueKey<String>('create-code'),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
                child: SizedBox(
                  height: (height * 0.3).clamp(180, 300).toDouble(),
                  child: preview,
                ),
              ),
            Expanded(
              child: ListView(
                key: const ValueKey<String>('create-settings'),
                controller: _settings,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(20, typing ? 4 : 0, 20, 20),
                children: <Widget>[
                  // Always the first child, so that the fields keep their
                  // places, their state and their focus when the code
                  // moves in or out with the keyboard.
                  if (typing)
                    Padding(
                      key: _typingPreview,
                      padding: const EdgeInsets.only(bottom: space2),
                      child: preview,
                    )
                  else
                    const SizedBox.shrink(),
                  ..._spaced(<Widget>[...fields, ..._styleSection(l)]),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, math.max(bottom, 16)),
              child: footer,
            ),
          ],
        ),
      ),
    );
  }

  /// The preview: in the column of the page, or filling the height it is
  /// given ([fill]).
  Widget _previewOf({bool fill = false}) {
    return _Preview(
      fill: fill,
      spec: _spec,
      style: _style,
      draft: _draft,
      problems: _build.problems.length,
      shownProblems: _shownProblems.length,
      encodeError: _encodeError,
      onFormat: _setFormat,
      fitText: _fitText,
      onMoreFormats: _draft.kind.offersMoreFormats ? _moreFormats : null,
      onEncoded: (BarcodeSymbol? symbol, Object? error) => setState(() {
        _symbol = symbol;
        _encodeError = error;
      }),
    );
  }

  /// A wide window and a phone in landscape (board ZxsCreateDesktop, the
  /// landscape after the demo's): the fields and the style scroll on the
  /// left; the code fills the height on the right, Export under it.
  Widget _wide(
    BuildContext context, {
    required String title,
    required List<Widget> fields,
    required Widget footer,
  }) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    // A phone in landscape has no height to spare for a title across the
    // page: it scrolls away with the fields.
    final bool short = isShortLayout(context);
    final double side = pageSide(context);
    final List<Widget> settings = <Widget>[
      if (short) CreateHeader(title: title),
      Padding(
        padding: EdgeInsets.fromLTRB(side, short ? 0 : 8, 28, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _spaced(<Widget>[...fields, ..._styleSection(l)]),
        ),
      ),
    ];
    final Widget body = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double codeWidth = (box.maxWidth * (short ? 0.5 : 0.42))
            .clamp(260, 440)
            .toDouble();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: ListView(
                key: const ValueKey<String>('create-settings'),
                padding: EdgeInsets.zero,
                children: settings,
              ),
            ),
            Container(
              key: const ValueKey<String>('create-code'),
              width: codeWidth,
              padding: EdgeInsets.fromLTRB(
                space4,
                short ? space3 : space4,
                space4,
                short ? space3 : space5,
              ),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: zx.colors.line, width: zx.edgeWidth),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(child: _previewOf(fill: true)),
                  const SizedBox(height: space3),
                  footer,
                ],
              ),
            ),
          ],
        );
      },
    );
    return Scaffold(
      body: SafeArea(
        // The code's side keeps clear of the home indicator; the fields
        // scroll under it.
        bottom: short,
        child: short
            ? body
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  CreateHeader(title: title),
                  Expanded(child: body),
                ],
              ),
      ),
    );
  }

  /// The style under the fields: its presets and controls, in place of a
  /// page of their own. None for a Swiss QR-bill, whose look is fixed.
  List<Widget> _styleSection(AppLocalizations l) =>
      _draft.kind == CreateKind.swiss
      ? const <Widget>[]
      : <Widget>[
          ZxSectionLabel(l.createStyle),
          StyleControls(
            design: _design,
            quietStandard: _symbol?.quietZone ?? 4,
            onChanged: setDesign,
            format: _draft.format,
            fixedErrorCorrection: _build.errorCorrection,
            caption: suggestedCaption(_draft),
            mask: _draft.format != BarcodeFormat.qrCode
                ? null
                : MaskPicker(
                    mask: _mask,
                    chosen: switch (_symbol) {
                      final BarcodeSymbol s => qrMask(
                        s.width,
                        s.height,
                        s.modules,
                      ),
                      null => null,
                    },
                    onChanged: (int? m) =>
                        _set(maskValue, m == null ? '' : '$m'),
                  ),
          ),
        ];

  List<Widget> _spaced(List<Widget> children) => <Widget>[
    for (int i = 0; i < children.length; i++) ...<Widget>[
      if (i > 0) const SizedBox(height: space4),
      children[i],
    ],
  ];

  List<Widget> _fields(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final Map<String, FieldProblem> problems = _shownProblems;
    final List<Widget> out = <Widget>[];
    if (_draft.kind.isPayment) {
      out.add(
        _Labelled(
          label: l.createFieldScheme,
          child: ZxDropdown<CreateKind>(
            semanticLabel: l.createFieldScheme,
            value: _draft.kind,
            items: <ZxDropdownItem<CreateKind>>[
              for (final CreateKind k in CreateKind.values)
                if (k.isPayment)
                  ZxDropdownItem<CreateKind>(
                    k,
                    kindName(l, k),
                    detail: _schemeDetail(k),
                    icon: k.icon,
                  ),
            ],
            onChanged: (CreateKind k) => setState(() => _start(k)),
          ),
        ),
      );
    }
    // The keyboard's key on the last text field closes it; on the others
    // it goes to the next one.
    final String? lastText = fieldsOf(_draft.kind)
        .where((FieldSpec f) => f is TextSpec && f.visible(_draft.values))
        .lastOrNull
        ?.id;
    for (final FieldSpec spec in fieldsOf(_draft.kind)) {
      if (!spec.visible(_draft.values)) {
        continue;
      }
      final FieldProblem? problem =
          problems[spec.id] ??
          (spec.id == _mainField && _encodeError != null
              ? _writeProblem(_encodeError!)
              : null);
      out.add(switch (spec) {
        TextSpec() => _text(context, spec, problem, last: spec.id == lastText),
        ChoiceSpec() => _choice(context, spec),
        ToggleSpec() => ZxGroup(
          children: <Widget>[
            ZxRow(
              title: spec.label(l),
              detail: spec.detail?.call(l),
              trailing: ZxSwitch(
                value: _draft.value(spec.id) == 'true',
                semanticLabel: spec.label(l),
                onChanged: (bool on) => _set(spec.id, on ? 'true' : ''),
              ),
            ),
          ],
        ),
        FileSpec() => _file(context, spec, problem),
      });
    }
    final FieldProblem? general =
        problems[generalField] ??
        (_mainField == generalField && _encodeError != null
            ? _writeProblem(_encodeError!)
            : null);
    if (general != null) {
      out.add(
        CreateNote(
          text: problemText(context, general),
          icon: ZxIcons.warn,
          tone: CreateNoteTone.bad,
        ),
      );
    }
    // A link to a service shows the address it makes.
    if (_draft.kind == CreateKind.link &&
        _draft.value('linkTo') == 'service' &&
        _build.payload != null) {
      out.add(
        Text(
          _build.payload!,
          style: ZxTheme.of(context).text.payload
              .copyWith(color: ZxTheme.of(context).colors.inkMuted),
        ),
      );
    }
    return out;
  }

  FieldProblem _writeProblem(Object error) => FieldProblem(
    ProblemKind.format,
    error is BarcodeWriteException ? error.message : '$error',
  );

  String? _schemeDetail(CreateKind k) => switch (k) {
    CreateKind.sepa => 'EPC · EUR',
    CreateKind.swiss => 'QR-bill · CHF, EUR',
    CreateKind.upi => 'UPI · INR',
    CreateKind.pix => 'PIX · BRL',
    CreateKind.spayd => 'SPAYD · CZK',
    CreateKind.gost => 'ГОСТ Р 56042 · RUB',
    _ => null,
  };

  Widget _text(
    BuildContext context,
    TextSpec spec,
    FieldProblem? problem, {
    bool last = false,
  }) {
    final AppLocalizations l = context.l10n;
    final bool secret = spec.input == FieldInput.secret;
    final bool shown = _revealed.contains(spec.id);
    if (spec.input == FieldInput.phone) {
      final String label = spec.label(l);
      return PhoneField(
        key: ValueKey<String>('create-${_draft.kind.name}-${spec.id}'),
        label: spec.optional ? l.createOptional(label) : label,
        controller: _controller(spec.id),
        country: phoneCountry(_draft.value(phoneCountryKey(spec.id))),
        error: problem == null ? null : problemText(context, problem),
        textInputAction: last ? TextInputAction.done : TextInputAction.next,
        onChanged: (String text, IsoCode? country) =>
            _setPhone(spec.id, text, country),
      );
    }
    String label = spec.label(l);
    if (_draft.kind == CreateKind.link && spec.id == 'value') {
      label = serviceValueLabel(l, serviceOf(_draft.values));
    }
    return ZxTextField(
      key: ValueKey<String>('create-${_draft.kind.name}-${spec.id}'),
      label: spec.optional ? l.createOptional(label) : label,
      controller: _controller(spec.id),
      hint: spec.hint?.call(l),
      help: spec.help?.call(l),
      unit: spec.unit,
      mono: spec.mono,
      obscure: secret && !shown,
      maxLines: spec.input == FieldInput.multiline ? 6 : 1,
      keyboardType: switch (spec.input) {
        FieldInput.number => TextInputType.number,
        FieldInput.decimal => const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        FieldInput.phone => TextInputType.phone,
        FieldInput.email => TextInputType.emailAddress,
        FieldInput.url => TextInputType.url,
        FieldInput.secret => TextInputType.visiblePassword,
        _ => TextInputType.text,
      },
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      error: problem == null ? null : problemText(context, problem),
      onChanged: (String v) => _set(spec.id, v),
      trailing: <Widget>[
        if (secret)
          ZxIconButton(
            icon: shown ? ZxIcons.eyeOff : ZxIcons.eye,
            tooltip: shown ? l.createHidePassword : l.createShowPassword,
            flat: true,
            onPressed: () => setState(() {
              shown ? _revealed.remove(spec.id) : _revealed.add(spec.id);
            }),
          ),
        if (spec.date != null)
          ZxIconButton(
            icon: ZxIcons.calendar,
            tooltip: l.createPickDate,
            flat: true,
            onPressed: () => unawaited(_pickDate(spec)),
          ),
        if (_draft.kind == CreateKind.wifi && spec.id == 'password')
          ZxIconButton(
            icon: ZxIcons.refresh,
            tooltip: l.createMakePassword,
            flat: true,
            onPressed: () {
              final String password = strongPassword(math.Random.secure());
              _controller(spec.id).text = password;
              _revealed.add(spec.id);
              _set(spec.id, password);
            },
          ),
      ],
    );
  }

  /// Fills the date field [spec] from the pickers: a day and a time, or
  /// the day only for an all-day event and a GS1 date.
  Future<void> _pickDate(TextSpec spec) async {
    final String now = _draft.value(spec.id);
    final String? picked;
    switch (spec.date) {
      case FieldDate.gs1:
        final DateTime? day = await pickDate(
          context,
          initial: parseGs1Date(now),
        );
        picked = day == null ? null : formatGs1Date(day);
      case FieldDate.dateTime when _draft.value('allDay') == 'true':
        final DateTime? day = await pickDate(
          context,
          initial: parseFormDateTime(now) ?? _startOf(spec),
        );
        picked = day == null ? null : formatDay(day);
      case FieldDate.dateTime:
        final DateTime? time = await pickDateTime(
          context,
          initial: parseFormDateTime(now) ?? _startOf(spec),
        );
        picked = time == null ? null : formatDateTime(time);
      case null:
        picked = null;
    }
    if (picked == null || !mounted) {
      return;
    }
    _controller(spec.id).text = picked;
    _set(spec.id, picked);
  }

  /// Where the end of an event starts its picker: an hour after its start.
  DateTime? _startOf(TextSpec spec) {
    if (spec.id != 'end') {
      return null;
    }
    final DateTime? start = parseFormDateTime(_draft.value('start'));
    return start?.add(const Duration(hours: 1));
  }

  Widget _choice(BuildContext context, ChoiceSpec spec) {
    final AppLocalizations l = context.l10n;
    final String label = spec.label(l);
    if (spec.id == 'service') {
      return _Labelled(label: label, child: _service(context, label));
    }
    final Widget picker = spec.choices.length <= 3
        ? ZxSegmented<String>(
            segments: <ZxSegment<String>>[
              for (final Choice c in spec.choices)
                ZxSegment<String>(c.value, c.label(l)),
            ],
            value: _draft.value(spec.id),
            onChanged: (String v) => _set(spec.id, v),
          )
        : ZxDropdown<String>(
            semanticLabel: label,
            value: _draft.value(spec.id),
            items: <ZxDropdownItem<String>>[
              for (final Choice c in spec.choices)
                ZxDropdownItem<String>(c.value, c.label(l)),
            ],
            onChanged: (String v) => _set(spec.id, v),
          );
    return _Labelled(label: label, child: picker);
  }

  /// The service a link opens: its logo and name; a tap opens every
  /// service in two columns.
  Widget _service(BuildContext context, String label) {
    final LinkService service = serviceOf(_draft.values);
    return ZxGroup(
      children: <Widget>[
        ZxRow(
          key: const ValueKey<String>('create-link-service'),
          title: service.displayName,
          leading: ZxIconTile(serviceIcon(service)),
          chevron: true,
          semanticLabel: '$label, ${service.displayName}',
          onTap: () async {
            final LinkService? picked = await pickService(
              context,
              title: label,
              current: service,
            );
            if (picked != null && picked != service && mounted) {
              _set('service', picked.name);
            }
          },
        ),
      ],
    );
  }

  Widget _file(BuildContext context, FileSpec spec, FieldProblem? problem) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final String? name = _draft.fileName;
    return _Labelled(
      label: spec.label(l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ZxGroup(
            children: <Widget>[
              ZxRow(
                leading: const ZxIconTile(ZxIcons.file, tone: ZxTileTone.brand),
                title: name ?? l.createChooseFile,
                detail: name == null
                    ? l.createFileDetail
                    : l.createFileBytes(_draft.bytes?.length ?? 0),
                trailing: ZxButton(
                  label: name == null ? l.createChoose : l.createReplace,
                  onPressed: () => unawaited(_pickFile()),
                ),
              ),
            ],
          ),
          if (problem != null && (_touched.contains(spec.id) || _showAll))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                problemText(context, problem),
                style: zx.text.rowDetail.copyWith(color: zx.colors.danger),
              ),
            ),
        ],
      ),
    );
  }
}

/// A strong Wi-Fi password: four groups of letters and digits, easy to
/// type from a card.
String strongPassword(math.Random random) {
  const String chars = 'abcdefghjkmnpqrstuvwxyz23456789';
  return List<String>.generate(
    4,
    (int _) => List<String>.generate(
      4,
      (int _) => chars[random.nextInt(chars.length)],
    ).join(),
  ).join('-');
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            label,
            style: zx.text.label.copyWith(
              letterSpacing: 0,
              color: zx.colors.inkMuted,
            ),
          ),
        ),
        Align(alignment: AlignmentDirectional.centerStart, child: child),
      ],
    );
  }
}

/// The live code with its format, or why there is none yet.
class _Preview extends StatelessWidget {
  const _Preview({
    this.fill = false,
    required this.spec,
    required this.style,
    required this.draft,
    required this.problems,
    required this.shownProblems,
    required this.encodeError,
    required this.onFormat,
    required this.onEncoded,
    this.fitText,
    this.onMoreFormats,
  });

  /// Fills the height it is given, the code as large as it fits: the
  /// code's side of a wide page.
  final bool fill;

  final CodeSpec? spec;
  final BarcodeStyle style;
  final CreateDraft draft;
  final int problems;
  final int shownProblems;
  final Object? encodeError;
  final ValueChanged<BarcodeFormat> onFormat;
  final void Function(BarcodeSymbol? symbol, Object? error) onEncoded;

  /// The text each format of the menu is checked against: one that surely
  /// cannot hold it is greyed out with the reason.
  final String? fitText;

  /// The last item of the menu, "More formats…"; `null` for none.
  final VoidCallback? onMoreFormats;

  /// A format of the menu: greyed out, with the reason, when it surely
  /// cannot hold [fitText]. The chosen one stays as it is: the preview
  /// says what is wrong.
  ZxDropdownItem<BarcodeFormat?> _formatItem(
    AppLocalizations l,
    BarcodeFormat f,
  ) {
    final String? text = fitText;
    final FitProblem? problem = f == draft.format || text == null
        ? null
        : fitProblem(f, text);
    return ZxDropdownItem<BarcodeFormat?>(
      f,
      f.displayName,
      enabled: problem == null,
      detail: problem == null ? null : fitReason(l, problem),
      leading: SizedBox(
        width: 40,
        height: 32,
        child: FormatSample(f, padding: 3, radius: 6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final CodeSpec? spec = this.spec;
    final List<BarcodeFormat> formats = draft.kind.formats;
    // At least the code's place; taller with large text.
    Widget blocked(String title, String detail) => Container(
      constraints: BoxConstraints(minHeight: fill ? 0 : 200),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(space4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(radiusLg),
        border: Border.all(color: c.line, width: zx.edgeWidth),
      ),
      child: Semantics(
        liveRegion: true,
        child: _FitIf(
          fill: fill,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ScannerIcon(
                shownProblems > 0 || encodeError != null
                    ? ZxIcons.warn
                    : ZxIcons.qr,
                size: 28,
                color: shownProblems > 0 || encodeError != null
                    ? c.danger
                    : c.inkMuted,
              ),
              const SizedBox(height: space2),
              Text(
                title,
                textAlign: TextAlign.center,
                style: zx.text.bodyStrong.copyWith(color: c.ink),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: zx.text.rowDetail.copyWith(color: c.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
    Widget image(double size) => CodeImage(
      spec: spec!,
      style: style,
      size: size,
      semanticLabel: l.createPreviewLabel,
      onEncoded: onEncoded,
      placeholder: encodeError == null
          ? SizedBox(width: size, height: math.min(size, 196))
          : blocked(l.createCannotHold, l.createCannotHoldDetail),
    );
    final Widget code = spec == null
        ? blocked(
            shownProblems > 0
                ? l.createFieldsToFix(shownProblems)
                : l.createFillIn,
            l.createCodeAppears,
          )
        : Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.all(space4),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(radiusLg),
            ),
            child: fill
                // As large as the side allows: a square for a 2D code, the
                // width for a linear one; scaled down when a card's caption
                // makes it taller than the room.
                ? LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints box) {
                      final double side = math.max(
                        0,
                        draft.format.isLinear
                            ? box.maxWidth
                            : math.min(box.maxWidth, box.maxHeight),
                      );
                      return FittedBox(
                        fit: BoxFit.scaleDown,
                        child: image(side),
                      );
                    },
                  )
                : image(draft.format.isLinear ? 260 : 196),
          );
    return Semantics(
      container: true,
      label: l.createPreview,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (fill) Expanded(child: code) else code,
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              if (formats.length > 1 || onMoreFormats != null)
                Flexible(
                  // `null` stands for "More formats…".
                  child: ZxDropdown<BarcodeFormat?>(
                    inline: true,
                    semanticLabel: l.createFormat,
                    value: draft.format,
                    menuWidth: 300,
                    items: <ZxDropdownItem<BarcodeFormat?>>[
                      for (final BarcodeFormat f in formats) _formatItem(l, f),
                      if (onMoreFormats != null)
                        ZxDropdownItem<BarcodeFormat?>(
                          null,
                          l.createMoreFormats,
                        ),
                    ],
                    onChanged: (BarcodeFormat? f) =>
                        f == null ? onMoreFormats?.call() : onFormat(f),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    draft.kind == CreateKind.sepa
                        ? '${draft.format.displayName} · ECC M'
                        : draft.format.displayName,
                    style: zx.text.row.copyWith(
                      fontWeight: FontWeight.w500,
                      color: c.inkMuted,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// [child] scaled down to the room it has when [fill] is on.
class _FitIf extends StatelessWidget {
  const _FitIf({required this.fill, required this.child});

  final bool fill;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      fill ? FittedBox(fit: BoxFit.scaleDown, child: child) : child;
}

/// Save to My codes and Export, or the problems first.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.ready,
    required this.saving,
    required this.editing,
    required this.onExport,
    required this.onMine,
  });

  final bool ready;
  final bool saving;

  /// A made code is edited: the first button saves it in its place.
  final bool editing;
  final VoidCallback onExport;
  final VoidCallback onMine;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final bool on = ready && !saving;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) => _buttons(
        l,
        on: on,
        // A narrow code column: "Save", the star saying where to.
        short: c.maxWidth < 330,
      ),
    );
  }

  Widget _buttons(AppLocalizations l, {required bool on, required bool short}) {
    return Row(
      children: <Widget>[
        Expanded(
          flex: 3,
          child: ZxButton(
            label: editing
                ? l.createSaveChanges
                : (short ? l.createSave : l.createSaveToMine),
            icon: editing ? ZxIcons.check : ZxIcons.star,
            expand: true,
            onPressed: on ? onMine : null,
          ),
        ),
        const SizedBox(width: space2),
        Expanded(
          flex: 2,
          child: ZxButton(
            label: l.createExport,
            kind: ZxButtonKind.primary,
            icon: ZxIcons.share,
            expand: true,
            onPressed: on ? onExport : null,
          ),
        ),
      ],
    );
  }
}
