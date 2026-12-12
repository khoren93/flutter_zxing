import 'dart:async';

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon, ScannerIconData;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/routes.dart';
import '../../app/shell.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../data/scanned.dart' show rowTitle;
import '../../ui/controls.dart';
import '../../ui/fields.dart';
import '../../ui/icons.dart';
import '../../ui/large_content.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../transfer/transfer_page.dart' show ExportScope;
import 'filters_sheet.dart';
import 'history_empty.dart';
import 'history_feed.dart';
import 'history_row.dart';
import 'history_sheets.dart';
import 'history_state.dart';
import 'history_table.dart';
import 'note_sheet.dart';

/// Scanned and created codes (boards ZxsHistoryList … ZxsHistoryDesktop):
/// a list by day on a phone, a table in a wide window. Search, chips and
/// filters narrow it; codes are selected to move, tag or delete them.
class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => HistoryPageState();
}

/// The state of [HistoryPage]; public for the table, which shares its
/// selection and actions.
class HistoryPageState extends ConsumerState<HistoryPage> {
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode(debugLabel: 'History search');
  final ScrollController _scroll = ScrollController();
  final OverlayPortalController _bar = OverlayPortalController();
  Timer? _typing;
  HistoryFeed? _feed;
  Future<Map<String, int>>? _kindCounts;
  HistoryFilter? _kindCountsOf;

  /// The ids of the entries selected.
  final Set<String> selected = <String>{};

  /// Whether the phone list is selecting: check marks and the action bar.
  bool selecting = false;

  /// Where a Shift-click range starts in the table.
  int? anchor;

  /// The search field's text, shared with the table.
  TextEditingController get searchController => _search;

  /// The search field's focus, shared with the table.
  FocusNode get searchFocus => _searchFocus;

  /// The list's scroll position, shared with the table.
  ScrollController get scrollController => _scroll;

  /// The feed shown now.
  @visibleForTesting
  HistoryFeed? get feed => _feed;

