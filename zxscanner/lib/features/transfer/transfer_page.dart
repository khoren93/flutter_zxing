import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart' show PdfFont;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/preferences.dart';
import '../../app/routes.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../data/settings.dart';
import '../../data/transfer.dart';
import '../../platform/capabilities.dart';
import '../../platform/code_files.dart';
import '../../platform/code_maker.dart';
import '../../platform/file_limits.dart';
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/icons.dart';
import '../../ui/large_content.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../history/history_empty.dart' show historyFilterNames;
import '../history/history_state.dart';
import '../import/import_start.dart' show showNotice;
import '../settings/pdf_font.dart';
import '../settings/settings_scaffold.dart';
import 'code_table.dart';
import 'codes_pdf.dart' show codesPdfShows, codesPdfTexts;
import 'columns_sheet.dart';
import 'transfer_files.dart';

/// The codes an export takes.
enum ExportScope {
  /// Every code of History.
  all,

  /// What History shows with its search and filters.
  shown,

  /// The codes selected in History.
  selected,

  /// The codes of one folder: a batch.
  folder,
}

/// Where the column matches of other apps' tables are kept, by the names
/// of their columns.
const String _columnsKey = 'transfer.columns';

/// Export and import of History (board ZxsHistoryExport): which codes, the
/// format and what goes in, then the file through the share sheet or a
/// save dialog; or a file to read back, chosen or dropped.
class TransferPage extends ConsumerStatefulWidget {
  const TransferPage({
    this.import = false,
    this.scope,
    this.selected = const <String>[],
    this.folderId,
    super.key,
  });

  /// Opens on Import.
  final bool import;

  /// The codes to export first; the selected ones when [selected] has any.
  final ExportScope? scope;

  /// The ids selected in History.
  final List<String> selected;

  /// The folder (a batch) to export; it is the choice the page opens on.
  final String? folderId;

  @override
  ConsumerState<TransferPage> createState() => TransferPageState();
}

/// The state of [TransferPage]; tests read it.
class TransferPageState extends ConsumerState<TransferPage> {
  late bool importing = widget.import;
  late ExportScope scope = widget.folderId != null
      ? ExportScope.folder
      : widget.selected.isNotEmpty
      ? ExportScope.selected
      : widget.scope == ExportScope.selected ||
            widget.scope == ExportScope.folder
      ? ExportScope.all
      : widget.scope ?? ExportScope.all;
  ExportFormat format = ExportFormat.csv;
  bool notes = true;
  bool places = false;

  /// A file is made or read.
  bool busy = false;

  /// Files are dragged over the page.
  bool _over = false;

  /// What the last import did.
  ImportSummary? summary;

  /// How many codes each choice holds, once counted.
  final Map<ExportScope, int> counts = <ExportScope, int>{};

  @override
  void initState() {
    super.initState();
    unawaited(_count());
  }

  Future<void> _count() async {
    // Asked all at once: the page may be gone after the first answer.
    final Future<int> all = ref.read(transferProvider).count();
    final Future<List<String>?> shown = _ids(ExportScope.shown);
    final Future<List<String>?>? selected = widget.selected.isEmpty
        ? null
        : _ids(ExportScope.selected);
    final Future<List<String>?>? folder = widget.folderId == null
        ? null
        : _ids(ExportScope.folder);
    final (int, int, int, int) n = (
      await all,
      (await shown)!.length,
      (await selected)?.length ?? 0,
      (await folder)?.length ?? 0,
    );
    if (mounted) {
      setState(() {
        counts[ExportScope.all] = n.$1;
        counts[ExportScope.shown] = n.$2;
        counts[ExportScope.selected] = n.$3;
        counts[ExportScope.folder] = n.$4;
      });
    }
  }

