import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon;
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/preferences.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../ui/controls.dart';
import '../../ui/dropdown.dart';
import '../../ui/fields.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'history_sheets.dart';
import 'history_state.dart';

/// Opens the note, folder and tags of the code [codeId] over the page
/// (board ZxsHistoryNote): from the result page and from History.
///
/// The folder and the tags change at once; the note is kept when the sheet
/// closes, however it closes.
Future<void> showCodeNoteSheet(BuildContext context, String codeId) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (BuildContext context) => CodeNoteSheet(codeId: codeId),
    );

/// The note, folder, tags, time, source and place of one code.
class CodeNoteSheet extends ConsumerStatefulWidget {
  const CodeNoteSheet({required this.codeId, super.key});

  final String codeId;

  @override
  ConsumerState<CodeNoteSheet> createState() => _CodeNoteSheetState();
}

class _CodeNoteSheetState extends ConsumerState<CodeNoteSheet> {
  final TextEditingController _note = TextEditingController();
  final FocusNode _noteFocus = FocusNode();
  final TextEditingController _newTag = TextEditingController();
  late final HistoryRepository _history = ref.read(historyProvider);
  late final Stream<CodeRow?> _code = _history.watchById(widget.codeId);
  List<TagRow> _tags = const <TagRow>[];
  String? _loadedNote;
  bool _addingTag = false;

  @override
  void initState() {
    super.initState();
    _noteFocus.addListener(() => setState(() {}));
    unawaited(_load());
  }

  Future<void> _load() async {
    final CodeRow? code = await _history.byId(widget.codeId);
    final List<TagRow> tags = await _history.tagsOf(widget.codeId);
    if (!mounted) {
      return;
    }
    setState(() {
      _loadedNote = code?.note ?? '';
      _note.text = _loadedNote!;
      _tags = tags;
    });
  }

  @override
  void dispose() {
    // Kept on any close: Done, a swipe down, a tap outside, Back.
    final String? before = _loadedNote;
    final String note = _note.text.trim();
    if (before != null && note != before.trim()) {
      unawaited(
        _history.edit(
          widget.codeId,
          note: Value<String?>(note.isEmpty ? null : note),
        ),
      );
    }
    _note.dispose();
    _noteFocus.dispose();
    _newTag.dispose();
    super.dispose();
  }

  Future<void> _setTags(List<TagRow> tags) async {
    setState(() => _tags = tags);
    await _history.setTags(widget.codeId, <String>{
      for (final TagRow t in tags) t.id,
    });
  }

  Future<void> _addTag(String name) async {
    final String clean = name.trim().replaceFirst(RegExp('^#+'), '');
    _newTag.clear();
    setState(() => _addingTag = false);
    if (clean.isEmpty) {
      return;
    }
    final TagRow tag = await _history.tag(clean);
    if (_tags.any((TagRow t) => t.id == tag.id)) {
      return;
    }
    await _setTags(
      <TagRow>[..._tags, tag]..sort(
        (TagRow a, TagRow b) =>
            a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      ),
    );
  }

  Future<void> _pickFolder(String value) async {
    final AppLocalizations l10n = context.l10n;
    String? folder = value.isEmpty ? null : value;
    if (value == _newFolder) {
      final String? name = await askName(
        context,
        title: l10n.historyNewFolder,
        confirm: l10n.historyCreate,
      );
      if (name == null) {
        return;
      }
      folder = (await _history.addFolder(name)).id;
    }
    await _history.edit(widget.codeId, folderId: Value<String?>(folder));
  }