  @override
  void initState() {
    super.initState();
    _search.text = ref.read(historyQueryProvider).text;
    _searchFocus.addListener(() => setState(() {}));
    HardwareKeyboard.instance.addHandler(_key);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    _typing?.cancel();
    _feed?.dispose();
    _search.dispose();
    _searchFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// The feed of [filter], made again when the filter changes.
  HistoryFeed _feedOf(HistoryFilter filter) {
    final HistoryFeed? feed = _feed;
    if (feed != null && feed.filter == filter) {
      return feed;
    }
    feed?.dispose();
    selected.clear();
    anchor = null;
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
    return _feed = HistoryFeed(ref.read(historyProvider), filter);
  }

  /// Searches for [text] after a short pause.
  void typed(String text) {
    _typing?.cancel();
    // A short pause so each key does not run a search.
    _typing = Timer(const Duration(milliseconds: 150), () {
      ref
          .read(historyQueryProvider.notifier)
          .update((HistoryQuery q) => q.copyWith(text: text));
    });
  }

  void _cancelSearch() {
    _typing?.cancel();
    _search.clear();
    _searchFocus.unfocus();
    ref
        .read(historyQueryProvider.notifier)
        .update((HistoryQuery q) => q.copyWith(text: ''));
  }

  /// Clears the search and every filter.
  void clearAll() {
    _typing?.cancel();
    _search.clear();
    ref.read(historyQueryProvider.notifier).clear();
  }

  // -------------------------------------------------------------------------
  // Keyboard: ⌘F (Ctrl+F) searches, Esc ends a selection, Delete deletes it.

  bool _key(KeyEvent event) {
    if (event is! KeyDownEvent ||
        !mounted ||
        !TickerMode.valuesOf(context).enabled ||
        !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return false;
    }
    final HardwareKeyboard keys = HardwareKeyboard.instance;
    final bool command = keys.isMetaPressed || keys.isControlPressed;
    final bool typing =
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<EditableText>() !=
        null;
    if (command && event.logicalKey == LogicalKeyboardKey.keyF) {
      _searchFocus.requestFocus();
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape &&
        (selected.isNotEmpty || selecting)) {
      endSelection();
      return true;
    }
    if (!typing &&
        selected.isNotEmpty &&
        (event.logicalKey == LogicalKeyboardKey.delete ||
            event.logicalKey == LogicalKeyboardKey.backspace)) {
      unawaited(deleteSelected());
      return true;
    }
    if (!typing && command && event.logicalKey == LogicalKeyboardKey.keyA) {
      unawaited(selectAll());
      return true;
    }
    return false;
  }

  // -------------------------------------------------------------------------
  // Selection and actions.

  /// Turns the selection of [id] on or off.
  void toggle(String id) => setState(() {
    if (!selected.remove(id)) {
      selected.add(id);
    }
  });

  /// Selects the entries from [anchor] to [index] of the table.
  void selectRange(int index) {
    final HistoryFeed? feed = _feed;
    final int from = anchor ?? index;
    if (feed == null) {
      return;
    }
    setState(() {
      for (
        int i = from < index ? from : index;
        i <= (from < index ? index : from);
        i++
      ) {
        if (feed.peek(i) case final HistoryEntry e) {
          selected.add(e.id);
        }
      }
    });
  }

  /// Selects every entry shown.
  Future<void> selectAll() async {
    final HistoryFeed? feed = _feed;
    if (feed == null) {
      return;
    }
    final List<String> ids = await ref
        .read(historyProvider)
        .entryIds(feed.filter);
    if (mounted) {
      setState(() => selected.addAll(ids));
    }
  }

  /// Starts selecting on a phone, with [id] selected.
  void startSelection([String? id]) {
    setState(() {
      selecting = true;
      if (id != null) {
        selected.add(id);
      }
    });
    _bar.show();
  }

  /// Ends selecting and clears the selection.
  void endSelection() {
    setState(() {
      selecting = false;
      selected.clear();
      anchor = null;
    });
    _bar.hide();
  }

  /// Deletes the selected codes, with Undo.
  Future<void> deleteSelected() async {
    final List<String> ids = selected.toList();
    endSelection();
    await deleteWithUndo(context, ref, ids);
  }

  Future<void> _moveSelected() async {
    await moveCodes(context, ref, selected.toList());
    if (mounted) {
      endSelection();
    }
  }

  Future<void> _tagSelected() async {
    await tagCodes(context, ref, selected.toList());
    if (mounted) {
      endSelection();
    }
  }

  /// Opens Export with the selected codes chosen.
  void _export() {
    final List<String> ids = selected.toList();
    endSelection();
    unawaited(
      context.push(
        historyTransferPath(scope: ExportScope.selected.name),
        extra: ids,
      ),
    );
  }

  /// The actions on the selected codes: export, move, tag, delete.
  List<MenuAction> selectionActions(AppLocalizations l10n) => <MenuAction>[
    MenuAction(ZxIcons.download, l10n.historyExport, _export),
    MenuAction(
      ZxIcons.folder,
      l10n.historyMove,
      () => unawaited(_moveSelected()),
    ),
    MenuAction(ZxIcons.tag, l10n.historyTag, () => unawaited(_tagSelected())),
    MenuAction(
      ZxIcons.trash,
      l10n.historyDelete,
      () => unawaited(deleteSelected()),
      danger: true,
    ),
  ];

  /// Opens the code of [entry], or the page of a saved batch.
  void open(HistoryEntry entry) => unawaited(
    context.push(switch (entry.batch) {
      final BatchSummary b => batchPath(b.folderId, fromHistory: true),
      null => resultPath(entry.id, fromHistory: true),
    }),
  );

  /// Marks [entry] a favourite, or not, with its repeats.
  Future<void> toggleFavourite(HistoryEntry entry) async {
    final HistoryRepository history = ref.read(historyProvider);
    await history.setFavourite(
      await history.withRepeats(<String>[entry.id]),
      !entry.favourite,
    );
  }

  /// Deletes [entry] with its repeats, with Undo.
  Future<void> delete(HistoryEntry entry) =>
      deleteWithUndo(context, ref, <String>[entry.id], title: _title(entry));

  String _title(HistoryEntry e) => switch (e.batch) {
    final BatchSummary b => b.name,
    null =>
      e.code.title.isEmpty ? formatLabel(e.code.format) : rowTitle(e.code),
  };

  /// The actions of one entry, for a long press or a right click.
  Future<void> showEntryMenu(HistoryEntry entry) {
    final AppLocalizations l10n = context.l10n;
    if (entry.batch case final BatchSummary batch) {
      return _showBatchMenu(entry, batch);
    }
    return showMenuSheet(
      context,
      title: _title(entry),
      actions: <MenuAction>[
        MenuAction(
          ZxIcons.note,
          l10n.historyNoteTitle,
          () => unawaited(showCodeNoteSheet(context, entry.id)),
        ),
        MenuAction(
          entry.favourite ? ZxIcons.star : ZxIcons.starFilled,
          entry.favourite
              ? l10n.historyRemoveFavourite
              : l10n.historyAddFavourite,
          () => unawaited(toggleFavourite(entry)),
        ),
        MenuAction(ZxIcons.folder, l10n.historyMove, () {
          unawaited(moveCodes(context, ref, <String>[entry.id]));
        }),
        MenuAction(ZxIcons.tag, l10n.historyTag, () {
          unawaited(tagCodes(context, ref, <String>[entry.id]));
        }),
        if (!isWideLayout(context))
          MenuAction(
            ZxIcons.check,
            l10n.historySelect,
            () => startSelection(entry.id),
          ),
        MenuAction(
          ZxIcons.trash,
          l10n.historyDelete,
          () => unawaited(delete(entry)),
          danger: true,
        ),
      ],
    );
  }

  /// The actions of a saved batch: export, rename, select, delete.
  Future<void> _showBatchMenu(HistoryEntry entry, BatchSummary batch) {
    final AppLocalizations l10n = context.l10n;
    return showMenuSheet(
      context,
      title: batch.name,
      actions: <MenuAction>[
        MenuAction(
          ZxIcons.download,
          l10n.historyExport,
          () => unawaited(
            context.push(historyTransferPath(folder: batch.folderId)),
          ),
        ),
        MenuAction(ZxIcons.text, l10n.historyRename, () async {
          final HistoryRepository history = ref.read(historyProvider);
          final String? name = await askName(
            context,
            title: l10n.historyRename,
            confirm: l10n.historySave,
            initial: batch.name,
          );
          if (name != null) {
            await history.renameFolder(batch.folderId, name);
          }
        }),
        if (!isWideLayout(context))
          MenuAction(
            ZxIcons.check,
            l10n.historySelect,
            () => startSelection(entry.id),
          ),
        MenuAction(
          ZxIcons.trash,
          l10n.historyDelete,
          () => unawaited(delete(entry)),
          danger: true,
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Building.

  @override
  Widget build(BuildContext context) {
    final HistoryQuery query = ref.watch(historyQueryProvider);
    // The search field follows a query changed elsewhere: Clear the
    // filters, a folder in the side bar.
    if (query.text != _search.text && !(_typing?.isActive ?? false)) {
      _search.text = query.text;
    }
    final DateTime now = DateTime.now();
    final HistoryFeed feed = _feedOf(query.filter(now));
    final bool wide = isWideLayout(context);
    if (wide && selecting) {
      // A window made wide while selecting: the table shows the selection
      // its own way.
      selecting = false;
      _bar.hide();
    }
    final Widget page = wide
        ? HistoryTable(page: this, feed: feed, query: query, now: now)
        : _phone(context, feed, query, now);
    return PopScope(
      canPop: !selecting,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          endSelection();
        }
      },
      child: OverlayPortal(
        controller: _bar,
        overlayLocation: OverlayChildLocation.rootOverlay,
        overlayChildBuilder: (BuildContext context) => _SelectionBar(
          actions: selectionActions(context.l10n),
          enabled: selected.isNotEmpty,
        ),
        child: page,
      ),
    );
  }

  Widget _phone(
    BuildContext context,
    HistoryFeed feed,
    HistoryQuery query,
    DateTime now,
  ) {
    final bool searching = _searchFocus.hasFocus || query.searching;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: feed,
          builder: (BuildContext context, Widget? _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: selecting
                    ? _selectHeader(context)
                    : searching
                    ? _searchHeader(context, query)
                    : _header(context, query),
              ),
              Expanded(child: _list(context, feed, query, now)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, HistoryQuery query) {
    final ZxTheme zx = ZxTheme.of(context);
    final AppLocalizations l10n = context.l10n;
    final Widget title = Semantics(
      container: true,
      header: true,
      child: Text(
        l10n.sectionHistory,
        style: zx.text.largeTitle.copyWith(color: zx.colors.ink),
      ),
    );
    final List<Widget> actions = <Widget>[
      if ((_feed?.count ?? 0) > 0)
        HistoryTextButton(label: l10n.historySelect, onPressed: startSelection),
      for (final Widget action in sectionActions(context)) ...<Widget>[
        const SizedBox(width: space1),
        action,
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // With large text the actions go above the title, as when
        // selecting: beside them it was squeezed to a letter a line.
        if (isLargeText(context)) ...<Widget>[
          Row(mainAxisAlignment: MainAxisAlignment.end, children: actions),
          title,
        ] else
          Row(
            children: <Widget>[
              Expanded(child: title),
              ...actions,
            ],
          ),
        const SizedBox(height: space3),
        ZxSearchField(
          hint: l10n.historySearchHint,
          clearLabel: l10n.historyClearSearch,
          controller: _search,
          focusNode: _searchFocus,
          onChanged: typed,
        ),
        const SizedBox(height: space3),
        HistoryChips(
          query: query,
          trailing: FiltersButton(count: query.filterCount),
        ),
      ],
    );
  }

  Widget _searchHeader(BuildContext context, HistoryQuery query) {
    final AppLocalizations l10n = context.l10n;
    final HistoryFilter all = query
        .copyWith(kinds: const <String>{})
        .filter(DateTime.now());
    if (_kindCountsOf != all) {
      _kindCountsOf = all;
      _kindCounts = all.words.isEmpty
          ? null
          : ref.read(historyProvider).kindCounts(all);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: ZxSearchField(
                hint: l10n.historySearchHint,
                clearLabel: l10n.historyClearSearch,
                controller: _search,
                focusNode: _searchFocus,
                onChanged: typed,
              ),
            ),
            const SizedBox(width: space1),
            HistoryTextButton(
              label: l10n.historyCancel,
              onPressed: _cancelSearch,
            ),
          ],
        ),
        const SizedBox(height: space3),
        FutureBuilder<Map<String, int>>(
          future: _kindCounts,
          builder:
              (BuildContext context, AsyncSnapshot<Map<String, int>> snap) {
                final Map<String, int> counts =
                    snap.data ?? const <String, int>{};
                return _ChipStrip(
                  children: <Widget>[
                    ZxChip(
                      label: l10n.historyAll,
                      count: counts.isEmpty
                          ? null
                          : counts.values.fold<int>(0, (int a, int b) => a + b),
                      selected: query.kinds.isEmpty,
                      onTap: () => ref
                          .read(historyQueryProvider.notifier)
                          .update(
                            (HistoryQuery q) =>
                                q.copyWith(kinds: const <String>{}),
                          ),
                    ),
                    for (final MapEntry<String, int> k in counts.entries)
                      ZxChip(
                        label: kindLabel(context, k.key),
                        count: k.value,
                        selected: query.kinds.contains(k.key),
                        onTap: () => ref
                            .read(historyQueryProvider.notifier)
                            .update((HistoryQuery q) => q.toggleKind(k.key)),
                      ),
                  ],
                );
              },
        ),
      ],
    );
  }

