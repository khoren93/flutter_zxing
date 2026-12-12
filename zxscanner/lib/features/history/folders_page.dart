import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/routes.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../settings/lock.dart';
import 'history_sheets.dart';
import 'history_state.dart';

/// The folders and tags of History (board ZxsHistoryFolders): a folder or
/// a tag opens History with only its codes; a long press renames or
/// deletes it.
class FoldersPage extends ConsumerWidget {
  const FoldersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final List<FolderCount> folders =
        ref.watch(folderCountsProvider).value ?? const <FolderCount>[];
    final List<TagCount> tags =
        ref.watch(tagCountsProvider).value ?? const <TagCount>[];
    final double side = pageSide(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(side - 4, 14, side - 4, 12),
              child: Row(
                children: <Widget>[
                  ZxIconButton(
                    icon: ZxIcons.back,
                    tooltip: l10n.back,
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: space3),
                  Expanded(
                    child: Semantics(
                      container: true,
                      header: true,
                      child: Text(
                        l10n.historyFoldersAndTags,
                        style: zx.text.title.copyWith(color: c.ink),
                      ),
                    ),
                  ),
                  ZxIconButton(
                    icon: ZxIcons.plus,
                    tooltip: l10n.historyNewFolder,
                    onPressed: () => unawaited(_newFolder(context, ref)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  side,
                  space2,
                  side,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                children: <Widget>[
                  SheetLabel(l10n.historyFolders),
                  ZxGroup(
                    children: <Widget>[
                      for (final FolderCount f in folders)
                        _FolderRow(
                          folder: f,
                          onTap: () => _show(
                            context,
                            ref,
                            (HistoryQuery q) =>
                                q.copyWith(folderId: () => f.folder.id),
                          ),
                          onMenu: () => unawaited(_folderMenu(context, ref, f)),
                        ),
                      ZxRow(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: c.line, width: 1.5),
                          ),
                          child: Center(
                            child: ScannerIcon(ZxIcons.plus, color: c.lockInk),
                          ),
                        ),
                        title: l10n.historyNewFolder,
                        onTap: () => unawaited(_newFolder(context, ref)),
                      ),
                    ],
                  ),
                  const SizedBox(height: space5),
                  SheetLabel(l10n.historyTags),
                  if (tags.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: space1),
                      child: Text(
                        l10n.historyNoTags,
                        style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                      ),
                    )
                  else
                    Wrap(
                      spacing: space2,
                      runSpacing: space2,
                      children: <Widget>[
                        for (final TagCount t in tags)
                          _TagCountChip(
                            tag: t,
                            onTap: () => _show(
                              context,
                              ref,
                              (HistoryQuery q) =>
                                  q.copyWith(tagId: () => t.tag.id),
                            ),
                            onMenu: () => unawaited(_tagMenu(context, ref, t)),
                          ),
                      ],
                    ),
                  const SizedBox(height: space5),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: c.raised,
                      borderRadius: BorderRadius.circular(radiusMd),
                      border: Border.all(color: c.line, width: zx.edgeWidth),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        ScannerIcon(ZxIcons.info, size: 18, color: c.inkMuted),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.historyFoldersNote,
                            style: zx.text.rowDetail.copyWith(
                              color: c.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Shows History with [change] made to what it shows.
  void _show(
    BuildContext context,
    WidgetRef ref,
    HistoryQuery Function(HistoryQuery query) change,
  ) {
    ref.read(historyQueryProvider.notifier).update(change);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppSection.history.path);
    }
  }
}

Future<void> _newFolder(BuildContext context, WidgetRef ref) async {
  final AppLocalizations l10n = context.l10n;
  final HistoryRepository history = ref.read(historyProvider);
  final String? name = await askName(
    context,
    title: l10n.historyNewFolder,
    confirm: l10n.historyCreate,
  );
  if (name != null) {
    await history.addFolder(name);
  }
}

Future<void> _folderMenu(
  BuildContext context,
  WidgetRef ref,
  FolderCount f,
) async {
  final AppLocalizations l10n = context.l10n;
  final HistoryRepository history = ref.read(historyProvider);
  await showMenuSheet(
    context,
    title: f.folder.name,
    actions: <MenuAction>[
      // A saved batch opens as one: counts, export, the check-in list.
      if (f.folder.batch)
        MenuAction(
          ZxIcons.list,
          l10n.historyOpenBatch,
          () => unawaited(
            context.push(batchPath(f.folder.id, fromHistory: true)),
          ),
        ),
      MenuAction(ZxIcons.text, l10n.historyRename, () async {
        final String? name = await askName(
          context,
          title: l10n.historyRename,
          confirm: l10n.historySave,
          initial: f.folder.name,
        );
        if (name != null) {
          await history.renameFolder(f.folder.id, name);
        }
      }),
      MenuAction(ZxIcons.trash, l10n.historyDelete, () async {
        // Read now: the page may be gone once the folder is deleted.
        final HistoryQueryNotifier query = ref.read(
          historyQueryProvider.notifier,
        );
        await history.deleteFolder(f.folder.id);
        query.update(
          (HistoryQuery q) =>
              q.folderId == f.folder.id ? q.copyWith(folderId: () => null) : q,
        );
        if (context.mounted) {
          showHistorySnack(context, l10n.historyDeleteFolderDetail);
        }
      }, danger: true),
    ],
  );
}

Future<void> _tagMenu(BuildContext context, WidgetRef ref, TagCount t) async {
  final AppLocalizations l10n = context.l10n;
  final HistoryRepository history = ref.read(historyProvider);
  await showMenuSheet(
    context,
    title: '#${t.tag.name}',
    actions: <MenuAction>[
      MenuAction(ZxIcons.text, l10n.historyRename, () async {
        final String? name = await askName(
          context,
          title: l10n.historyRename,
          confirm: l10n.historySave,
          initial: t.tag.name,
        );
        if (name != null) {
          await history.renameTag(t.tag.id, name);
        }
      }),
      MenuAction(ZxIcons.trash, l10n.historyDelete, () async {
        final HistoryQueryNotifier query = ref.read(
          historyQueryProvider.notifier,
        );
        await history.deleteTag(t.tag.id);
        query.update(
          (HistoryQuery q) =>
              q.tagId == t.tag.id ? q.copyWith(tagId: () => null) : q,
        );
        if (context.mounted) {
          showHistorySnack(context, l10n.historyDeleteTagDetail);
        }
      }, danger: true),
    ],
  );
}

class _FolderRow extends StatelessWidget {
  const _FolderRow({
    required this.folder,
    required this.onTap,
    required this.onMenu,
  });

