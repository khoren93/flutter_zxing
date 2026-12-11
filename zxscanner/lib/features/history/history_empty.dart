import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/routes.dart';
import '../../data/history.dart';
import '../../ui/buttons.dart';
import '../../ui/icons.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'history_state.dart';

/// No codes to show (board ZxsHistoryEmpty): History is empty, or the
/// search and filters let nothing through.
class HistoryEmpty extends ConsumerWidget {
  const HistoryEmpty({required this.query, required this.onClear, super.key});

  final HistoryQuery query;

  /// Clears the search and the filters.
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final bool nothing = !query.narrowed;
    final List<String> filters = historyFilterNames(context, ref, query);
    final List<Widget> children = nothing
        ? <Widget>[
            const _Cards(),
            const SizedBox(height: 18),
            _Title(l10n.historyEmptyTitle),
            const SizedBox(height: space2),
            _Body(l10n.historyEmptyBody),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: space2,
              runSpacing: space2,
              children: <Widget>[
                ZxButton(
                  label: l10n.historyScanCode,
                  icon: ZxIcons.scan,
                  kind: ZxButtonKind.primary,
                  onPressed: () => context.go(AppSection.scan.path),
                ),
                ZxButton(
                  label: l10n.historyCreateOne,
                  onPressed: () => context.go(AppSection.create.path),
                ),
              ],
            ),
          ]
        : <Widget>[
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: c.raised,
                shape: BoxShape.circle,
                border: Border.all(color: c.line, width: zx.edgeWidth),
              ),
              child: Center(
                child: ScannerIcon(ZxIcons.search, size: 28, color: c.inkMuted),
              ),
            ),
            const SizedBox(height: space4),
            _Title(
              query.searching
                  ? l10n.historyNoMatch(query.text.trim())
                  : l10n.historyNoMatchFilters,
              small: true,
            ),
            const SizedBox(height: space2),
            _Body(
              <String>[
                if (query.searching) l10n.historyNoMatchBody,
                if (filters.isNotEmpty)
                  l10n.historyFiltersAreOn(filters.length, filters.join(', ')),
              ].join(' '),
            ),
            const SizedBox(height: space4),
            ZxButton(label: l10n.historyClearFilters, onPressed: onClear),
          ];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) =>
          SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              32,
              nothing ? 48 : 72,
              32,
              MediaQuery.paddingOf(context).bottom + space5,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(children: children),
              ),
            ),
          ),
    );
  }
}

/// The filters of [query] that are on, in words: "Links", "Last 7 days".
List<String> historyFilterNames(
  BuildContext context,
  WidgetRef ref,
  HistoryQuery query,
) {
  final AppLocalizations l10n = context.l10n;
  final List<FolderCount> folders =
      ref.watch(folderCountsProvider).value ?? const <FolderCount>[];
  final List<TagCount> tags =
      ref.watch(tagCountsProvider).value ?? const <TagCount>[];
  return <String>[
    for (final String k in query.kinds) kindLabel(context, k),
    if (query.source != HistorySource.any)
      switch (query.source) {
        HistorySource.camera => l10n.historySourceCamera,
        HistorySource.file => l10n.historySourceFile,
        _ => l10n.historyCreated,
      },
    if (query.when != HistoryWhen.any)
      switch (query.when) {
        HistoryWhen.today => l10n.historyToday,
        HistoryWhen.week => l10n.historyLast7Days,
        _ => l10n.historyLast30Days,
      },
    if (query.folderId != null)
      folders
              .where((FolderCount f) => f.folder.id == query.folderId)
              .map((FolderCount f) => f.folder.name)
              .firstOrNull ??
          l10n.historyFolder,
    if (query.tagId != null)
      tags
              .where((TagCount t) => t.tag.id == query.tagId)
              .map((TagCount t) => '#${t.tag.name}')
              .firstOrNull ??
          l10n.historyTag,
    if (query.favouritesOnly) l10n.historyFavouritesOnly,
    if (query.withNote) l10n.historyWithNote,
  ];
}

class _Title extends StatelessWidget {
  const _Title(this.text, {this.small = false});

  final String text;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Semantics(
      container: true,
      header: true,
      liveRegion: true,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: (small ? zx.text.title : zx.text.title.copyWith(fontSize: 24))
            .copyWith(color: zx.colors.ink),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Text(
      text,
      textAlign: TextAlign.center,
      style: zx.text.body.copyWith(color: zx.colors.inkMuted),
    );
  }
}

/// Three cards, the front one mint with a QR code: an empty History.
class _Cards extends StatelessWidget {
  const _Cards();

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    Widget card(double left, double top, double turn, {bool front = false}) =>
        Positioned(
          left: left,
          top: top,
          child: Transform.rotate(
            angle: turn,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: front ? c.lockSoft : c.raised,
                borderRadius: BorderRadius.circular(radiusLg),
                border: front
                    ? null
                    : Border.all(color: c.line, width: zx.edgeWidth),
              ),
              child: front
                  ? Center(
                      child: ScannerIcon(
                        ZxIcons.qr,
                        size: 44,
                        color: c.lockInk,
                      ),
                    )
                  : null,
            ),
          ),
        );
    return ExcludeSemantics(
      child: SizedBox(
        width: 168,
        height: 128,
        child: Stack(
          children: <Widget>[
            card(6, 22, -0.14),
            card(66, 6, 0.12),
            card(36, 16, 0, front: true),
          ],
        ),
      ),
    );
  }
}
