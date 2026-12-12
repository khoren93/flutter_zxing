import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon, ScannerIconData;
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/shell.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../ui/buttons.dart';
import '../../ui/fields.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'history_state.dart';

/// Opens a sheet of History over everything, the tab bar too: a grab
/// handle, [title] with [trailing] at its end, and what [builder] makes.
Future<T?> showHistorySheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  Widget Function(BuildContext context)? trailing,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  constraints: const BoxConstraints(maxWidth: 560),
  builder: (BuildContext context) => HistorySheet(
    title: title,
    trailing: trailing?.call(context),
    child: builder(context),
  ),
);

/// The frame of a History sheet: surface, rounded top, grab handle, a
/// title row, the body scrolling under it and the keyboard kept clear.
class HistorySheet extends StatelessWidget {
  const HistorySheet({
    required this.title,
    required this.child,
    this.trailing,
    this.bottom,
    super.key,
  });

  final String title;
  final Widget? trailing;
  final Widget child;

  /// Stays under the scrolling body: the main button.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final MediaQueryData media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.88),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(radiusSheet),
          ),
        ),
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          label: title,
          explicitChildNodes: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: ShapeDecoration(
                    color: c.line,
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Semantics(
                        container: true,
                        header: true,
                        child: Text(
                          title,
                          style: zx.text.heading.copyWith(color: c.ink),
                        ),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    space2,
                    20,
                    bottom == null ? 24 + media.viewPadding.bottom : space4,
                  ),
                  child: child,
                ),
              ),
              if (bottom != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    0,
                    20,
                    20 + media.viewPadding.bottom,
                  ),
                  child: bottom,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A quiet text button in the brand colour: Done, Reset, Select.
class HistoryTextButton extends StatelessWidget {
  const HistoryTextButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) =>
      ZxButton(label: label, onPressed: onPressed, kind: ZxButtonKind.text);
}

