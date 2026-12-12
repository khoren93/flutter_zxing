import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/routes.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/scanned.dart' show rowTitle;
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/fields.dart';
import '../../ui/icons.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'filters_sheet.dart';
import 'history_empty.dart';
import 'history_feed.dart';
import 'history_page.dart';
import 'history_row.dart';
import 'history_sheets.dart';
import 'history_state.dart';

/// History as a table in a wide window (board ZxsHistoryDesktop): a click
/// opens a code, ⌘ or Ctrl click selects one more, Shift click a range;
/// the bar above the table acts on the selection.
class HistoryTable extends ConsumerWidget {
  const HistoryTable({
    required this.page,
    required this.feed,
    required this.query,
    required this.now,
    super.key,
  });

  final HistoryPageState page;
  final HistoryFeed feed;
  final HistoryQuery query;
  final DateTime now;

  static const List<int> _flex = <int>[5, 2, 2, 2];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final bool apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final int filters = query.filterCount;
    // A phone in landscape: the same table under a smaller top.
    final bool short = isShortLayout(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: feed,
          builder: (BuildContext context, Widget? _) => Padding(
            padding: EdgeInsets.fromLTRB(
              short ? 20 : 32,
              short ? 12 : 28,
              short ? 20 : 32,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints box) => Row(
                    children: <Widget>[
                      Expanded(
                        child: Semantics(
                          container: true,
                          header: true,
                          child: Text(
                            l10n.sectionHistory,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: zx.text.largeTitle.copyWith(
                              fontSize: short ? 24 : 28,
                              color: c.ink,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        // Narrower in a narrow window, as a phone in
                        // landscape, so the buttons keep their room.
                        width: (box.maxWidth - 440).clamp(160, 300).toDouble(),
                        child: ZxSearchField(
                          hint: l10n.historySearchHint,
                          clearLabel: l10n.historyClearSearch,
                          controller: page.searchController,
                          focusNode: page.searchFocus,
                          onChanged: page.typed,
                          trailing: ShortcutLabel(apple ? '⌘F' : 'Ctrl+F'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ZxButton(
                        label: filters == 0
                            ? l10n.historyFilters
                            : '${l10n.historyFilters} · $filters',
                        icon: ZxIcons.filter,
                        onPressed: () =>
                            unawaited(showHistoryFilters(context, ref)),
                      ),
                      const SizedBox(width: 10),
                      ZxButton(
                        label: l10n.transferImport,
                        icon: ZxIcons.upload,
                        onPressed: () => unawaited(
                          context.push(historyTransferPath(import: true)),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: short ? space3 : space4),
                HistoryChips(query: query, allCount: feed.count),
                SizedBox(height: short ? space3 : space4),
                if (page.selected.isNotEmpty) ...<Widget>[
                  _SelectionBar(page: page),
                  const SizedBox(height: space4),
                ],
                if ((feed.count ?? 0) > 0) _header(context),
                Expanded(child: _rows(context, ref)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final AppLocalizations l10n = context.l10n;
    final TextStyle style = zx.text.caption.copyWith(color: zx.colors.inkMuted);
    final List<String> names = <String>[
      l10n.historyCode,
      l10n.historyKind,
      l10n.historyFormat,
      l10n.historyFolder,
    ];
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12 + 24 + 14 + 44 + 14, 0, 12, 8),
        child: Row(
          children: <Widget>[
            for (int i = 0; i < names.length; i++)
              Expanded(
                flex: _flex[i],
                child: Text(names[i].toUpperCase(), style: style),
              ),
            SizedBox(
              width: 96,
              child: Text(
                l10n.historyWhen.toUpperCase(),
                textAlign: TextAlign.right,
                style: style,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rows(BuildContext context, WidgetRef ref) {
    final int? count = feed.count;
    if (count == null) {
      return const SizedBox.shrink();
    }
    if (count == 0) {
      return HistoryEmpty(query: query, onClear: page.clearAll);
    }
    final List<String> words = query.filter(now).words;
    return Scrollbar(
      controller: page.scrollController,
      child: ListView.builder(
        controller: page.scrollController,
        padding: const EdgeInsets.only(bottom: space5),
        itemCount: count,
        itemExtent: 58,
        itemBuilder: (BuildContext context, int index) {
          final HistoryEntry? entry = feed.entryAt(index);
          if (entry == null) {
            return const SizedBox.shrink();
          }
          return _TableRow(
            key: ValueKey<String>(entry.id),
            entry: entry,
            words: words,
            when: shortWhen(context, entry.code.createdAt, now),
            selected: page.selected.contains(entry.id),
            onTap: () => _tap(index, entry),
            onCheck: () {
              page.toggle(entry.id);
              page.anchor = index;
            },
            onMenu: () => unawaited(page.showEntryMenu(entry)),
          );
        },
      ),
    );
  }

  void _tap(int index, HistoryEntry entry) {
    final HardwareKeyboard keys = HardwareKeyboard.instance;
    if (keys.isShiftPressed) {
      page.selectRange(index);
      return;
    }
    if (keys.isMetaPressed || keys.isControlPressed) {
      page.toggle(entry.id);
      page.anchor = index;
      return;
    }
    page.anchor = index;
    page.open(entry);
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.entry,
    required this.words,
    required this.when,
    required this.selected,
    required this.onTap,
    required this.onCheck,
    required this.onMenu,
    super.key,
  });

  final HistoryEntry entry;
  final List<String> words;
  final String when;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onCheck;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final CodeRow code = entry.code;
    // A saved batch (board ZxsHistoryDesktop): "Shelf A · 9 codes", Batch,
    // the format of its newest code with … when there are more, no folder.
    final BatchSummary? batch = entry.batch;
    final String title = batch != null
        ? '${batch.name} · ${l10n.resultCodes(batch.codes)}'
        : code.title.isEmpty
        ? formatLabel(code.format)
        : rowTitle(code);
    final String kind = batch != null
        ? l10n.scanModeBatch
        : code.origin == CodeOrigin.created
        ? '${kindLabel(context, code.kind)} · ${l10n.historyCreated.toLowerCase()}'
        : kindLabel(context, code.kind);
    final String format = batch != null && batch.formats > 1
        ? '${formatLabel(code.format)} …'
        : formatLabel(code.format);
    final String? folderName = batch != null ? null : entry.folderName;
    final String folder = folderName ?? '—';
    final bool repeats = batch == null && entry.repeats > 1;
    final bool favourite = batch == null && entry.favourite;
    final Color mark = searchMark(zx);
    return Tappable(
      onTap: onTap,
      selected: selected,
      // On the row's own node: a Semantics above it gave them to the list.
      customActions: <CustomSemanticsAction, VoidCallback>{
        CustomSemanticsAction(
          label: selected ? l10n.historyClearSelection : l10n.historySelect,
        ): onCheck,
        CustomSemanticsAction(label: l10n.historyActions): onMenu,
      },
      semanticLabel: <String>[
        batch?.name ?? title,
        if (repeats) l10n.historyRepeats(entry.repeats),
        if (batch != null) batchLine(context, batch) else kind,
        format,
        ?folderName,
        when,
        if (favourite) l10n.historyFavourite,
      ].join(', '),
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => GestureDetector(
        onSecondaryTap: onMenu,
        onLongPress: onMenu,
        child: Container(
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? c.lockSoft
                : (state.hovered ? c.ink.withValues(alpha: 0.04) : null),
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          child: Row(
            children: <Widget>[
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onCheck,
                child: ExcludeSemantics(child: ZxCheck(value: selected)),
              ),
              const SizedBox(width: 14),
              if (batch != null)
                const BatchThumbnail(size: 44)
              else
                CodeThumbnail(code, size: 44),
              const SizedBox(width: 14),
              Expanded(
                flex: HistoryTable._flex[0],
                child: Row(
                  children: <Widget>[
                    Flexible(
                      child: Text.rich(
                        highlighted(
                          title,
                          words,
                          zx.text.row.copyWith(color: c.ink),
                          mark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (repeats) ...<Widget>[
                      const SizedBox(width: 6),
                      RepeatsMark(entry.repeats),
                    ],
                    if (favourite) ...<Widget>[
                      const SizedBox(width: 6),
                      const FavouriteStar(),
                    ],
                  ],
                ),
              ),
              Expanded(
                flex: HistoryTable._flex[1],
                child: Text(
                  kind,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: zx.text.body.copyWith(fontSize: 14, color: c.ink),
                ),
              ),
              Expanded(
                flex: HistoryTable._flex[2],
                child: Text(
                  format,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: zx.text.mono.copyWith(
                    fontSize: 13,
                    letterSpacing: 0,
                    color: c.inkMuted,
                  ),
                ),
              ),
              Expanded(
                flex: HistoryTable._flex[3],
                child: Text(
                  folder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: zx.text.body.copyWith(fontSize: 14, color: c.inkMuted),
                ),
              ),
              SizedBox(
                width: 96,
                child: Text(
                  when,
                  textAlign: TextAlign.right,
                  style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "2 selected" with Export, Move, Tag, Delete and a close button, in ink.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.page});

  final HistoryPageState page;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Container(
        height: 48,
        padding: const EdgeInsets.only(left: 16, right: 6),
        decoration: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(radiusMd),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  l10n.historySelected(page.selected.length),
                  style: zx.text.row.copyWith(fontSize: 14, color: c.raised),
                ),
              ),
            ),
            for (final MenuAction a in page.selectionActions(l10n))
              Tappable(
                onTap: a.onTap,
                semanticLabel: a.label,
                excludeChildSemantics: true,
                focusRadius: BorderRadius.circular(10),
                builder: (BuildContext context, TapState state) => Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: state.hovered
                        ? c.raised.withValues(alpha: 0.1)
                        : null,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: <Widget>[
                      ScannerIcon(a.icon, size: 18, color: c.raised),
                      const SizedBox(width: 6),
                      Text(
                        a.label,
                        style: zx.text.label.copyWith(
                          letterSpacing: 0,
                          color: c.raised,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Tappable(
              onTap: page.endSelection,
              tooltip: l10n.historyClearSelection,
              builder: (BuildContext context, TapState state) => SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child: ScannerIcon(ZxIcons.close, size: 18, color: c.raised),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