  /// The dropdown's choice that makes a folder.
  static const String _newFolder = '+new';

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final bool placeOn = ref.watch(placeProvider);
    final List<FolderCount> folders =
        ref.watch(folderCountsProvider).value ?? const <FolderCount>[];
    final List<TagCount> allTags =
        ref.watch(tagCountsProvider).value ?? const <TagCount>[];
    return HistorySheet(
      title: l10n.historyNoteTitle,
      trailing: HistoryTextButton(
        label: l10n.historyDone,
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: StreamBuilder<CodeRow?>(
        stream: _code,
        builder: (BuildContext context, AsyncSnapshot<CodeRow?> snap) {
          final CodeRow? code = snap.data;
          final TextStyle noteStyle = zx.text.body.copyWith(
            fontSize: 15,
            height: 22 / 15,
            fontWeight: FontWeight.w500,
            color: c.ink,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                label: l10n.historyNote,
                child: FieldBox(
                  active: _noteFocus.hasFocus,
                  height: null,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: TextField(
                    controller: _note,
                    focusNode: _noteFocus,
                    minLines: 3,
                    maxLines: 8,
                    textCapitalization: TextCapitalization.sentences,
                    style: noteStyle,
                    decoration: InputDecoration.collapsed(
                      hintText: l10n.historyNoteHint,
                      hintStyle: noteStyle.copyWith(color: c.inkMuted),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: space4),
              SheetLabel(l10n.historyFolder),
              ZxDropdown<String>(
                semanticLabel: l10n.historyFolder,
                value: code?.folderId ?? '',
                items: <ZxDropdownItem<String>>[
                  ZxDropdownItem<String>(
                    '',
                    l10n.historyNoFolder,
                    icon: ZxIcons.folder,
                  ),
                  for (final FolderCount f in folders)
                    ZxDropdownItem<String>(
                      f.folder.id,
                      f.folder.name,
                      icon: ZxIcons.folder,
                    ),
                  ZxDropdownItem<String>(
                    _newFolder,
                    l10n.historyNewFolder,
                    icon: ZxIcons.plus,
                  ),
                ],
                onChanged: code == null
                    ? null
                    : (String v) => unawaited(_pickFolder(v)),
              ),
              const SizedBox(height: space4),
              SheetLabel(l10n.historyTags),
              Wrap(
                spacing: space2,
                runSpacing: space2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  for (final TagRow t in _tags)
                    _TagChip(
                      tag: t.name,
                      removeLabel: l10n.historyRemoveTag('#${t.name}'),
                      onRemove: () => unawaited(
                        _setTags(<TagRow>[
                          for (final TagRow o in _tags)
                            if (o.id != t.id) o,
                        ]),
                      ),
                    ),
                  if (_addingTag)
                    SizedBox(
                      width: 180,
                      child: FieldBox(
                        active: true,
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: TextField(
                          controller: _newTag,
                          autofocus: true,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (String v) => unawaited(_addTag(v)),
                          onTapOutside: (PointerDownEvent _) =>
                              unawaited(_addTag(_newTag.text)),
                          style: zx.text.label.copyWith(
                            letterSpacing: 0,
                            color: c.ink,
                          ),
                          decoration: InputDecoration.collapsed(
                            hintText: l10n.historyName,
                            hintStyle: zx.text.label.copyWith(
                              letterSpacing: 0,
                              color: c.inkMuted,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    _AddTagChip(
                      label: l10n.historyAddTag,
                      onTap: () => setState(() => _addingTag = true),
                    ),
                  // Tags already made, one tap away.
                  if (_addingTag)
                    for (final TagCount t in allTags.take(12))
                      if (!_tags.any((TagRow o) => o.id == t.tag.id))
                        ZxChip(
                          label: '#${t.tag.name}',
                          selected: false,
                          onTap: () => unawaited(_addTag(t.tag.name)),
                        ),
                ],
              ),
              if (code != null) ...<Widget>[
                const SizedBox(height: space4),
                ZxGroup(
                  children: <Widget>[
                    ZxRow(
                      leading: ScannerIcon(ZxIcons.history, color: c.ink),
                      title: fullWhen(context, code.createdAt, DateTime.now()),
                      detail: <String>[
                        originLabel(l10n, code.origin),
                        ?code.sourceDetail,
                      ].join(' · '),
                    ),
                    if (placeOn &&
                        code.latitude != null &&
                        code.longitude != null)
                      ZxRow(
                        leading: ScannerIcon(ZxIcons.pin, color: c.ink),
                        title:
                            '${code.latitude!.toStringAsFixed(5)}, '
                            '${code.longitude!.toStringAsFixed(5)}',
                        detail: l10n.historyPlaceSaved,
                        trailing: ZxSwitch(
                          value: true,
                          semanticLabel: l10n.historyKeepPlace,
                          onChanged: (bool keep) => unawaited(
                            _history.edit(
                              code.id,
                              latitude: const Value<double?>(null),
                              longitude: const Value<double?>(null),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// A tag on the code, with a button that takes it off.
class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.tag,
    required this.removeLabel,
    required this.onRemove,
  });

  final String tag;
  final String removeLabel;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Container(
      height: 32,
      padding: const EdgeInsets.only(left: 12, right: 4),
      decoration: ShapeDecoration(
        color: c.lockSoft,
        shape: StadiumBorder(
          side: zx.highContrast
              ? BorderSide(color: c.lockInk)
              : BorderSide.none,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '#$tag',
            style: zx.text.label.copyWith(letterSpacing: 0, color: c.lockInk),
          ),
          Tappable(
            onTap: onRemove,
            tooltip: removeLabel,
            builder: (BuildContext context, TapState state) => SizedBox(
              width: 28,
              height: 28,
              child: Center(
                child: ScannerIcon(ZxIcons.close, size: 14, color: c.lockInk),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTagChip extends StatelessWidget {
  const _AddTagChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Tappable(
      onTap: onTap,
      semanticLabel: label,
      excludeChildSemantics: true,
      builder: (BuildContext context, TapState state) => Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: ShapeDecoration(
          color: state.hovered ? c.ink.withValues(alpha: 0.04) : null,
          shape: StadiumBorder(side: BorderSide(color: c.line, width: 1.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ScannerIcon(ZxIcons.plus, size: 14, color: c.inkMuted),
            const SizedBox(width: space1),
            Text(
              label,
              style: zx.text.label.copyWith(
                letterSpacing: 0,
                color: c.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
