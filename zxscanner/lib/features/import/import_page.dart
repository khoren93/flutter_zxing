import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/routes.dart';
import '../../data/scanned.dart';
import '../../platform/capabilities.dart';
import '../../platform/file_limits.dart';
import '../../platform/system_actions.dart';
import '../../ui/announce.dart';
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/fields.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'crop_page.dart';
import 'import_models.dart';
import 'import_session.dart';
import 'import_start.dart';

/// "About 20 s", "About 2 min".
String _about(AppLocalizations l10n, Duration left) {
  final int seconds = left.inSeconds;
  return l10n.importAbout(
    seconds < 60
        ? l10n.durationSeconds(
            seconds < 10 ? seconds + 1 : (seconds / 5).ceil() * 5,
          )
        : l10n.durationMinutes((seconds / 60).ceil()),
  );
}

/// The kind and the format of [barcode]: "Link · QR Code"; copied text
/// has no format.
String _kindAndFormat(BuildContext context, Barcode barcode) {
  final String kind = ScannerLocalizations.of(context).kindOf(barcode.content);
  return barcode.format == BarcodeFormat.unknown
      ? kind
      : '$kind · ${barcode.format.displayName}';
}

/// The text of the codes for Copy all and Share all: one a line, without
/// one-time passwords, whose secret is not handed on (D-04).
String _allText(List<FoundCode> codes) => <String>[
  for (final FoundCode c in codes)
    if (c.barcode.content is! OtpContent &&
        c.barcode.content is! DriverLicenseContent)
      c.barcode.text,
].join('\n');

/// The files being read and the codes found in them (boards ZxsScanPdf,
/// ZxsScanFound, ZxsDeskDrop, ZxsStatesLoading, ZxsStatesErrors): a
/// progress while reading, a PDF's pages, then the codes, as a list on
/// phones and a table on wide windows.
class ImportPage extends ConsumerStatefulWidget {
  const ImportPage({super.key});