  /// The ids of the codes [scope] takes, repeats too; `null` for all.
  Future<List<String>?> _ids(ExportScope scope) async {
    final HistoryRepository history = ref.read(historyProvider);
    return switch (scope) {
      ExportScope.all => null,
      ExportScope.shown => <String>[
        for (final CodeRow c in await history.list(
          ref.read(historyQueryProvider).filter(DateTime.now()),
        ))
          c.id,
      ],
      ExportScope.selected => history.withRepeats(widget.selected),
      ExportScope.folder => <String>[
        if (widget.folderId case final String id)
          for (final CodeRow c in await history.list(
            HistoryFilter(folderId: id),
          ))
            c.id,
      ],
    };
  }

  /// The scope the export takes: a backup takes everything.
  ExportScope get _scope =>
      format == ExportFormat.backup ? ExportScope.all : scope;

  // -------------------------------------------------------------------------
  // Export.

  /// Makes the file and hands it on: to the share sheet on phones and
  /// tablets, to a save dialog elsewhere.
  Future<void> export() async {
    setState(() => busy = true);
    final AppLocalizations l10n = context.l10n;
    // Read now: the page may be gone once the file is made.
    final TransferRepository transfer = ref.read(transferProvider);
    final CodeMaker maker = ref.read(codeMakerProvider);
    final CodeFiles files = ref.read(codeFilesProvider);
    final bool share = ref.read(capabilitiesProvider).startsOnCamera;
    try {
      final DateTime now = DateTime.now();
      final ExportFile file;
      if (format == ExportFormat.backup) {
        file = await makeExport(
          format,
          now: now,
          backup: await transfer.backup(),
        );
      } else {
        final List<TransferCode> codes = await transfer.codes(
          await _ids(_scope),
        );
        // Cyrillic or Armenian text in a PDF needs the downloaded font.
        final PdfFont? font = format == ExportFormat.pdf && mounted
            ? await pdfFontFor(
                context,
                ref,
                codesPdfTexts(codes, notes: notes),
                codesPdfShows,
              )
            : null;
        file = await makeExport(
          format,
          now: now,
          codes: codes,
          notes: notes,
          places: places,
          maker: maker,
          pdfFont: font,
        );
      }
      if (share) {
        await files.share(file.bytes, file.name, file.mimeType);
      } else if (await files.save(file.bytes, file.name, file.mimeType) &&
          mounted) {
        showNotice(context, l10n.transferSaved);
      }
    } on Object catch (e, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: e, stack: stack, library: 'zxscanner'),
      );
      if (mounted) {
        showNotice(context, l10n.transferFailed);
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  // -------------------------------------------------------------------------
  // Import.

  Future<void> _choose() async {
    final PickedFile? file;
    try {
      file = await ref.read(codeFilesProvider).pickFile();
    } on FileTooLarge catch (e) {
      _tooLarge(e);
      return;
    }
    if (file != null) {
      await importFile(file.bytes);
    }
  }

  void _tooLarge(FileTooLarge e) {
    if (mounted) {
      showNotice(context, context.l10n.fileTooLarge(e.name, e.limit.megabytes));
    }
  }

  /// Reads [bytes] and puts its codes into History; another app's table
  /// has its columns matched first.
  Future<void> importFile(Uint8List bytes) async {
    // After a file was picked or dropped: the page may be gone.
    if (!mounted) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    setState(() {
      busy = true;
      summary = null;
    });
    try {
      final TransferRepository transfer = ref.read(transferProvider);
      final bool pictures = ref.read(picturesProvider);
      final ImportSummary? done = switch (readImport(bytes)) {
        BackupRead(:final Backup backup) => await transfer.restore(
          backup,
          pictures: pictures,
        ),
        CodesRead(:final List<TransferCode> codes) =>
          await transfer.importCodes(codes, pictures: pictures),
        TableRead(:final List<List<String>> rows) => switch (await _match(
          rows,
        )) {
          final ColumnMatch match => await transfer.importCodes(
            otherCodes(rows, match),
          ),
          null => null,
        },
      };
      if (mounted) {
        setState(() => summary = done);
      }
    } on FormatException {
      if (mounted) {
        showNotice(context, l10n.transferUnreadable);
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  /// The columns of [rows]: as matched before for tables with the same
  /// column names, otherwise as the user matches them now.
  Future<ColumnMatch?> _match(List<List<String>> rows) async {
    final SettingsStore store = ref.read(settingsStoreProvider);
    final Map<String, Object?> saved = switch (store[_columnsKey]) {
      final Map<String, Object?> map => Map<String, Object?>.of(map),
      _ => <String, Object?>{},
    };
    final String signature = tableSignature(rows);
    if (ColumnMatch.fromJson(saved[signature]) case final ColumnMatch match
        when match.header && match.fits(widthOf(rows))) {
      return match;
    }
    if (!mounted) {
      return null;
    }
    final ColumnMatch? match = await showColumnsSheet(context, rows);
    if (match != null && match.header) {
      saved[signature] = match.toJson();
      store.write(_columnsKey, saved);
    }
    return match;
  }

  Future<void> _onDrop(DropDoneDetails details) async {
    _setOver(false);
    if (busy || details.files.isEmpty) {
      return;
    }
    final DropItem item = details.files.first;
    final Uint8List? bytes;
    try {
      bytes = await readWithin(
        FileLimit.data,
        name: item.name,
        size: await item.length(),
        read: item.readAsBytes,
      );
    } on FileTooLarge catch (e) {
      _tooLarge(e);
      return;
    }
    if (bytes != null) {
      await importFile(bytes);
    }
  }

  void _setOver(bool over) {
    if (_over != over && mounted) {
      setState(() => _over = over);
    }
  }

  // -------------------------------------------------------------------------
  // Building.

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Widget page = SettingsScaffold(
      title: l10n.transferTitle,
      children: <Widget>[
        ZxSegmented<bool>(
          expand: true,
          semanticLabel: l10n.transferMode,
          value: importing,
          segments: <ZxSegment<bool>>[
            ZxSegment<bool>(false, l10n.transferExport),
            ZxSegment<bool>(true, l10n.transferImport),
          ],
          onChanged: (bool v) => setState(() => importing = v),
        ),
        const SizedBox(height: space2),
        ...importing ? _import(context) : _export(context),
      ],
    );
    if (!importing || !ref.watch(capabilitiesProvider).canDropFiles) {
      return page;
    }
    return DropTarget(
      onDragEntered: (DropEventDetails _) => _setOver(true),
      onDragExited: (DropEventDetails _) => _setOver(false),
      onDragDone: (DropDoneDetails details) => unawaited(_onDrop(details)),
      child: page,
    );
  }

  List<Widget> _export(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool backup = format == ExportFormat.backup;
    final HistoryQuery query = ref.watch(historyQueryProvider);
    final List<String> filters = <String>[
      if (query.searching) l10n.transferSearched(query.text.trim()),
      ...historyFilterNames(context, ref, query),
    ];
    String count(ExportScope s) => switch (counts[s]) {
      final int n => l10n.transferCodes(n),
      null => '…',
    };
    final int? total = counts[_scope];
    return <Widget>[
      ZxSectionLabel(l10n.transferWhich),
      ZxGroup(
        children: <Widget>[
          _ScopeRow(
            title: l10n.transferAll,
            detail: count(ExportScope.all),
            on: _scope == ExportScope.all,
            onTap: () => setState(() => scope = ExportScope.all),
          ),
          _ScopeRow(
            title: l10n.transferShown,
            detail:
                '${filters.isEmpty ? l10n.transferNoFilter : filters.join(', ')}'
                ' · ${count(ExportScope.shown)}',
            on: _scope == ExportScope.shown,
            onTap: backup
                ? null
                : () => setState(() => scope = ExportScope.shown),
          ),
          if (widget.selected.isNotEmpty)
            _ScopeRow(
              title: l10n.transferSelected,
              detail: count(ExportScope.selected),
              on: _scope == ExportScope.selected,
              onTap: backup
                  ? null
                  : () => setState(() => scope = ExportScope.selected),
            ),
          if (widget.folderId case final String id)
            _ScopeRow(
              title: l10n.transferBatch,
              detail: <String>[
                ?_folderName(id),
                count(ExportScope.folder),
              ].join(' · '),
              on: _scope == ExportScope.folder,
              onTap: backup
                  ? null
                  : () => setState(() => scope = ExportScope.folder),
            ),
        ],
      ),
      ZxSectionLabel(l10n.transferFormat),
      _Formats(
        value: format,
        onChanged: (ExportFormat f) => setState(() => format = f),
      ),
      ZxSectionLabel(l10n.transferInclude),
      if (backup)
        SettingsNote(
          icon: ZxIcons.shield,
          child: Text(l10n.transferBackupHolds),
        )
      else
        ZxGroup(
          children: <Widget>[
            SettingsSwitchRow(
              icon: ZxIcons.image,
              title: l10n.transferPictures,
              detail: l10n.transferPicturesNone,
              value: false,
              onChanged: null,
            ),
            SettingsSwitchRow(
              icon: ZxIcons.note,
              title: l10n.transferNotes,
              value: notes,
              onChanged: (bool v) => setState(() => notes = v),
            ),
            SettingsSwitchRow(
              icon: ZxIcons.pin,
              title: l10n.transferPlaces,
              detail: l10n.transferPlacesDetail,
              value: places && format != ExportFormat.pdf,
              onChanged: format == ExportFormat.pdf
                  ? null
                  : (bool v) => setState(() => places = v),
            ),
          ],
        ),
      const SizedBox(height: space2),
      ZxButton(
        label: busy
            ? l10n.transferMaking
            : l10n.transferExportButton(total ?? 0),
        icon: ZxIcons.download,
        kind: ZxButtonKind.primary,
        large: true,
        expand: true,
        onPressed: busy || (total ?? 0) == 0 ? null : () => unawaited(export()),
      ),
      _Foot(l10n.transferExportFoot),
    ];
  }

  /// The name of the folder [id], once read.
  String? _folderName(String id) => <FolderCount?>[
    ...?ref.watch(folderCountsProvider).value,
    null,
  ].firstWhere((FolderCount? f) => f == null || f.folder.id == id)?.folder.name;

  List<Widget> _import(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool drop = ref.watch(capabilitiesProvider).canDropFiles;
    return <Widget>[
      _DropBox(
        title: busy ? l10n.transferReading : l10n.transferChoose,
        detail: drop ? l10n.transferDrop : null,
        over: _over,
        onTap: busy ? null : () => unawaited(_choose()),
      ),
      if (summary case final ImportSummary done)
        _Summary(
          summary: done,
          onOpen: () => context.go(AppSection.history.path),
        ),
      ZxSectionLabel(l10n.transferReads),
      ZxGroup(
        children: <Widget>[
          ZxRow(
            leading: const ZxIconTile(ZxIcons.download),
            title: l10n.transferReadsBackup,
            detail: l10n.transferReadsBackupDetail,
          ),
          ZxRow(
            leading: const ZxIconTile(ZxIcons.file),
            title: l10n.transferReadsOwn,
            detail: l10n.transferReadsOwnDetail,
          ),
          ZxRow(
            leading: const ZxIconTile(ZxIcons.list),
            title: l10n.transferReadsOther,
            detail: l10n.transferReadsOtherDetail,
          ),
        ],
      ),
      SettingsNote(icon: ZxIcons.info, child: Text(l10n.transferSkipNote)),
    ];
  }
}

/// A choice of codes: a radio, the choice and how many codes it holds.
class _ScopeRow extends StatelessWidget {
  const _ScopeRow({
    required this.title,
    required this.detail,
    required this.on,
    required this.onTap,
  });

  final String title;
  final String detail;
  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onTap == null && !on ? 0.5 : 1,
    child: Semantics(
      inMutuallyExclusiveGroup: true,
      checked: on,
      child: ZxRow(
        leading: ZxRadio(value: on),
        title: title,
        detail: detail,
        onTap: onTap,
      ),
    ),
  );
}

/// The formats as cards, two in a row: the name and what it is for.
class _Formats extends StatelessWidget {
  const _Formats({required this.value, required this.onChanged});

  final ExportFormat value;
  final ValueChanged<ExportFormat> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<(ExportFormat, String, String)> formats =
        <(ExportFormat, String, String)>[
          (ExportFormat.csv, 'CSV', l10n.transferCsvDetail),
          (ExportFormat.excel, 'Excel', l10n.transferExcelDetail),
          (ExportFormat.json, 'JSON', l10n.transferJsonDetail),
          (ExportFormat.backup, l10n.transferBackup, l10n.transferBackupDetail),
          (ExportFormat.pdf, 'PDF', l10n.transferPdfDetail),
        ];
    return Semantics(
      role: SemanticsRole.radioGroup,
      label: l10n.transferFormat,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          // One in a row with large text: the words stay whole.
          final double width = isLargeText(context) && box.maxWidth < 600
              ? box.maxWidth
              : (box.maxWidth - space2) / 2;
          return Wrap(
            spacing: space2,
            runSpacing: space2,
            children: <Widget>[
              for (final (ExportFormat f, String name, String detail)
                  in formats)
                SizedBox(
                  width: width,
                  child: _FormatCard(
                    name: name,
                    detail: detail,
                    on: f == value,
                    onTap: () => onChanged(f),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _FormatCard extends StatelessWidget {
  const _FormatCard({
    required this.name,
    required this.detail,
    required this.on,
    required this.onTap,
  });

  final String name;
  final String detail;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Tappable(
      onTap: onTap,
      selected: on,
      semanticLabel: '$name, $detail',
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => AnimatedContainer(
        duration: motion(context, motionFast),
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.all(space3),
        decoration: ShapeDecoration(
          color: on
              ? c.primaryFill.withValues(alpha: 0.12)
              : state.hovered
              ? c.ink.withValues(alpha: 0.03)
              : c.raised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
            side: BorderSide(
              color: on ? c.primaryFill : c.line,
              width: on ? 2 : zx.edgeWidth,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(name, style: zx.text.row.copyWith(color: c.ink)),
            const SizedBox(height: 2),
            Text(detail, style: zx.text.rowDetail.copyWith(color: c.inkMuted)),
          ],
        ),
      ),
    );
  }
}

/// The box that picks a file, and where files are dropped.
class _DropBox extends StatelessWidget {
  const _DropBox({
    required this.title,
    required this.detail,
    required this.over,
    required this.onTap,
  });

  final String title;
  final String? detail;
  final bool over;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Tappable(
      onTap: onTap,
      semanticLabel: title,
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusLg),
      builder: (BuildContext context, TapState state) => Container(
        height: 200,
        padding: const EdgeInsets.all(space4),
        decoration: ShapeDecoration(
          color: over
              ? c.lockSoft
              : state.hovered
              ? c.ink.withValues(alpha: 0.03)
              : c.raised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusLg),
            side: BorderSide(
              color: over ? zx.accent.fill : c.line,
              width: over ? 2 : zx.edgeWidth,
            ),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const ZxIconTile(ZxIcons.upload, tone: ZxTileTone.brand),
            const SizedBox(height: space3),
            Text(
              title,
              textAlign: TextAlign.center,
              style: zx.text.heading.copyWith(color: c.ink),
            ),
            if (detail != null) ...<Widget>[
              const SizedBox(height: space1),
              Text(
                detail!,
                textAlign: TextAlign.center,
                style: zx.text.rowDetail.copyWith(color: c.inkMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// What an import did, with the way to History.
class _Summary extends StatelessWidget {
  const _Summary({required this.summary, required this.onOpen});

  final ImportSummary summary;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    return ZxCard(
      child: Row(
        children: <Widget>[
          const ZxIconTile(ZxIcons.okcircle, tone: ZxTileTone.brand),
          const SizedBox(width: space3),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.transferAdded(summary.added),
                    style: zx.text.row.copyWith(color: c.ink),
                  ),
                  Text(
                    l10n.transferSkipped(summary.skipped),
                    style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: space2),
          ZxButton(label: l10n.transferOpenHistory, onPressed: onOpen),
        ],
      ),
    );
  }
}

/// A line under the main button.
class _Foot extends StatelessWidget {
  const _Foot(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: space4),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: zx.text.rowDetail.copyWith(color: zx.colors.inkMuted),
      ),
    );
  }
}
