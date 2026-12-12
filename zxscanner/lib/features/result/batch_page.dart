import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/routes.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../platform/capabilities.dart';
import '../../platform/system_actions.dart';
import '../../ui/buttons.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../history/history_lock.dart';
import '../history/history_sheets.dart';
import '../import/import_start.dart' show showNotice;
import '../scan/check_in.dart';
import '../scan/scan_mode.dart';
import 'result_code.dart';
import 'result_view.dart' show ResultChip;

/// One code of a batch and how many times it was scanned.
final class BatchItem {
  BatchItem(this.row);

  /// The newest scan of the code.
  final CodeRow row;

  /// How many times it was scanned into the batch.
  int count = 1;
}

/// The codes of [rows] (newest first) with repeats counted, in the order of
/// their newest scan.
List<BatchItem> batchItems(List<CodeRow> rows) {
  final Map<(String, String), BatchItem> items =
      <(String, String), BatchItem>{};
  for (final CodeRow row in rows) {
    final (String, String) key = (row.format, row.payload);
    // A one-time password keeps no text: each stays on its own.
    if (row.payload.isEmpty) {
      items[(row.id, '')] = BatchItem(row);
      continue;
    }
    final BatchItem? item = items[key];
    if (item == null) {
      items[key] = BatchItem(row);
    } else {
      item.count++;
    }
  }
  return items.values.toList();
}

/// The text of a batch for Copy all and Share all: each code once, a line
/// each.
String batchText(List<BatchItem> items) => <String>[
  for (final BatchItem i in items)
    if (i.row.payload.isNotEmpty) i.row.payload,
].join('\n');

final StreamProviderFamily<List<CodeRow>, String> _batchRowsProvider =
    StreamProvider.autoDispose.family<List<CodeRow>, String>(
      (Ref ref, String folderId) =>
          ref.watch(historyProvider).watch(HistoryFilter(folderId: folderId)),
    );

final StreamProviderFamily<FolderRow?, String> _folderProvider = StreamProvider
    .autoDispose
    .family<FolderRow?, String>(
      (Ref ref, String folderId) =>
          ref.watch(historyProvider).watchFolder(folderId),
    );

/// A batch of codes, a folder of History, as one result (board
/// ZxsResultBatch): its codes with their counts; Export, Copy all, Rename,
/// the check-in list and Share; More renames or deletes it with Undo.
class BatchPage extends ConsumerWidget {
  const BatchPage({required this.folderId, super.key});

