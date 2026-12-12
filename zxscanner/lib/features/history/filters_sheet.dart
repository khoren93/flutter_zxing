import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/date_pickers.dart';
import '../../ui/dropdown.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/tokens.dart';
import 'history_sheets.dart';
import 'history_state.dart';

/// Opens the filters (board ZxsHistoryFilters) on a copy of what History
/// shows; "Show N codes" applies them.
Future<void> showHistoryFilters(BuildContext context, WidgetRef ref) async {
  // Read now: the widget that opened the sheet may be gone when it closes
  // (the table and the list swap places as the window changes).
  final HistoryQueryNotifier query = ref.read(historyQueryProvider.notifier);
  final HistoryQuery? picked = await showModalBottomSheet<HistoryQuery>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (BuildContext context) =>
        FiltersSheet(initial: ref.read(historyQueryProvider)),
  );
  if (picked != null) {
    query.set(picked);
  }
}

/// The filters: kind, source, time, folder, favourites and notes, and the
/// number of codes they let through.
class FiltersSheet extends ConsumerStatefulWidget {
  const FiltersSheet({required this.initial, super.key});

  final HistoryQuery initial;

  @override
  ConsumerState<FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends ConsumerState<FiltersSheet> {
  late HistoryQuery _query = widget.initial;
  late bool _moreKinds = widget.initial.kinds.any(moreKinds.contains);
  int? _count;
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_recount());
  }

  void _change(HistoryQuery query) {
    setState(() => _query = query);
    unawaited(_recount());
  }

  Future<void> _recount() async {
    final int asked = ++_asked;
    final int count = await ref
        .read(historyProvider)
        .countEntries(_query.filter(DateTime.now()));
    if (mounted && asked == _asked) {
      setState(() => _count = count);
    }
  }

  /// Asks for the first and the last day in the app's date range picker;
  /// cancelled, the time filter stays as it was.
  Future<void> _pickDates() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTimeRange? range = await pickDateRange(
      context,
      initial: _query.range,
      last: today,
    );
    if (range != null && mounted) {
      _change(_query.copyWith(when: HistoryWhen.range, range: () => range));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<String> kinds = <String>[
      ...mainKinds,
      if (_moreKinds) ...moreKinds,
    ];
    return HistorySheet(
      title: l10n.historyFilters,
      trailing: HistoryTextButton(
        label: l10n.historyReset,
        onPressed: () => _change(HistoryQuery(text: _query.text)),
      ),
      bottom: ZxButton(
        label: l10n.historyShowCodes(_count ?? 0),
        kind: ZxButtonKind.primary,
        large: true,
        expand: true,
        onPressed: _count == null
            ? null
            : () => Navigator.of(context).pop(_query),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SheetLabel(l10n.historyKind),
          Wrap(
            spacing: space2,
            runSpacing: space2,
            children: <Widget>[
              for (final String kind in kinds)
                ZxChip(
                  label: kindLabel(context, kind),
                  selected: _query.kinds.contains(kind),
                  onTap: () => _change(_query.toggleKind(kind)),
                ),
              if (!_moreKinds)
                ZxChip(
                  label: l10n.historyMoreKinds,
                  selected: false,
                  onTap: () => setState(() => _moreKinds = true),
                ),
            ],
          ),
          const SizedBox(height: 18),
          SheetLabel(l10n.historySource),
          ZxSegmented<HistorySource>(
            segments: <ZxSegment<HistorySource>>[
              ZxSegment<HistorySource>(
                HistorySource.any,
                l10n.historySourceAny,
              ),
              ZxSegment<HistorySource>(
                HistorySource.camera,
                l10n.historySourceCamera,
              ),
              ZxSegment<HistorySource>(
                HistorySource.file,
                l10n.historySourceFile,
              ),
              ZxSegment<HistorySource>(
                HistorySource.created,
                l10n.historyCreated,
              ),
            ],
            value: _query.source,
            onChanged: (HistorySource s) => _change(_query.copyWith(source: s)),
          ),
          const SizedBox(height: 18),
          SheetLabel(l10n.historyWhen),
          ZxDropdown<HistoryWhen>(
            semanticLabel: l10n.historyWhen,
            value: _query.when,
            items: <ZxDropdownItem<HistoryWhen>>[
              for (final (HistoryWhen w, String label)
                  in <(HistoryWhen, String)>[
                    (HistoryWhen.any, l10n.historyAnyTime),
                    (HistoryWhen.today, l10n.historyToday),
                    (HistoryWhen.week, l10n.historyLast7Days),
                    (HistoryWhen.month, l10n.historyLast30Days),
                    (
                      HistoryWhen.range,
                      _query.when == HistoryWhen.range
                          ? whenLabel(context, _query)!
                          : l10n.historyPickDates,
                    ),
                  ])
                ZxDropdownItem<HistoryWhen>(w, label, icon: ZxIcons.calendar),
            ],
            onChanged: (HistoryWhen w) => w == HistoryWhen.range
                ? unawaited(_pickDates())
                : _change(_query.copyWith(when: w)),
          ),
          if (_query.when == HistoryWhen.range)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: HistoryTextButton(
                label: l10n.historyChangeDates,
                onPressed: () => unawaited(_pickDates()),
              ),
            ),
          const SizedBox(height: 18),
          SheetLabel(l10n.historyFolder),
          ZxDropdown<String>(
            semanticLabel: l10n.historyFolder,
            // "" is any folder.
            value: _query.folderId ?? '',
            items: <ZxDropdownItem<String>>[
              ZxDropdownItem<String>(
                '',
                l10n.historyAnyFolder,
                icon: ZxIcons.folder,
              ),
              for (final FolderCount f
                  in ref.watch(folderCountsProvider).value ??
                      const <FolderCount>[])
                ZxDropdownItem<String>(
                  f.folder.id,
                  f.folder.name,
                  icon: ZxIcons.folder,
                ),
            ],
            onChanged: (String id) => _change(
              _query.copyWith(folderId: () => id.isEmpty ? null : id),
            ),
          ),
          const SizedBox(height: 18),
          ZxGroup(
            children: <Widget>[
              ZxRow(
                title: l10n.historyFavouritesOnly,
                onTap: () => _change(
                  _query.copyWith(favouritesOnly: !_query.favouritesOnly),
                ),
                trailing: ZxSwitch(
                  value: _query.favouritesOnly,
                  semanticLabel: l10n.historyFavouritesOnly,
                  onChanged: (bool v) =>
                      _change(_query.copyWith(favouritesOnly: v)),
                ),
              ),
              ZxRow(
                title: l10n.historyWithNote,
                onTap: () =>
                    _change(_query.copyWith(withNote: !_query.withNote)),
                trailing: ZxSwitch(
                  value: _query.withNote,
                  semanticLabel: l10n.historyWithNote,
                  onChanged: (bool v) => _change(_query.copyWith(withNote: v)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