/// A small label above a part of a sheet: KIND, SOURCE.
class SheetLabel extends StatelessWidget {
  const SheetLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(space1, 0, space1, 10),
      child: Semantics(
        container: true,
        header: true,
        child: Text(
          text.toUpperCase(),
          style: zx.text.caption.copyWith(color: zx.colors.inkMuted),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// The snack bar.

OverlayEntry? _snack;
Timer? _snackTimer;

/// Shows [text] for a few seconds above the tab bar, with an [action] such
/// as Undo. A new one replaces the one shown.
void showHistorySnack(
  BuildContext context,
  String text, {
  String? action,
  VoidCallback? onAction,
}) {
  hideHistorySnack();
  final OverlayState overlay = Overlay.of(context, rootOverlay: true);
  final bool wide = isWideLayout(context);
  final MediaQueryData view = MediaQueryData.fromView(View.of(context));
  final double bottom = wide
      ? 24 + view.padding.bottom
      : (view.padding.bottom > 0 ? view.padding.bottom : tabBarMargin) +
            tabBarHeight +
            space4;
  final OverlayEntry entry = OverlayEntry(
    builder: (BuildContext context) => Positioned(
      left: 16,
      right: 16,
      bottom: bottom,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: _Snack(
            text: text,
            action: action,
            onAction: onAction == null
                ? null
                : () {
                    hideHistorySnack();
                    onAction();
                  },
          ),
        ),
      ),
    ),
  );
  _snack = entry;
  overlay.insert(entry);
  _snackTimer = Timer(const Duration(seconds: 5), hideHistorySnack);
}

/// Takes the snack bar away.
void hideHistorySnack() {
  _snackTimer?.cancel();
  _snackTimer = null;
  _snack?.remove();
  _snack?.dispose();
  _snack = null;
}

class _Snack extends StatelessWidget {
  const _Snack({required this.text, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        liveRegion: true,
        container: true,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
          decoration: BoxDecoration(
            color: c.ink,
            borderRadius: BorderRadius.circular(16),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: c.shadow,
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  text,
                  style: zx.text.row.copyWith(fontSize: 14, color: c.raised),
                ),
              ),
              if (action != null)
                Tappable(
                  onTap: onAction,
                  semanticLabel: action,
                  excludeChildSemantics: true,
                  focusRadius: BorderRadius.circular(12),
                  builder: (BuildContext context, TapState state) => Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: state.hovered
                          ? c.raised.withValues(alpha: 0.08)
                          : null,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      action!,
                      style: zx.text.row.copyWith(
                        fontSize: 14,
                        color: zx.highContrast ? c.raised : zx.accent.fill,
                        decoration: zx.highContrast
                            ? TextDecoration.underline
                            : null,
                        decorationColor: c.raised,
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

// ---------------------------------------------------------------------------
// Acting on codes.

/// Deletes the codes [ids] with their repeats and offers Undo; [title]
/// names a single one in the snack bar. A saved batch among them
/// ([batchEntryId]) goes with its codes, as on its own page.
Future<void> deleteWithUndo(
  BuildContext context,
  WidgetRef ref,
  Iterable<String> ids, {
  String? title,
}) async {
  final HistoryRepository history = ref.read(historyProvider);
  final AppLocalizations l10n = context.l10n;
  final List<String> batches = <String>[
    for (final String id in ids) ?batchOfEntryId(id),
  ];
  final List<String> all = await history.withRepeats(<String>[
    for (final String id in ids)
      if (batchOfEntryId(id) == null) id,
  ]);
  await history.delete(all);
  final List<(String, List<String>)> gone = <(String, List<String>)>[
    for (final String folder in batches)
      (folder, await history.deleteBatch(folder)),
  ];
  if (!context.mounted) {
    return;
  }
  final int count = ids.length;
  showHistorySnack(
    context,
    count == 1 && title != null
        ? l10n.historyDeleted(title)
        : l10n.historyDeletedCount(count),
    action: l10n.historyUndo,
    onAction: () => unawaited(() async {
      for (final (String folder, List<String> codes) in gone) {
        await history.restoreBatch(folder, codes);
      }
      await history.restore(all);
    }()),
  );
}

/// Asks for a folder for the codes [ids] (and their repeats) and moves them.
Future<void> moveCodes(
  BuildContext context,
  WidgetRef ref,
  Iterable<String> ids,
) async {
  final HistoryRepository history = ref.read(historyProvider);
  final AppLocalizations l10n = context.l10n;
  final ({String? id, String name})? folder = await pickFolder(context);
  if (folder == null || !context.mounted) {
    return;
  }
  await history.moveToFolder(await history.withRepeats(ids), folder.id);
  if (context.mounted) {
    showHistorySnack(
      context,
      folder.id == null
          ? l10n.historyMovedOut
          : l10n.historyMovedTo(folder.name),
    );
  }
}

/// The folders to pick one from, "No folder" and New folder: the folder
/// picked, `null` when the sheet is closed.
Future<({String? id, String name})?> pickFolder(BuildContext context) =>
    showHistorySheet<({String? id, String name})>(
      context,
      title: context.l10n.historyMoveTo,
      builder: (BuildContext context) => const _FolderPicker(),
    );

class _FolderPicker extends ConsumerWidget {
  const _FolderPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final HistoryRepository history = ref.watch(historyProvider);
    final List<FolderCount> folders =
        ref.watch(folderCountsProvider).value ?? const <FolderCount>[];
    void pick(String? id, String name) =>
        Navigator.of(context).pop((id: id, name: name));
    return ZxGroup(
      children: <Widget>[
        ZxRow(
          leading: const ZxIconTile(ZxIcons.minus),
          title: l10n.historyNoFolder,
          onTap: () => pick(null, l10n.historyNoFolder),
        ),
        for (final FolderCount f in folders)
          ZxRow(
            leading: FolderIcon(f.folder, size: 32),
            title: f.folder.name,
            onTap: () => pick(f.folder.id, f.folder.name),
          ),
        ZxRow(
          leading: const ZxIconTile(ZxIcons.plus),
          title: l10n.historyNewFolder,
          onTap: () async {
            final String? name = await askName(
              context,
              title: l10n.historyNewFolder,
              confirm: l10n.historyCreate,
            );
            if (name == null) {
              return;
            }
            final FolderRow folder = await history.addFolder(name);
            if (context.mounted) {
              pick(folder.id, folder.name);
            }
          },
        ),
      ],
    );
  }
}

/// Asks for a tag and puts it on the codes [ids].
Future<void> tagCodes(
  BuildContext context,
  WidgetRef ref,
  Iterable<String> ids,
) async {
  final HistoryRepository history = ref.read(historyProvider);
  final AppLocalizations l10n = context.l10n;
  final TagRow? tag = await showHistorySheet<TagRow>(
    context,
    title: l10n.historyTagWith,
    builder: (BuildContext context) => const _TagPicker(),
  );
  if (tag == null || !context.mounted) {
    return;
  }
  await history.addTag(await history.withRepeats(ids), tag.id);
  if (context.mounted) {
    showHistorySnack(context, l10n.historyTagged(tag.name));
  }
}

class _TagPicker extends ConsumerWidget {
  const _TagPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final HistoryRepository history = ref.watch(historyProvider);
    final List<TagCount> tags =
        ref.watch(tagCountsProvider).value ?? const <TagCount>[];
    return ZxGroup(
      children: <Widget>[
        for (final TagCount t in tags)
          ZxRow(
            leading: const ZxIconTile(ZxIcons.tag),
            title: '#${t.tag.name}',
            onTap: () => Navigator.of(context).pop(t.tag),
          ),
        ZxRow(
          leading: const ZxIconTile(ZxIcons.plus),
          title: l10n.historyNewTag,
          onTap: () async {
            final String? name = await askName(
              context,
              title: l10n.historyNewTag,
              confirm: l10n.historyCreate,
            );
            if (name == null) {
              return;
            }
            final TagRow tag = await history.tag(name);
            if (context.mounted) {
              Navigator.of(context).pop(tag);
            }
          },
        ),
      ],
    );
  }
}

/// One action of a menu sheet.
@immutable
final class MenuAction {
  const MenuAction(this.icon, this.label, this.onTap, {this.danger = false});

  final ScannerIconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
}

/// A sheet of [actions] under [title]; picking one closes it first.
Future<void> showMenuSheet(
  BuildContext context, {
  required String title,
  required List<MenuAction> actions,
}) async {
  final MenuAction? picked = await showHistorySheet<MenuAction>(
    context,
    title: title,
    builder: (BuildContext context) {
      final ZxColors c = ZxTheme.of(context).colors;
      return ZxGroup(
        children: <Widget>[
          for (final MenuAction a in actions)
            Tappable(
              onTap: () => Navigator.of(context).pop(a),
              semanticLabel: a.label,
              excludeChildSemantics: true,
              focusRadius: BorderRadius.circular(radiusMd),
              builder: (BuildContext context, TapState state) => Container(
                constraints: const BoxConstraints(minHeight: 56),
                color: state.hovered || state.pressed
                    ? c.ink.withValues(alpha: 0.04)
                    : null,
                padding: const EdgeInsets.symmetric(horizontal: space4),
                child: Row(
                  children: <Widget>[
                    ScannerIcon(
                      a.icon,
                      size: 22,
                      color: a.danger ? c.danger : c.ink,
                    ),
                    const SizedBox(width: space3),
                    Expanded(
                      child: Text(
                        a.label,
                        style: ZxTheme.of(context).text.row
                            .copyWith(color: a.danger ? c.danger : c.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
  picked?.onTap();
}

/// Asks for a name: a new folder or tag, or a new name for one.
Future<String?> askName(
  BuildContext context, {
  required String title,
  required String confirm,
  String initial = '',
}) => showDialog<String>(
  context: context,
  builder: (BuildContext context) =>
      _NameDialog(title: title, confirm: confirm, initial: initial),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.confirm,
    required this.initial,
  });

  final String title;
  final String confirm;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initial,
  );

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final String name = _name.text.trim();
    if (name.isNotEmpty) {
      Navigator.of(context).pop(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    return Dialog(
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
                  widget.title,
                  style: zx.text.heading.copyWith(color: c.ink),
                ),
              ),
              const SizedBox(height: space4),
              ZxTextField(
                label: l10n.historyName,
                controller: _name,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (String _) => _done(),
              ),
              const SizedBox(height: space5),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: space2,
                runSpacing: space2,
                children: <Widget>[
                  ZxButton(
                    label: l10n.historyCancel,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  ZxButton(
                    label: widget.confirm,
                    kind: ZxButtonKind.primary,
                    onPressed: _name.text.trim().isEmpty ? null : _done,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Folder colours.

/// The colours folders take in turn by their place in the list: the
/// folder table has no colour of its own.
const List<Color> _folderColors = <Color>[
  Color(0xFF2563EB),
  Color(0xFF00A37A),
  Color(0xFFC77700),
  Color(0xFF7C3AED),
  Color(0xFFDB2777),
  Color(0xFF0891B2),
];

/// The colour of [folder].
Color folderColor(FolderRow folder) =>
    _folderColors[folder.position.abs() % _folderColors.length];

/// The rounded square with a folder icon in the folder's colour.
class FolderIcon extends StatelessWidget {
  const FolderIcon(this.folder, {this.size = 40, super.key});

  final FolderRow folder;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Color color = folderColor(folder);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: ScannerIcon(ZxIcons.folder, size: size * 0.5, color: color),
    );
  }
}
