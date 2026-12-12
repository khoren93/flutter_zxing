import 'package:flutter_zxing/scanner.dart' show BarcodeFormat, LinkService;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/routes.dart';
import '../../ui/controls.dart';
import '../../ui/fields.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'create_kinds.dart';
import 'create_widgets.dart';
import 'service_preset.dart';

/// Every kind by group, and the apps and services a link can open (board
/// ZxsCreateKinds), with a search over all of them.
class KindsPage extends StatefulWidget {
  const KindsPage({super.key});

  @override
  State<KindsPage> createState() => _KindsPageState();
}

class _KindsPageState extends State<KindsPage> {
  String _query = '';
  bool _allServices = false;

  /// Services shown before "N more".
  static const int _firstServices = 6;

  bool _matches(String text) =>
      _query.isEmpty || text.toLowerCase().contains(_query.toLowerCase());

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final double side = pageSide(context);
    final List<Widget> groups = <Widget>[];
    for (final CreateGroup group in CreateGroup.values) {
      final List<CreateKind> kinds = <CreateKind>[
        for (final CreateKind k in CreateKind.values)
          if (k.group == group &&
              (_matches(kindName(l, k)) ||
                  // "Code 128" finds Any format, which makes it.
                  (k == CreateKind.anyFormat &&
                      _query.isNotEmpty &&
                      k.formats.any(
                        (BarcodeFormat f) => _matches(f.displayName),
                      ))))
            k,
      ];
      if (kinds.isNotEmpty) {
        groups.add(
          _group(context, groupName(l, group), kinds.length, <Widget>[
            TileGrid(
              children: <Widget>[
                for (final CreateKind k in kinds)
                  KindTile(
                    icon: k.icon,
                    label: kindName(l, k),
                    onTap: () => context.push(createFormPath(k.name)),
                  ),
              ],
            ),
          ]),
        );
      }
      if (group == CreateGroup.everyday) {
        final List<LinkService> services = <LinkService>[
          for (final LinkService s in LinkService.values)
            if (_matches(s.displayName)) s,
        ];
        final bool cut =
            _query.isEmpty && !_allServices && services.length > _firstServices;
        if (services.isNotEmpty) {
          groups.add(
            _group(
              context,
              l.createGroupServices,
              LinkService.values.length,
              <Widget>[
                Wrap(
                  spacing: space2,
                  runSpacing: space2,
                  children: <Widget>[
                    for (final LinkService s
                        in cut ? services.take(_firstServices) : services)
                      ZxChip(
                        label: s.displayName,
                        icon: serviceSign(s) == null ? null : serviceIcon(s),
                        selected: false,
                        onTap: () => context.push(
                          createFormPath(CreateKind.link.name, service: s.name),
                        ),
                      ),
                    if (cut)
                      ZxChip(
                        label: l.createMore(services.length - _firstServices),
                        selected: false,
                        onTap: () => setState(() => _allServices = true),
                      ),
                  ],
                ),
              ],
            ),
          );
        }
      }
    }
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CreateHeader(title: l.createAllKinds),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  side,
                  4,
                  side,
                  20 + MediaQuery.paddingOf(context).bottom,
                ),
                children: <Widget>[
                  ZxSearchField(
                    hint: l.createSearchKinds,
                    clearLabel: l.createClearSearch,
                    onChanged: (String q) => setState(() => _query = q.trim()),
                  ),
                  const SizedBox(height: space5),
                  if (groups.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: space6),
                      child: Text(
                        l.createNoKind,
                        textAlign: TextAlign.center,
                        style: zx.text.body.copyWith(color: zx.colors.inkMuted),
                      ),
                    ),
                  for (final Widget g in groups) ...<Widget>[
                    g,
                    const SizedBox(height: space5),
                  ],
                  CreateNote(text: l.createReadOnlyKinds),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _group(
    BuildContext context,
    String title,
    int count,
    List<Widget> children,
  ) {
    final ZxTheme zx = ZxTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: space1, bottom: space2),
          child: Row(
            children: <Widget>[
              Flexible(
                child: Semantics(
                  container: true,
                  header: true,
                  child: Text(
                    title.toUpperCase(),
                    style: zx.text.caption.copyWith(color: zx.colors.inkMuted),
                  ),
                ),
              ),
              const SizedBox(width: space2),
              Text(
                '$count',
                style: zx.text.mono.copyWith(color: zx.colors.inkMuted),
              ),
            ],
          ),
        ),
        ...children,
      ],
    );
  }
}