  final String folderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final FolderRow? row = ref.watch(_folderProvider(folderId)).value;
    final String? folder = row?.name;
    final String name = folder ?? '';
    // Any folder opens here from a code's Folder row; only a saved batch
    // says so.
    final bool batch = row?.batch ?? false;
    final List<BatchItem> items = batchItems(
      ref.watch(_batchRowsProvider(folderId)).value ?? const <CodeRow>[],
    );
    final int scans = <int>[for (final BatchItem i in items) i.count]
        .fold(0, (int a, int b) => a + b);
    final SystemActions system = ref.read(systemActionsProvider);
    final bool canShare = ref.watch(capabilitiesProvider).canShare;
    final String text = batchText(items);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                space4,
                space3,
                space4,
                space2,
              ),
              child: Row(
                children: <Widget>[
                  if (Navigator.canPop(context))
                    ZxIconButton(
                      icon: ZxIcons.back,
                      tooltip: l10n.back,
                      onPressed: () => unawaited(Navigator.maybePop(context)),
                    ),
                  const Spacer(),
                  if (folder != null)
                    ZxIconButton(
                      icon: ZxIcons.more,
                      tooltip: l10n.resultMore,
                      onPressed: () => unawaited(
                        showMenuSheet(
                          context,
                          title: folder,
                          actions: <MenuAction>[
                            MenuAction(
                              ZxIcons.text,
                              l10n.historyRename,
                              () => unawaited(_rename(context, ref, folder)),
                            ),
                            MenuAction(
                              ZxIcons.trash,
                              l10n.historyDelete,
                              () => unawaited(_delete(context, ref, folder)),
                              danger: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              // One column a readable width: a phone in landscape has it in
              // the middle.
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) => ListView(
                  padding: EdgeInsets.fromLTRB(
                    readableSide(box.maxWidth, space4),
                    space2,
                    readableSide(box.maxWidth, space4),
                    space5 + MediaQuery.paddingOf(context).bottom,
                  ),
                  children: <Widget>[
                    if (batch) ...<Widget>[
                      Row(
                        children: <Widget>[
                          ScannerIcon(
                            ZxIcons.list,
                            size: 16,
                            color: c.inkMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.scanModeBatch.toUpperCase(),
                            style: zx.text.caption.copyWith(color: c.inkMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    Semantics(
                      container: true,
                      header: true,
                      child: Text(
                        name,
                        style: zx.text.largeTitle.copyWith(
                          color: c.ink,
                          fontSize: 28,
                          height: 34 / 28,
                        ),
                      ),
                    ),
                    Text(
                      '${l10n.resultCodes(items.length)} · '
                      '${l10n.resultScans(scans)}',
                      style: zx.text.hint.copyWith(color: c.inkMuted),
                    ),
                    const SizedBox(height: space4),
                    if (items.isEmpty)
                      Text(
                        l10n.resultBatchEmpty,
                        style: zx.text.body.copyWith(color: c.inkMuted),
                      )
                    else ...<Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: ZxButton(
                              label: l10n.transferExport,
                              icon: ZxIcons.download,
                              kind: ZxButtonKind.primary,
                              large: true,
                              expand: true,
                              // The export page of History, on this batch.
                              onPressed: () => unawaited(
                                context.push(
                                  historyTransferPath(folder: folderId),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: space3),
                          Expanded(
                            child: ZxButton(
                              label: l10n.importCopyAll,
                              large: true,
                              expand: true,
                              onPressed: () async {
                                await system.copy(text);
                                if (context.mounted) {
                                  showNotice(
                                    context,
                                    ScannerLocalizations.of(context).copied,
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: space3),
                      Wrap(
                        spacing: space2,
                        runSpacing: space2,
                        children: <Widget>[
                          if (folder != null)
                            ResultChip(
                              label: l10n.historyRename,
                              icon: ZxIcons.text,
                              onTap: () =>
                                  unawaited(_rename(context, ref, folder)),
                            ),
                          ResultChip(
                            label: l10n.checkInUseList,
                            icon: ZxIcons.list,
                            // The camera checks guests in against this batch.
                            onTap: () {
                              ref
                                  .read(checkInListProvider.notifier)
                                  .choose(folderId);
                              ref
                                  .read(scanModeProvider.notifier)
                                  .choose(ScanMode.checkIn);
                              context.go(AppSection.scan.path);
                            },
                          ),
                          if (canShare)
                            ResultChip(
                              label: l10n.resultShare,
                              icon: ZxIcons.share,
                              onTap: () => unawaited(system.share(text)),
                            ),
                        ],
                      ),
                      const SizedBox(height: space4),
                      ZxGroup(
                        children: <Widget>[
                          for (final BatchItem item in items) _BatchRow(item),
                        ],
                      ),
                      const SizedBox(height: space3),
                      Text(
                        l10n.resultBatchFoot,
                        textAlign: TextAlign.center,
                        style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, String name) async {
    final AppLocalizations l10n = context.l10n;
    final HistoryRepository history = ref.read(historyProvider);
    final String? renamed = await askName(
      context,
      title: l10n.historyRename,
      confirm: l10n.historySave,
      initial: name,
    );
    if (renamed != null) {
      await history.renameFolder(folderId, renamed);
    }
  }

  /// Deletes the batch and its codes, goes back and offers Undo, as
  /// History does.
  Future<void> _delete(BuildContext context, WidgetRef ref, String name) async {
    final AppLocalizations l10n = context.l10n;
    final HistoryRepository history = ref.read(historyProvider);
    final List<String> ids = await history.deleteBatch(folderId);
    if (!context.mounted) {
      return;
    }
    showHistorySnack(
      context,
      l10n.historyDeleted(name),
      action: l10n.historyUndo,
      onAction: () => unawaited(history.restoreBatch(folderId, ids)),
    );
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      context.go(AppSection.history.path);
    }
  }
}

class _BatchRow extends StatelessWidget {
  const _BatchRow(this.item);

  final BatchItem item;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final CodeRow row = item.row;
    final ResultCode code = ResultCode.stored(row);
    final BarcodeFormat format = code.barcode.format;
    final String kind = ScannerLocalizations.of(context).kindOf(code.content);
    final String title = row.title.isNotEmpty ? row.title : row.payload;
    return Tappable(
      onTap: () => unawaited(
        context.push(
          resultPath(row.id, fromHistory: HistoryLockGate.covers(context)),
        ),
      ),
      semanticLabel: '$title, $kind, ${item.count}',
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => Container(
        constraints: const BoxConstraints(minHeight: 52),
        color: state.hovered || state.pressed
            ? c.ink.withValues(alpha: state.pressed ? 0.06 : 0.03)
            : null,
        padding: const EdgeInsets.fromLTRB(space4, 6, space3, 6),
        child: Row(
          children: <Widget>[
            ScannerIcon(
              format.isLinear ? ZxIcons.barcode : ZxIcons.qr,
              size: 22,
              color: c.inkMuted,
            ),
            const SizedBox(width: space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: zx.text.row.copyWith(color: c.ink),
                  ),
                  Text(
                    format == BarcodeFormat.unknown
                        ? kind
                        : '$kind · ${format.displayName}',
                    style: zx.text.mono.copyWith(
                      letterSpacing: 0,
                      color: c.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: space2),
            Container(
              constraints: const BoxConstraints(minWidth: 26),
              height: 26,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.lockSoft,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(
                '${item.count}',
                style: zx.text.label.copyWith(color: c.lockInk),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
