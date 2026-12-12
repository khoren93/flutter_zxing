import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/routes.dart';
import '../../app/shell.dart';
import '../../data/db/database.dart';
import '../../platform/code_maker.dart';
import '../../ui/buttons.dart';
import '../../ui/icons.dart';
import '../../ui/page.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'by_format.dart';
import 'code_image.dart';
import 'create_data.dart';
import 'create_kinds.dart';
import 'create_widgets.dart';
import 'labels/many_codes_page.dart' show ManyCodesEntry;

/// The Create tab (board ZxsCreateHome): my codes, the kinds made most
/// often, the codes made lately, and every format ([byFormatSlivers]).
class CreatePage extends ConsumerWidget {
  const CreatePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = context.l10n;
    final double side = pageSide(context);
    final List<(MyCodeRow, CodeRow)> mine =
        ref.watch(myCodesProvider).value ?? const <(MyCodeRow, CodeRow)>[];
    final List<CodeRow> lately =
        ref.watch(madeLatelyProvider).value ?? const <CodeRow>[];
    return ZxPage(
      title: l.sectionCreate,
      actions: sectionActions(context),
      child: CustomScrollView(
        slivers: <Widget>[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              side,
              0,
              side,
              20 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverMainAxisGroup(
              slivers: <Widget>[
                SliverList.list(
                  children: <Widget>[
                    CreateSection(l.createMyCodes),
                    const SizedBox(height: space2),
                    if (mine.isEmpty)
                      const _FirstMyCode()
                    else
                      _MyCodes(codes: mine),
                    const SizedBox(height: space4),
                    CreateSection(
                      l.createNewCode,
                      link: l.createAllKinds,
                      onLink: () => context.push(createKindsPath),
                    ),
                    const SizedBox(height: space2),
                    TileGrid(
                      children: <Widget>[
                        for (final CreateKind k in frequentKinds) ...<Widget>[
                          KindTile(
                            icon: k.isPayment ? ZxIcons.wallet : k.icon,
                            label: tileName(l, k),
                            onTap: () => context.push(createFormPath(k.name)),
                          ),
                          // Apps and services right after links: a link to a profile.
                          if (k == CreateKind.link)
                            KindTile(
                              key: const ValueKey<String>('create-app'),
                              icon: ZxIcons.device,
                              label: l.createKindApp,
                              onTap: () => context.push(createAppPath),
                            ),
                        ],
                      ],
                    ),
                    const SizedBox(height: space3),
                    const ManyCodesEntry(),
                    if (lately.isNotEmpty) ...<Widget>[
                      const SizedBox(height: space4),
                      CreateSection(
                        l.createMadeLately,
                        link: l.createInHistory,
                        onLink: () => context.go(AppSection.history.path),
                      ),
                      const SizedBox(height: space2),
                      ZxGroup(
                        children: <Widget>[
                          for (final CodeRow row in lately.take(5))
                            _MadeRow(row: row),
                        ],
                      ),
                    ],
                  ],
                ),
                ...byFormatSlivers(context),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The small picture of a made code in a list, or its kind's icon when it
/// cannot be drawn again.
class CodeThumb extends StatelessWidget {
  const CodeThumb({required this.row, this.size = 44, super.key});

  final CodeRow row;
  final double size;

  @override
  Widget build(BuildContext context) {
    final CodeSpec? spec = specOfRow(row);
    final ZxColors c = ZxTheme.of(context).colors;
    // Small in a list; larger, as on the result page, with the margins of
    // the library's thumbnails.
    final double inset = size < 64 ? 3 : size * 0.11;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(inset),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(size < 64 ? 10 : size * 0.21),
        border: Border.all(color: c.line),
      ),
      alignment: Alignment.center,
      child: spec == null
          ? ScannerIcon(ZxIcons.qr, size: size * 0.5, color: c.inkMuted)
          : ExcludeSemantics(
              child: CodeImage(
                spec: spec,
                style: SavedDesign.decode(row.design).style
                    .copyWith(frame: () => null, quietZone: () => 0)
                    .toStyle(),
                size: size - inset * 2,
              ),
            ),
    );
  }
}

class _MadeRow extends StatelessWidget {
  const _MadeRow({required this.row});

  final CodeRow row;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final CreateKind? kind = SavedDesign.decode(row.design).kind;
    final String when = DateFormat.MMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(row.createdAt.toLocal());
    final String what = kind == null ? row.format : kindName(l, kind);
    return ZxRow(
      leading: CodeThumb(row: row),
      title: row.title.isEmpty ? what : row.title,
      detail: '$what · ${formatNamed(row.format)?.displayName ?? row.format}',
      trailing: Text(
        when,
        style: ZxTheme.of(context).text.rowDetail
            .copyWith(color: ZxTheme.of(context).colors.inkMuted),
      ),
      onTap: () => context.push(resultPath(row.id)),
    );
  }
}

/// The first-run card of My codes.
class _FirstMyCode extends StatelessWidget {
  const _FirstMyCode();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    return ZxCard(
      child: Row(
        children: <Widget>[
          const ZxIconTile(ZxIcons.star, tone: ZxTileTone.brand),
          const SizedBox(width: space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l.createMyCodesFirstTitle,
                  style: zx.text.bodyStrong.copyWith(color: zx.colors.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  l.createMyCodesFirstDetail,
                  style: zx.text.rowDetail.copyWith(color: zx.colors.inkMuted),
                ),
                const SizedBox(height: space3),
                ZxButton(
                  label: l.createAddCode,
                  onPressed: () =>
                      context.push(createFormPath(CreateKind.wifi.name)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// My codes as cards; one tap shows a code full screen.
class _MyCodes extends StatelessWidget {
  const _MyCodes({required this.codes});

  final List<(MyCodeRow, CodeRow)> codes;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return SizedBox(
      height: 76,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: <Widget>[
          for (int i = 0; i < codes.length; i++) ...<Widget>[
            Tappable(
              onTap: () => context.push(myCodePath(codes[i].$2.id)),
              semanticLabel: codes[i].$2.title,
              excludeChildSemantics: true,
              focusRadius: BorderRadius.circular(radiusLg),
              builder: (BuildContext context, TapState state) => PressFade(
                state: state,
                child: Container(
                  width: 200,
                  padding: const EdgeInsets.all(space2),
                  decoration: ShapeDecoration(
                    color: c.raised,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(radiusLg),
                      side: BorderSide(color: c.line, width: zx.edgeWidth),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      CodeThumb(row: codes[i].$2, size: 58),
                      const SizedBox(width: space3),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              codes[i].$2.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: zx.text.row.copyWith(color: c.ink),
                            ),
                            Text(
                              _kindOf(l, codes[i].$2),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: zx.text.rowDetail.copyWith(
                                color: c.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: space2),
          ],
        ],
      ),
    );
  }

  String _kindOf(AppLocalizations l, CodeRow row) {
    final CreateKind? kind = SavedDesign.decode(row.design).kind;
    return kind == null ? row.format : tileName(l, kind);
  }
}