  Widget _selectHeader(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final AppLocalizations l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            HistoryTextButton(
              label: l10n.historySelectAll,
              onPressed: () => unawaited(selectAll()),
            ),
            const Spacer(),
            HistoryTextButton(label: l10n.historyDone, onPressed: endSelection),
          ],
        ),
        const SizedBox(height: space1),
        Semantics(
          container: true,
          header: true,
          liveRegion: true,
          child: Text(
            l10n.historySelected(selected.length),
            style: zx.text.largeTitle.copyWith(
              fontSize: 28,
              height: 34 / 28,
              color: zx.colors.ink,
            ),
          ),
        ),
      ],
    );
  }

  Widget _list(
    BuildContext context,
    HistoryFeed feed,
    HistoryQuery query,
    DateTime now,
  ) {
    final int? count = feed.count;
    if (count == null) {
      return const SizedBox.shrink();
    }
    if (count == 0) {
      return HistoryEmpty(query: query, onClear: clearAll);
    }
    final List<String> words = query.filter(now).words;
    // Results of a search are by relevance to the words, not by day: each
    // row says its day instead.
    final bool byDay = !query.searching;
    final double bottom = MediaQuery.paddingOf(context).bottom + space4;
    return Scrollbar(
      controller: _scroll,
      child: ListView.builder(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(8, 0, 8, bottom),
        itemCount: count,
        itemBuilder: (BuildContext context, int index) {
          final HistoryEntry? entry = feed.entryAt(index);
          if (entry == null) {
            return const SizedBox(height: 68);
          }
          final DateTime day = dayOf(entry.code.createdAt);
          final HistoryEntry? before = index == 0 ? null : feed.peek(index - 1);
          final bool heading =
              byDay &&
              (index == 0 ||
                  (before != null && dayOf(before.code.createdAt) != day));
          final AppLocalizations l10n = context.l10n;
          final Widget row = HistoryRow(
            entry: entry,
            words: words,
            when: byDay
                ? timeOfDay(context, entry.code.createdAt)
                : shortWhen(context, entry.code.createdAt, now),
            selected: selecting ? selected.contains(entry.id) : null,
            onTap: selecting ? () => toggle(entry.id) : () => open(entry),
            onLongPress: selecting
                ? null
                : () => unawaited(showEntryMenu(entry)),
            customActions: selecting
                ? const <CustomSemanticsAction, VoidCallback>{}
                : entry.batch != null
                ? <CustomSemanticsAction, VoidCallback>{
                    CustomSemanticsAction(label: l10n.historyDelete): () =>
                        unawaited(delete(entry)),
                  }
                : <CustomSemanticsAction, VoidCallback>{
                    CustomSemanticsAction(label: l10n.historyDelete): () =>
                        unawaited(delete(entry)),
                    CustomSemanticsAction(
                      label: entry.favourite
                          ? l10n.historyRemoveFavourite
                          : l10n.historyAddFavourite,
                    ): () =>
                        unawaited(toggleFavourite(entry)),
                    CustomSemanticsAction(label: l10n.historyNoteTitle): () =>
                        unawaited(showCodeNoteSheet(context, entry.id)),
                  },
          );
          return Column(
            key: ValueKey<String>(entry.id),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (heading) DayHeading(dayLabel(context, day, now)),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: SwipeRow(
                  key: ValueKey<String>('swipe-${entry.id}'),
                  enabled: !selecting,
                  favourite: entry.favourite,
                  onDelete: () => unawaited(delete(entry)),
                  onFavourite: entry.batch != null
                      ? null
                      : () => unawaited(toggleFavourite(entry)),
                  child: row,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The chips under the search: Folders, the folder or tag shown,
/// Favourites, Links, Wi‑Fi, Products, Created; [trailing] after them.
class HistoryChips extends ConsumerWidget {
  const HistoryChips({
    required this.query,
    this.trailing,
    this.allCount,
    super.key,
  });

  final HistoryQuery query;
  final Widget? trailing;

  /// With a number, an "All" chip first: the table's.
  final int? allCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final HistoryQueryNotifier set = ref.read(historyQueryProvider.notifier);
    final List<FolderCount> folders =
        ref.watch(folderCountsProvider).value ?? const <FolderCount>[];
    final List<TagCount> tags =
        ref.watch(tagCountsProvider).value ?? const <TagCount>[];
    final String? folder = folders
        .where((FolderCount f) => f.folder.id == query.folderId)
        .map((FolderCount f) => f.folder.name)
        .firstOrNull;
    final String? tag = tags
        .where((TagCount t) => t.tag.id == query.tagId)
        .map((TagCount t) => t.tag.name)
        .firstOrNull;
    Widget kind(String label, String kind) => ZxChip(
      label: label,
      selected: query.kinds.contains(kind),
      onTap: () => set.update((HistoryQuery q) => q.toggleKind(kind)),
    );
    return Row(
      children: <Widget>[
        Expanded(
          child: _ChipStrip(
            children: <Widget>[
              if (allCount != null)
                ZxChip(
                  label: l10n.historyAll,
                  count: allCount,
                  selected: !query.narrowed,
                  onTap: set.clear,
                ),
              if (allCount == null)
                _IconChip(
                  icon: ZxIcons.folder,
                  label: l10n.historyFolders,
                  onTap: () => unawaited(context.push(historyFoldersPath)),
                ),
              if (folder != null)
                ZxChip(
                  label: folder,
                  selected: true,
                  onTap: () => set.update(
                    (HistoryQuery q) => q.copyWith(folderId: () => null),
                  ),
                ),
              if (tag != null)
                ZxChip(
                  label: '#$tag',
                  selected: true,
                  onTap: () => set.update(
                    (HistoryQuery q) => q.copyWith(tagId: () => null),
                  ),
                ),
              _IconChip(
                icon: ZxIcons.star,
                label: l10n.historyFavourites,
                selected: query.favouritesOnly,
                onTap: () => set.update(
                  (HistoryQuery q) =>
                      q.copyWith(favouritesOnly: !q.favouritesOnly),
                ),
              ),
              kind(l10n.historyLinks, 'url'),
              kind(l10n.historyWifi, 'wifi'),
              kind(l10n.historyProducts, 'product'),
              ZxChip(
                label: l10n.historyCreated,
                selected: query.source == HistorySource.created,
                onTap: () => set.update(
                  (HistoryQuery q) => q.copyWith(
                    source: q.source == HistorySource.created
                        ? HistorySource.any
                        : HistorySource.created,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: space2),
          trailing!,
        ],
      ],
    );
  }
}

/// Chips in a row that scrolls sideways, fading out at the end.
class _ChipStrip extends StatelessWidget {
  const _ChipStrip({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ShaderMask(
    shaderCallback: (Rect r) => const LinearGradient(
      colors: <Color>[Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
      stops: <double>[0, 0.88, 1],
    ).createShader(r),
    blendMode: BlendMode.dstIn,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      // Room for the focus rings.
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: space2),
            children[i],
          ],
          const SizedBox(width: space6),
        ],
      ),
    ),
  );
}

/// A chip with an icon before its label: Folders, Favourites.
class _IconChip extends StatelessWidget {
  const _IconChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final ScannerIconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final Color ink = selected ? c.raised : c.ink;
    return Tappable(
      onTap: onTap,
      toggled: selected,
      semanticLabel: label,
      excludeChildSemantics: true,
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: AnimatedContainer(
          duration: motion(context, motionFast),
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: space3),
          decoration: ShapeDecoration(
            color: selected ? c.ink : c.raised,
            shape: StadiumBorder(
              side: selected
                  ? BorderSide.none
                  : BorderSide(color: c.line, width: zx.edgeWidth),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ScannerIcon(
                selected && icon == ZxIcons.star ? ZxIcons.starFilled : icon,
                size: 16,
                color: ink,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: zx.text.label.copyWith(letterSpacing: 0, color: ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The round filters button with the number of filters on.
class FiltersButton extends ConsumerWidget {
  const FiltersButton({required this.count, super.key});

  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    return Tappable(
      onTap: () => unawaited(showHistoryFilters(context, ref)),
      semanticLabel: '${l10n.historyFilters}, ${l10n.historyFiltersOn(count)}',
      tooltip: l10n.historyFilters,
      excludeChildSemantics: true,
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: SizedBox(
          width: 38,
          height: 38,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Positioned.fill(
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: state.hovered
                        ? Color.alphaBlend(
                            c.ink.withValues(alpha: 0.05),
                            c.raised,
                          )
                        : c.raised,
                    shape: CircleBorder(
                      side: BorderSide(color: c.line, width: zx.edgeWidth),
                    ),
                  ),
                  child: Center(
                    child: ScannerIcon(ZxIcons.filter, size: 18, color: c.ink),
                  ),
                ),
              ),
              if (count > 0)
                Positioned(
                  top: -3,
                  right: -3,
                  child: Container(
                    width: 18,
                    height: 18,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.primaryFill,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$count',
                      style: zx.text.caption.copyWith(
                        fontSize: 11,
                        height: 1,
                        letterSpacing: 0,
                        color: c.onPrimaryFill,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The bar of actions on the selected codes, over the tab bar (board
/// ZxsHistorySelect).
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.actions, required this.enabled});

  final List<MenuAction> actions;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final MediaQueryData view = MediaQueryData.fromView(View.of(context));
    final double bottom = view.padding.bottom > 0
        ? view.padding.bottom
        : tabBarMargin;
    return Positioned(
      left: tabBarMargin,
      right: tabBarMargin,
      bottom: bottom,
      height: tabBarHeight,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: c.raised,
            shape: StadiumBorder(
              side: BorderSide(color: c.line, width: zx.edgeWidth),
            ),
            shadows: <BoxShadow>[
              BoxShadow(
                color: c.shadow,
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              children: <Widget>[
                for (final MenuAction a in actions)
                  Expanded(
                    child: Tappable(
                      onTap: enabled ? a.onTap : null,
                      semanticLabel: a.label,
                      excludeChildSemantics: true,
                      builder: (BuildContext context, TapState state) {
                        final Color ink = a.danger ? c.danger : c.ink;
                        return PressFade(
                          state: state,
                          child: Container(
                            decoration: ShapeDecoration(
                              color: state.hovered
                                  ? c.ink.withValues(alpha: 0.05)
                                  : null,
                              shape: const StadiumBorder(),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                ScannerIcon(a.icon, size: 22, color: ink),
                                const SizedBox(height: 2),
                                Text(
                                  a.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: zx.text.tab.copyWith(
                                    fontSize: 11,
                                    height: 14 / 11,
                                    color: ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
