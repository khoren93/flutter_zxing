import 'dart:async';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../platform/capabilities.dart';
import '../../platform/file_limits.dart';
import '../../platform/paste/web_paste.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'import_models.dart';
import 'import_start.dart';

/// The whole app takes files dropped on it (board ZxsDeskDrop) and a paste
/// of pictures, PDFs or text (⌘V, Ctrl+V; the browser's paste on the
/// web), except into a text field.
class ImportDropTarget extends ConsumerStatefulWidget {
  const ImportDropTarget({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ImportDropTarget> createState() => _ImportDropTargetState();
}

class _ImportDropTargetState extends ConsumerState<ImportDropTarget> {
  /// Files are dragged over the app.
  bool _over = false;

  void Function()? _stopWebPaste;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _stopWebPaste = listenToPaste(_onWebPaste);
    } else {
      HardwareKeyboard.instance.addHandler(_onKey);
    }
  }

  @override
  void dispose() {
    _stopWebPaste?.call();
    if (!kIsWeb) {
      HardwareKeyboard.instance.removeHandler(_onKey);
    }
    super.dispose();
  }

  /// Whether a paste here is the app's: no text field has the focus and no
  /// page is over the app's sections.
  bool get _pasteHere {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return false;
    }
    final BuildContext? focused = FocusManager.instance.primaryFocus?.context;
    return focused == null ||
        (focused.widget is! EditableText &&
            focused.findAncestorStateOfType<EditableTextState>() == null);
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.keyV) {
      return false;
    }
    final HardwareKeyboard keys = HardwareKeyboard.instance;
    final bool apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final bool command = apple ? keys.isMetaPressed : keys.isControlPressed;
    if (!command || keys.isShiftPressed || keys.isAltPressed || !_pasteHere) {
      return false;
    }
    unawaited(pasteImport(context, ref));
    return true;
  }

  void _onWebPaste(List<ImportFile> Function(String name) pasted) {
    if (!_pasteHere) {
      return;
    }
    final List<ImportFile> files = pasted(context.l10n.importClipboard);
    if (files.isEmpty) {
      showNotice(context, context.l10n.importClipboardEmpty);
    } else {
      startImport(context, ref, files);
    }
  }

  /// Whether the sections are on top: a page over them, such as Import,
  /// takes its own drops.
  bool get _onTop => mounted && (ModalRoute.of(context)?.isCurrent ?? true);

  Future<void> _onDrop(DropDoneDetails details) async {
    _setOver(false);
    if (!_onTop) {
      return;
    }
    final List<ImportFile> files = <ImportFile>[
      for (final DropItem item in details.files)
        if (importKindOf(item.name) case final ImportKind kind)
          ?await importFileWithin(
            name: item.name,
            kind: kind,
            size: await item.length(),
            read: item.readAsBytes,
          ),
    ];
    if (mounted) {
      startImport(context, ref, files);
    }
  }

  void _setOver(bool over) {
    if (_over != over && mounted) {
      setState(() => _over = over);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(capabilitiesProvider).canDropFiles) {
      return widget.child;
    }
    final ZxTheme zx = ZxTheme.of(context);
    return DropTarget(
      onDragEntered: (DropEventDetails _) => _setOver(_onTop),
      onDragExited: (DropEventDetails _) => _setOver(false),
      onDragDone: (DropDoneDetails details) => unawaited(_onDrop(details)),
      child: Stack(
        children: <Widget>[
          widget.child,
          if (_over)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  margin: const EdgeInsets.all(space3),
                  decoration: BoxDecoration(
                    color: zx.colors.lockSoft,
                    borderRadius: BorderRadius.circular(radiusXl),
                    border: Border.all(color: zx.accent.fill, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: space5,
                      vertical: space4,
                    ),
                    decoration: BoxDecoration(
                      color: zx.colors.raised,
                      borderRadius: BorderRadius.circular(radiusLg),
                    ),
                    child: Text(
                      context.l10n.importDropRelease,
                      style: zx.text.heading.copyWith(color: zx.colors.ink),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