  final FolderCount folder;
  final VoidCallback onTap;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    // The long press is the row's own, so screen readers offer it there.
    return GestureDetector(
      onSecondaryTap: onMenu,
      excludeFromSemantics: true,
      child: ZxRow(
        leading: FolderIcon(folder.folder),
        title: folder.folder.name,
        semanticLabel:
            '${folder.folder.name}, ${context.l10n.historyCodeCount(folder.codes)}',
        trailing: Text(
          '${folder.codes}',
          style: zx.text.row.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: zx.colors.inkMuted,
          ),
        ),
        chevron: true,
        onTap: onTap,
        onLongPress: onMenu,
      ),
    );
  }
}

class _TagCountChip extends StatelessWidget {
  const _TagCountChip({
    required this.tag,
    required this.onTap,
    required this.onMenu,
  });

  final TagCount tag;
  final VoidCallback onTap;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onSecondaryTap: onMenu,
    excludeFromSemantics: true,
    child: ZxChip(
      label: '#${tag.tag.name}',
      count: tag.codes,
      selected: false,
      onTap: onTap,
      onLongPress: onMenu,
    ),
  );
}

/// The folders in the side bar of a wide window (board ZxsHistoryDesktop):
/// a folder shows History with only its codes; the folder shown is marked.
class HistorySideFolders extends ConsumerWidget {
  const HistorySideFolders({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Folder names and counts are History too.
    if (ref.watch(historyLockedProvider)) {
      return const SizedBox.shrink();
    }
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final List<FolderCount> folders =
        ref.watch(folderCountsProvider).value ?? const <FolderCount>[];
    final String? current = ref.watch(
      historyQueryProvider.select((HistoryQuery q) => q.folderId),
    );
    if (folders.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 6),
          child: Semantics(
            container: true,
            header: true,
            child: Text(
              l10n.historyFolders.toUpperCase(),
              style: zx.text.caption.copyWith(color: c.inkMuted),
            ),
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: <Widget>[
              for (final FolderCount f in folders)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: _SideFolder(
                    folder: f,
                    current: f.folder.id == current,
                    onTap: () {
                      ref
                          .read(historyQueryProvider.notifier)
                          .update(
                            (HistoryQuery q) => q.copyWith(
                              folderId: () =>
                                  f.folder.id == current ? null : f.folder.id,
                            ),
                          );
                      context.go(AppSection.history.path);
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SideFolder extends StatelessWidget {
  const _SideFolder({
    required this.folder,
    required this.current,
    required this.onTap,
  });

  final FolderCount folder;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final Color ink = current ? c.lockInk : c.ink;
    return Tappable(
      onTap: onTap,
      selected: current,
      semanticLabel:
          '${folder.folder.name}, ${context.l10n.historyCodeCount(folder.codes)}',
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => AnimatedContainer(
        duration: motion(context, motionFast),
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: ShapeDecoration(
          color: current
              ? c.lockSoft
              : (state.hovered ? c.ink.withValues(alpha: 0.04) : null),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
            side: current && zx.highContrast
                ? BorderSide(color: c.lockInk, width: 2)
                : BorderSide.none,
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.symmetric(horizontal: 7),
              decoration: BoxDecoration(
                color: folderColor(folder.folder),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                folder.folder.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: zx.text.row.copyWith(color: ink),
              ),
            ),
            Text(
              '${folder.codes}',
              style: zx.text.mono.copyWith(color: c.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