  @override
  ConsumerState<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends ConsumerState<ImportPage> {
  /// Kept from the start: [dispose] cannot read providers.
  late final ImportSession _session;

  /// The pages of a PDF chosen on its page view; `null` until shown.
  Set<int>? _pages;

  /// The codes are shown instead of a PDF's pages.
  bool _showCodes = false;

  /// Only the pages with codes.
  bool _withCodes = false;

  /// The request a dialog is open for.
  PasswordRequest? _asking;

  @override
  void initState() {
    super.initState();
    _session = ref.read(importSessionProvider.notifier);
    // A request made before the page was built.
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      final PasswordRequest? request = ref.read(importSessionProvider).password;
      if (mounted && request != null) {
        unawaited(_askPassword(request));
      }
    });
  }

  @override
  void dispose() {
    // Leaving stops the reading; what was found is kept.
    _session.stop();
    super.dispose();
  }

  Future<void> _askPassword(PasswordRequest request) async {
    if (identical(_asking, request)) {
      return;
    }
    _asking = request;
    final String? password = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => _PasswordDialog(request),
    );
    _session.answerPassword(password);
  }

  Future<void> _copy(List<FoundCode> codes) async {
    await ref.read(systemActionsProvider).copy(_allText(codes));
    if (mounted) {
      showNotice(context, context.l10n.importCopied);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ImportState state = ref.watch(importSessionProvider);
    ref.listen<PasswordRequest?>(
      importSessionProvider.select((ImportState s) => s.password),
      (PasswordRequest? before, PasswordRequest? now) {
        if (now != null) {
          unawaited(_askPassword(now));
        }
      },
    );
    ref.listen<ImportPhase>(
      importSessionProvider.select((ImportState s) => s.phase),
      (ImportPhase? before, ImportPhase now) {
        if (now == ImportPhase.done && before == ImportPhase.reading) {
          // What was found, said as it shows.
          final ImportState done = ref.read(importSessionProvider);
          announce(
            context,
            done.found.isEmpty
                ? context.l10n.importNoCodes
                : context.l10n.importCodes(done.found.length),
          );
        }
        if (now == ImportPhase.reading && before != ImportPhase.reading) {
          // Another import from this page: its own pages.
          setState(() {
            _pages = null;
            _showCodes = false;
            _withCodes = false;
          });
        }
      },
    );
    final AppLocalizations l10n = context.l10n;
    final FileOutcome? pdf = state.singlePdf;
    final bool pagesView =
        state.phase == ImportPhase.done &&
        state.found.isNotEmpty &&
        !_showCodes &&
        pdf != null &&
        pdf.pages.length > 1;
    if (pagesView) {
      _pages ??= <int>{
        for (int i = 0; i < pdf.pages.length; i++)
          if (pdf.pages[i].codes.isNotEmpty) i + 1,
      };
    }
    final List<FoundCode> shown = _showCodes && _pages != null
        ? <FoundCode>[
            for (final FoundCode c in state.found)
              if (c.page == null || _pages!.contains(c.page)) c,
          ]
        : state.found;

    final String title;
    final String? subtitle;
    final Widget body;
    List<Widget> actions = const <Widget>[];
    switch (state.phase) {
      case ImportPhase.idle:
        title = l10n.importCodes(0);
        subtitle = null;
        body = const SizedBox.shrink();
      case ImportPhase.reading:
        title = l10n.importReading(state.current ?? '');
        subtitle = state.fileCount > 1
            ? l10n.importFileCount(state.fileCount)
            : null;
        body = _Reading(state, onStop: _session.stop);
      case ImportPhase.done when state.found.isEmpty:
        final bool photo = state.files.every(
          (FileOutcome f) => f.kind.isPicture && f.problem == null,
        );
        title = state.croppable != null
            ? l10n.importPhoto
            : photo && state.files.length == 1
            ? l10n.importNoCodePhoto
            : l10n.importNoCodes;
        subtitle = state.files.length == 1 ? state.files.single.name : null;
        body = _Nothing(state, photo: photo);
      case ImportPhase.done when pagesView:
        final int codes = state.found.length;
        final int withCodes = pdf.pages
            .where((PageRead p) => p.codes.isNotEmpty)
            .length;
        title = pdf.name;
        subtitle =
            '${l10n.importPageCount(pdf.pages.length)} · '
            '${l10n.importCodesOnPages(l10n.importCodes(codes), l10n.importPageCount(withCodes))}';
        body = _Pages(
          pdf: pdf,
          selected: _pages!,
          withCodes: _withCodes,
          onWithCodes: (bool on) => setState(() => _withCodes = on),
          onToggle: (int page) => setState(() {
            if (!_pages!.remove(page)) {
              _pages!.add(page);
            }
          }),
          onShow: () => setState(() => _showCodes = true),
        );
      case ImportPhase.done:
        title = l10n.importCodes(shown.length);
        subtitle = state.files.length == 1
            ? (state.found.every((FoundCode c) => c.part)
                  ? l10n.importPart(state.files.single.name)
                  : state.files.single.name)
            : l10n.importCodesInFiles(
                l10n.importCodes(state.found.length),
                l10n.importFileCount(state.files.length),
              );
        actions = <Widget>[
          ZxButton(
            label: l10n.importCopyAll,
            icon: ZxIcons.copy,
            onPressed: () => unawaited(_copy(shown)),
          ),
          if (ref.watch(capabilitiesProvider).canShare)
            ZxButton(
              label: l10n.importShareAll,
              icon: ZxIcons.share,
              onPressed: () => unawaited(
                ref.read(systemActionsProvider).share(_allText(shown)),
              ),
            ),
        ];
        body = _Found(state, codes: shown);
    }
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Header(
              title: title,
              subtitle: subtitle,
              actions: actions,
              onBack: _showCodes && pdf != null && pdf.pages.length > 1
                  ? () => setState(() => _showCodes = false)
                  : null,
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// Back, the title and its line, and the actions: beside the title on
/// wide windows, under it on phones.
class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.actions,
    this.onBack,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// Back within the page (from the codes to the pages); default pops.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final bool wide = isWideLayout(context);
    // A phone in landscape: the actions beside the title, as wide, in the
    // phone's small header.
    final bool large = wide && !isShortLayout(context);
    final bool canPop = GoRouter.of(context).canPop();
    final Widget heading = Row(
      children: <Widget>[
        if (onBack != null || canPop) ...<Widget>[
          ZxIconButton(
            icon: ZxIcons.back,
            tooltip: context.l10n.back,
            onPressed: onBack ?? () => context.pop(),
          ),
          const SizedBox(width: space3),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(
                container: true,
                header: true,
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: (large ? zx.text.largeTitle : zx.text.title).copyWith(
                    color: c.ink,
                  ),
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                ),
            ],
          ),
        ),
        if (wide)
          for (final Widget action in actions) ...<Widget>[
            const SizedBox(width: space2),
            action,
          ],
      ],
    );
    return Padding(
      padding: large
          ? const EdgeInsets.fromLTRB(40, 36, 40, 16)
          : const EdgeInsets.fromLTRB(20, 14, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          heading,
          if (!wide && actions.isNotEmpty) ...<Widget>[
            const SizedBox(height: space4),
            Wrap(spacing: space2, runSpacing: space2, children: actions),
          ],
        ],
      ),
    );
  }
}

