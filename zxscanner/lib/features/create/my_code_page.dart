import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/routes.dart';
import '../../data/db/database.dart';
import '../../data/library.dart';
import '../../data/providers.dart';
import '../../platform/code_files.dart';
import '../../platform/code_maker.dart';
import '../../platform/screen_brightness.dart';
import '../../platform/system_actions.dart';
import '../../ui/buttons.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../import/import_start.dart' show showNotice;
import 'code_image.dart';
import 'create_data.dart';
import 'create_fields.dart';
import 'create_kinds.dart';
import 'create_widgets.dart';
import 'export_sheet.dart' show exportFileName;

/// My codes full screen (board ZxsCreateMyCode): one code at a time on a
/// dark page, swiped to the next, with the screen at full brightness while
/// it is open.
class MyCodePage extends ConsumerStatefulWidget {
  const MyCodePage({required this.id, super.key});

  /// The id of the History code shown first.
  final String id;

  @override
  ConsumerState<MyCodePage> createState() => _MyCodePageState();
}

class _MyCodePageState extends ConsumerState<MyCodePage> {
  PageController? _pages;
  int _index = 0;
  late final ScreenBrightness _brightness = ref.read(screenBrightnessProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_brightness.raise());
  }

  @override
  void dispose() {
    unawaited(_brightness.restore());
    _pages?.dispose();
    super.dispose();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppSection.create.path);
    }
  }

  Future<void> _share(CodeRow row, SavedDesign saved) async {
    final CodeSpec? spec = specOfRow(row);
    if (spec == null) {
      return;
    }
    final CodeMaker maker = ref.read(codeMakerProvider);
    // Read now: the page may be gone once the picture is made.
    final CodeFiles files = ref.read(codeFilesProvider);
    final BarcodeStyle style = saved.style.toStyle();
    final BarcodeSymbol symbol = await encodeCached(maker, spec, style);
    final Uint8List png = await maker.png(symbol, style, 1024);
    await files.share(
      png,
      '${exportFileName(row.title, saved.kind?.name ?? '')}.png',
      'image/png',
    );
  }

  Future<void> _more(MyCodeRow mine) async {
    final AppLocalizations l = context.l10n;
    final LibraryRepository library = ref.read(libraryProvider);
    final bool? remove = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (BuildContext context) => CreateSheet(
        title: l.createMyCodes,
        children: <Widget>[
          ZxButton(
            label: l.createRemoveFromMine,
            kind: ZxButtonKind.danger,
            icon: ZxIcons.trash,
            expand: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          Text(
            l.createRemoveFromMineDetail,
            style: ZxTheme.of(context).text.rowDetail
                .copyWith(color: ZxTheme.of(context).colors.inkMuted),
          ),
        ],
      ),
    );
    if (remove ?? false) {
      await library.removeMyCode(mine.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData dark = buildTheme(
      brightness: Brightness.dark,
      highContrast: ZxTheme.of(context).highContrast,
      accent: ZxTheme.of(context).accent,
      latin: usesLatinScript(Localizations.localeOf(context)),
    );
    return Theme(
      data: dark,
      child: Builder(builder: _page),
    );
  }

  Widget _page(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AsyncValue<List<(MyCodeRow, CodeRow)>> all = ref.watch(
      myCodesProvider,
    );
    final List<(MyCodeRow, CodeRow)> codes =
        all.value ?? const <(MyCodeRow, CodeRow)>[];
    if (all.hasValue && codes.isEmpty) {
      // The last one was removed.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _close();
        }
      });
    }
    if (codes.isNotEmpty && _pages == null) {
      final int start = codes.indexWhere(
        ((MyCodeRow, CodeRow) e) => e.$2.id == widget.id,
      );
      _index = start < 0 ? 0 : start;
      _pages = PageController(initialPage: _index);
    }
    final int index = codes.isEmpty ? 0 : _index.clamp(0, codes.length - 1);
    final (MyCodeRow, CodeRow)? current = codes.isEmpty ? null : codes[index];
    final SavedDesign? saved = current == null
        ? null
        : SavedDesign.decode(current.$2.design);
    final bool editable =
        saved?.kind != null &&
        saved!.kind != CreateKind.file &&
        saved.kind != CreateKind.otp;
    final bool canRaise = ref.watch(screenBrightnessProvider).canRaise;

    return Scaffold(
      backgroundColor: c.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: <Widget>[
                  ZxIconButton(
                    icon: ZxIcons.close,
                    tooltip: l.createClose,
                    onPressed: _close,
                  ),
                  Expanded(
                    child: Semantics(
                      container: true,
                      header: true,
                      child: Text(
                        l.createMyCodes,
                        textAlign: TextAlign.center,
                        style: zx.text.bodyStrong.copyWith(color: c.inkMuted),
                      ),
                    ),
                  ),
                  ZxIconButton(
                    icon: ZxIcons.more,
                    tooltip: l.createMoreActions,
                    onPressed: current == null
                        ? null
                        : () => unawaited(_more(current.$1)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _pages == null
                  ? const SizedBox()
                  : PageView.builder(
                      controller: _pages,
                      itemCount: codes.length,
                      onPageChanged: (int i) => setState(() => _index = i),
                      itemBuilder: (BuildContext context, int i) =>
                          _MyCode(row: codes[i].$2),
                    ),
            ),
            if (codes.length > 1)
              Semantics(
                label: l.createCodeOf(index + 1, codes.length),
                excludeSemantics: true,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    for (int i = 0; i < codes.length; i++)
                      AnimatedContainer(
                        duration: motion(
                          context,
                          const Duration(milliseconds: 200),
                        ),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == index ? 18 : 6,
                        height: 6,
                        decoration: ShapeDecoration(
                          color: i == index ? c.ink : c.line,
                          shape: const StadiumBorder(),
                        ),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: ZxButton(
                      label: l.createShare,
                      icon: ZxIcons.share,
                      expand: true,
                      onPressed:
                          current == null || specOfRow(current.$2) == null
                          ? null
                          : () => unawaited(_share(current.$2, saved!)),
                    ),
                  ),
                  if (editable) ...<Widget>[
                    const SizedBox(width: space2),
                    Expanded(
                      child: ZxButton(
                        label: l.createEdit,
                        icon: ZxIcons.note,
                        expand: true,
                        // Go, not push: the shell under this page cannot
                        // be pushed again.
                        onPressed: () => context.go(
                          createFormPath(
                            saved.kind!.name,
                            from: current!.$2.id,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (canRaise)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    ScannerIcon(ZxIcons.sun, size: 14, color: c.inkMuted),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l.createBrightnessUp,
                        textAlign: TextAlign.center,
                        style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                      ),
                    ),
                  ],
                ),
              )
            else
              const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

/// One code: drawn large in its style, its name, and what it holds.
class _MyCode extends ConsumerWidget {
  const _MyCode({required this.row});

  final CodeRow row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final SavedDesign saved = SavedDesign.decode(row.design);
    final CreateKind? kind = saved.kind;
    final Map<String, String> values = saved.values ?? const <String, String>{};
    final CodeSpec? spec = specOfRow(row);
    final List<FieldSpec> fields = kind == null
        ? const <FieldSpec>[]
        : fieldsOf(kind);
    String? choice(String id) {
      for (final FieldSpec f in fields) {
        if (f is ChoiceSpec && f.id == id) {
          for (final Choice ch in f.choices) {
            if (ch.value == values[id]) {
              return ch.label(l);
            }
          }
        }
      }
      return null;
    }

    final String subtitle = <String>[
      if (kind != null) kindName(l, kind) else row.format,
      if (kind == CreateKind.wifi) ?choice('security'),
    ].join(' · ');
    final String password = values['password'] ?? '';
    final bool showPassword =
        kind == CreateKind.wifi &&
        password.isNotEmpty &&
        values['security'] != 'nopass';
    final List<String> held = <String>[
      for (final FieldSpec f in fields)
        if (f is TextSpec &&
            (values[f.id] ?? '').trim().isNotEmpty &&
            (f.when?.call(values) ?? true))
          f.label(l),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double side = (box.maxWidth - 48).clamp(160, 360);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          child: Column(
            children: <Widget>[
              if (spec == null)
                Container(
                  width: side,
                  height: side,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(space5),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(radiusLg),
                  ),
                  child: Text(
                    l.createCannotRedraw,
                    textAlign: TextAlign.center,
                    style: zx.text.body.copyWith(color: c.inkMuted),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFFFF),
                    borderRadius: BorderRadius.circular(32),
                  ),
                  child: CodeImage(
                    spec: spec,
                    style: saved.style.toStyle(),
                    size: side - 44,
                    semanticLabel: l.createPreviewLabel,
                  ),
                ),
              const SizedBox(height: 18),
              Text(
                row.title,
                textAlign: TextAlign.center,
                style: zx.text.title.copyWith(color: c.ink),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: zx.text.rowDetail.copyWith(color: c.inkMuted),
              ),
              const SizedBox(height: 18),
              if (showPassword)
                ZxGroup(
                  children: <Widget>[
                    ZxRow(
                      title: password,
                      detail: l.createFieldPassword,
                      trailing: ZxIconButton(
                        icon: ZxIcons.copy,
                        tooltip: l.createCopyPassword,
                        flat: true,
                        onPressed: () async {
                          await ref.read(systemActionsProvider).copy(password);
                          if (context.mounted) {
                            showNotice(context, l.createPasswordCopied);
                          }
                        },
                      ),
                    ),
                  ],
                )
              else if (held.isNotEmpty && kind != CreateKind.wifi)
                ZxGroup(
                  children: <Widget>[
                    ZxRow(title: held.join(', '), detail: l.createInTheCode),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}