/// The file being read: page by page with the time left, Stop, and the
/// codes as they are found.
class _Reading extends StatelessWidget {
  const _Reading(this.state, {required this.onStop});

  final ImportState state;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final Duration? left = state.timeLeft;
    final double? progress = state.pageCount > 0
        ? state.page / state.pageCount
        : null;
    return ListView(
      padding: _listPadding(context),
      children: <Widget>[
        ZxCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (state.pageCount > 0)
                Text(
                  l10n.importReadingPage(state.page, state.pageCount),
                  style: zx.text.bodyStrong.copyWith(color: c.ink),
                ),
              const SizedBox(height: space3),
              Semantics(
                value: progress == null ? null : '${(progress * 100).round()}%',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    color: zx.accent.fill,
                    backgroundColor: c.line,
                  ),
                ),
              ),
              const SizedBox(height: space3),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      <String>[
                        if (left != null) _about(l10n, left),
                        l10n.importSoFar(state.found.length),
                      ].join(' · '),
                      style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                    ),
                  ),
                  ZxButton(label: l10n.importStop, onPressed: onStop),
                ],
              ),
            ],
          ),
        ),
        if (state.found.isNotEmpty) ...<Widget>[
          const SizedBox(height: space4),
          ZxSectionLabel(l10n.importFoundSoFar),
          ZxGroup(
            children: <Widget>[
              for (final FoundCode code in state.found.reversed)
                _CodeRow(code, where: _pageOf(context, code)),
            ],
          ),
        ],
      ],
    );
  }
}

String? _pageOf(BuildContext context, FoundCode code) =>
    code.page == null ? null : context.l10n.importPage(code.page!);

EdgeInsets _listPadding(BuildContext context) => EdgeInsets.fromLTRB(
  pageSide(context),
  0,
  pageSide(context),
  24 + MediaQuery.viewPaddingOf(context).bottom,
);

/// One code found: its picture, title, kind and format; opens its page
/// once it is in History.
class _CodeRow extends StatelessWidget {
  const _CodeRow(this.code, {this.where});

  final FoundCode code;

  /// Its page, on a list of several pages.
  final String? where;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final String? id = code.id;
    return ZxRow(
      leading: ExcludeSemantics(
        child: BarcodeThumbnail(code.barcode, size: 44),
      ),
      title: codeTitle(code.barcode),
      detail: _kindAndFormat(context, code.barcode),
      trailing: where == null
          ? null
          : Text(
              where!,
              style: zx.text.rowDetail.copyWith(color: zx.colors.inkMuted),
            ),
      chevron: id != null,
      onTap: id == null ? null : () => unawaited(context.push(resultPath(id))),
    );
  }
}

/// The codes found: grouped by page or file on phones, a table on wide
/// windows; what was saved, and the files that gave nothing.
class _Found extends StatelessWidget {
  const _Found(this.state, {required this.codes});

  final ImportState state;
  final List<FoundCode> codes;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final AppLocalizations l10n = context.l10n;
    final bool severalFiles = state.files.length > 1;
    final List<Widget> notes = <Widget>[
      if (state.stopped) _Note(l10n.importStopped),
      ..._problems(context, state),
      _Note(
        state.folder == null
            ? l10n.importSaved
            : l10n.importSavedFolder(state.folder!),
      ),
    ];
    if (isWideLayout(context)) {
      return ListView(
        padding: _listPadding(context),
        children: <Widget>[
          _TableHeader(zx: zx),
          for (final FoundCode code in codes) _TableRow(code),
          const SizedBox(height: space3),
          ...notes,
        ],
      );
    }
    // Groups in the order read: by page in one PDF, by file in several.
    final List<(String?, List<FoundCode>)> groups =
        <(String?, List<FoundCode>)>[];
    for (final FoundCode code in codes) {
      final String? group = severalFiles
          ? (code.page == null
                ? code.file
                : l10n.importWhere(code.file, code.page!))
          : _pageOf(context, code);
      if (groups.isEmpty || groups.last.$1 != group) {
        groups.add((group, <FoundCode>[]));
      }
      groups.last.$2.add(code);
    }
    return ListView(
      padding: _listPadding(context),
      children: <Widget>[
        for (final (String? group, List<FoundCode> list) in groups) ...<Widget>[
          if (group != null) ZxSectionLabel(group),
          ZxGroup(
            children: <Widget>[for (final FoundCode c in list) _CodeRow(c)],
          ),
          const SizedBox(height: space3),
        ],
        ...notes,
      ],
    );
  }
}

List<Widget> _problems(BuildContext context, ImportState state) {
  final AppLocalizations l10n = context.l10n;
  final Set<String> withCodes = <String>{
    for (final FoundCode c in state.found) c.file,
  };
  return <Widget>[
    for (final FileOutcome f in state.files)
      if (f.problem == FileProblem.unreadable)
        _Note(l10n.importUnreadable(f.name), warn: true)
      else if (f.problem == FileProblem.locked)
        _Note(l10n.importLocked(f.name), warn: true)
      else if (f.problem == FileProblem.tooLarge)
        _Note(
          l10n.fileTooLarge(f.name, FileLimit.picture.megabytes),
          warn: true,
        )
      else if (state.files.length > 1 && !withCodes.contains(f.name))
        _Note(l10n.importNoCodesIn(f.name)),
  ];
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.warn = false});

  final String text;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: space1, vertical: space1),
      child: Text(
        text,
        style: zx.text.rowDetail.copyWith(
          color: warn ? zx.colors.signalInk : zx.colors.inkMuted,
        ),
      ),
    );
  }
}

const List<int> _columns = <int>[5, 2, 2, 3];

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.zx});

  final ZxTheme zx;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final TextStyle style = zx.text.caption.copyWith(color: zx.colors.inkMuted);
    final List<String> names = <String>[
      l10n.importColCode,
      l10n.importColKind,
      l10n.importColFormat,
      l10n.importColWhere,
    ];
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(space3 + 56 + space3, 0, 44, space3),
        child: Row(
          children: <Widget>[
            for (int i = 0; i < names.length; i++)
              Expanded(
                flex: _columns[i],
                child: Text(names[i].toUpperCase(), style: style),
              ),
          ],
        ),
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow(this.code);

  final FoundCode code;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final Barcode b = code.barcode;
    final String kind = ScannerLocalizations.of(context).kindOf(b.content);
    final String format = b.format == BarcodeFormat.unknown
        ? '—'
        : b.format.displayName;
    final String where = code.page == null
        ? code.file
        : context.l10n.importWhere(code.file, code.page!);
    final String title = codeTitle(b);
    final String? id = code.id;
    return Tappable(
      onTap: id == null ? null : () => unawaited(context.push(resultPath(id))),
      semanticLabel: '$title, $kind, $format, $where',
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => Container(
        margin: const EdgeInsets.only(bottom: space2),
        padding: const EdgeInsets.all(space3),
        decoration: BoxDecoration(
          color: state.hovered || state.pressed ? c.raised : null,
          borderRadius: BorderRadius.circular(radiusMd),
          border: Border.all(
            color: state.hovered || state.pressed ? c.line : Colors.transparent,
            width: zx.edgeWidth,
          ),
        ),
        child: Row(
          children: <Widget>[
            BarcodeThumbnail(b, size: 56),
            const SizedBox(width: space3),
            Expanded(
              flex: _columns[0],
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: zx.text.row.copyWith(color: c.ink),
              ),
            ),
            Expanded(
              flex: _columns[1],
              child: Text(kind, style: zx.text.body.copyWith(color: c.ink)),
            ),
            Expanded(
              flex: _columns[2],
              child: Text(
                format,
                style: zx.text.mono.copyWith(color: c.inkMuted),
              ),
            ),
            Expanded(
              flex: _columns[3],
              child: Text(
                where,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: zx.text.rowDetail.copyWith(color: c.inkMuted),
              ),
            ),
            SizedBox(
              width: 32,
              child: id == null
                  ? null
                  : ScannerIcon(ZxIcons.chev, size: 20, color: c.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nothing found: why a photo may have failed and how to take a better
/// one; another photo or other files. One photo is shown, and a part of
/// it can be read: Crop to the code (board ZxsStatesErrors M).
class _Nothing extends ConsumerWidget {
  const _Nothing(this.state, {required this.photo});

  final ImportState state;

  /// Only readable photos: the tips are about photos.
  final bool photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ZxTheme zx = ZxTheme.of(context);
    final AppLocalizations l10n = context.l10n;
    final bool photos = ref.watch(capabilitiesProvider).canPickPhotos;
    final FileOutcome? croppable = state.croppable;
    final Widget tips = ZxGroup(
      children: <Widget>[
        ZxRow(
          leading: const ZxIconTile(ZxIcons.focus),
          title: l10n.importTipSharper,
          detail: l10n.importTipSharperDetail,
        ),
        ZxRow(
          leading: const ZxIconTile(ZxIcons.scan),
          title: l10n.importTipCloser,
          detail: l10n.importTipCloserDetail,
        ),
        ZxRow(
          leading: const ZxIconTile(ZxIcons.sun),
          title: l10n.importTipLight,
          detail: l10n.importTipLightDetail,
        ),
      ],
    );
    final Widget why = Text(
      l10n.importNoCodePhotoWhy,
      style: zx.text.body.copyWith(color: zx.colors.inkMuted),
    );
    // Beside Crop to the code: another photo, or other files where photos
    // cannot be picked.
    final Widget more = photos
        ? ZxButton(
            label: l10n.importAnotherPhoto,
            onPressed: () => unawaited(photosImport(context, ref)),
          )
        : ZxButton(
            label: l10n.importOtherFiles,
            onPressed: () => unawaited(filesImport(context, ref)),
          );
    if (croppable != null) {
      return ListView(
        padding: _listPadding(context),
        children: <Widget>[
          Semantics(
            image: true,
            label: croppable.name,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radiusLg),
              child: SizedBox(
                height: 210,
                child: ColoredBox(
                  color: cameraColor,
                  child: Image(
                    image: ResizeImage(
                      MemoryImage(croppable.bytes!),
                      width: 1024,
                      height: 1024,
                      policy: ResizeImagePolicy.fit,
                    ),
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (
                      BuildContext context,
                      Object error,
                      StackTrace? s,
                    ) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: space4),
          Semantics(
            container: true,
            header: true,
            child: Text(
              l10n.importNoCodePhoto,
              style: zx.text.title.copyWith(color: zx.colors.ink),
            ),
          ),
          const SizedBox(height: space1),
          why,
          const SizedBox(height: space4),
          Wrap(
            spacing: space2,
            runSpacing: space2,
            children: <Widget>[
              ZxButton(
                label: l10n.importCrop,
                icon: ZxIcons.area,
                kind: ZxButtonKind.primary,
                onPressed: () => unawaited(showCropPage(context)),
              ),
              more,
            ],
          ),
          const SizedBox(height: space4),
          tips,
        ],
      );
    }
    return ListView(
      padding: _listPadding(context),
      children: <Widget>[
        if (photo) ...<Widget>[why, const SizedBox(height: space4), tips] else
          ..._problems(context, state),
        if (state.stopped) _Note(l10n.importStopped),
        const SizedBox(height: space5),
        Wrap(
          spacing: space2,
          runSpacing: space2,
          children: <Widget>[
            if (photo && photos)
              ZxButton(
                label: l10n.importAnotherPhoto,
                icon: ZxIcons.image,
                kind: ZxButtonKind.primary,
                onPressed: () => unawaited(photosImport(context, ref)),
              ),
            ZxButton(
              label: l10n.importOtherFiles,
              icon: ZxIcons.file,
              kind: photo && photos
                  ? ZxButtonKind.secondary
                  : ZxButtonKind.primary,
              onPressed: () => unawaited(filesImport(context, ref)),
            ),
          ],
        ),
      ],
    );
  }
}

/// The pages of one PDF: each with its number of codes; those with codes
/// are chosen; "Show N codes" shows the codes of the chosen pages.
class _Pages extends StatelessWidget {
  const _Pages({
    required this.pdf,
    required this.selected,
    required this.withCodes,
    required this.onWithCodes,
    required this.onToggle,
    required this.onShow,
  });

  final FileOutcome pdf;
  final Set<int> selected;
  final bool withCodes;
  final ValueChanged<bool> onWithCodes;
  final ValueChanged<int> onToggle;
  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final EdgeInsets pad = _listPadding(context);
    final List<int> pages = <int>[
      for (int i = 0; i < pdf.pages.length; i++)
        if (!withCodes || pdf.pages[i].codes.isNotEmpty) i + 1,
    ];
    final int count = <int>[
      for (final int p in selected) pdf.pages[p - 1].codes.length,
    ].fold(0, (int a, int b) => a + b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, space4),
          child: ZxSegmented<bool>(
            segments: <ZxSegment<bool>>[
              ZxSegment<bool>(false, l10n.importAllPages),
              ZxSegment<bool>(true, l10n.importWithCodes),
            ],
            value: withCodes,
            onChanged: onWithCodes,
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, space4),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 140,
              mainAxisSpacing: space4,
              crossAxisSpacing: space4,
              childAspectRatio: 0.62,
            ),
            itemCount: pages.length,
            itemBuilder: (BuildContext context, int i) => _PageTile(
              number: pages[i],
              page: pdf.pages[pages[i] - 1],
              selected: selected.contains(pages[i]),
              onTap: () => onToggle(pages[i]),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(pad.left, space2, pad.right, pad.bottom),
          child: ZxButton(
            label: l10n.importShowCodes(count),
            kind: ZxButtonKind.primary,
            large: true,
            expand: true,
            onPressed: count == 0 ? null : onShow,
          ),
        ),
      ],
    );
  }
}

class _PageTile extends StatelessWidget {
  const _PageTile({
    required this.number,
    required this.page,
    required this.selected,
    required this.onTap,
  });

  final int number;
  final PageRead page;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final int codes = page.codes.length;
    final String label = context.l10n.importPage(number);
    return Tappable(
      onTap: onTap,
      selected: selected,
      semanticLabel: '$label, ${context.l10n.importCodes(codes)}',
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => Column(
        children: <Widget>[
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(radiusSm),
                      border: Border.all(
                        color: selected ? zx.accent.fill : c.line,
                        width: selected ? 2 : zx.edgeWidth,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _Thumbnail(page),
                  ),
                ),
                if (codes > 0)
                  Positioned(
                    top: -8,
                    right: -8,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 24),
                      height: 24,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        color: zx.accent.fill,
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        '$codes',
                        style: zx.text.caption.copyWith(
                          color: zx.accent.onFill,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: space2),
          Text(
            label,
            style: zx.text.label.copyWith(
              color: codes > 0 ? c.ink : c.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// The small picture of a page, made from its BGRA pixels.
class _Thumbnail extends StatefulWidget {
  const _Thumbnail(this.page);

  final PageRead page;

  @override
  State<_Thumbnail> createState() => _ThumbnailState();
}

class _ThumbnailState extends State<_Thumbnail> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    final PageRead page = widget.page;
    final Uint8List? pixels = page.thumbnail;
    if (pixels != null && page.thumbnailWidth > 0) {
      ui.decodeImageFromPixels(
        pixels,
        page.thumbnailWidth,
        page.thumbnailHeight,
        ui.PixelFormat.bgra8888,
        (ui.Image image) {
          if (mounted) {
            setState(() => _image = image);
          } else {
            image.dispose();
          }
        },
      );
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _image == null
      ? const SizedBox.expand()
      : RawImage(image: _image, fit: BoxFit.contain);
}

/// Asks for the password of a PDF; says when it was wrong. The password
/// is used once and not kept.
class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog(this.request);

  final PasswordRequest request;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final TextEditingController _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _open() => Navigator.of(context).pop(_password.text);

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    // A tap beside it does not skip the file, but Escape does, as Skip.
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(),
      },
      child: Dialog(
        backgroundColor: c.raised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(space5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Semantics(
                  container: true,
                  header: true,
                  child: Text(
                    l10n.importPasswordTitle(widget.request.file),
                    style: zx.text.heading.copyWith(color: c.ink),
                  ),
                ),
                const SizedBox(height: space2),
                Text(
                  l10n.importPasswordBody,
                  style: zx.text.body.copyWith(color: c.inkMuted),
                ),
                const SizedBox(height: space4),
                ZxTextField(
                  label: l10n.importPassword,
                  controller: _password,
                  obscure: true,
                  // Focus goes into the dialog: typing starts at once, and
                  // Escape reaches the shortcut above.
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (String _) => _open(),
                  error: widget.request.wrong ? l10n.importPasswordWrong : null,
                ),
                const SizedBox(height: space5),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: space2,
                  runSpacing: space2,
                  children: <Widget>[
                    ZxButton(
                      label: l10n.importSkipFile,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    ZxButton(
                      label: l10n.importOpen,
                      kind: ZxButtonKind.primary,
                      onPressed: _open,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
