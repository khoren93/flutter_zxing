import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/db/database.dart';
import '../data/providers.dart';
import '../features/import/import_models.dart';
import '../features/scan/quick_scan.dart';
import '../features/settings/lock.dart';
import '../platform/desktop_menu.dart';
import '../platform/import_sources.dart';
import '../platform/screen_area.dart';
import 'l10n.dart';
import 'router.dart';
import 'routes.dart';

/// Runs the menu bar item: shows it in the app's language, keeps its
/// recent codes (none while History has its lock on), and does what it
/// asks, also while the window is hidden: a screen area or the clipboard is
/// read straight into History, the first code copied, and a notification
/// tells what was found.
class DesktopMenuHost extends ConsumerStatefulWidget {
  const DesktopMenuHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<DesktopMenuHost> createState() => _DesktopMenuHostState();
}

class _DesktopMenuHostState extends ConsumerState<DesktopMenuHost> {
  late final DesktopMenu _menu = ref.read(desktopMenuProvider);
  final List<StreamSubscription<Object>> _subscriptions =
      <StreamSubscription<Object>>[];
  Locale? _shownIn;
  List<CodeRow> _rows = const <CodeRow>[];

  @override
  void initState() {
    super.initState();
    if (!_menu.supported) {
      return;
    }
    _subscriptions
      ..add(_menu.commands.listen(_run))
      ..add(
        _menu.opened.listen(
          (String id) =>
              unawaited(ref.read(routerProvider).push(resultPath(id))),
        ),
      )
      ..add(
        ref.read(historyProvider).watch().listen((List<CodeRow> rows) {
          _rows = rows;
          _showRecent();
        }),
      );
    ref.listenManual(
      lockSettingsProvider.select((LockSettings s) => s.on),
      (bool? was, bool on) => _showRecent(),
    );
  }

  /// The last codes in the menu; none while History is locked.
  void _showRecent() {
    final bool locked = ref.read(lockSettingsProvider).on;
    unawaited(
      _menu.setRecent(<RecentCode>[
        if (!locked)
          for (final CodeRow row in _rows.take(3))
            if (row.payload.isNotEmpty)
              RecentCode(
                title: row.title.isEmpty ? row.payload : row.title,
                text: row.payload,
              ),
      ]),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Shown again in a new language.
    final Locale locale = Localizations.localeOf(context);
    if (_menu.supported && locale != _shownIn) {
      _shownIn = locale;
      final AppLocalizations l10n = context.l10n;
      unawaited(
        _menu.show(
          DesktopMenuTexts(
            scanArea: l10n.menuScanArea,
            readClipboard: l10n.menuReadClipboard,
            webcam: l10n.menuWebcam,
            open: l10n.menuOpen,
            quit: l10n.menuQuit,
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    for (final StreamSubscription<Object> s in _subscriptions) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  Future<void> _run(DesktopCommand command) async {
    switch (command) {
      case DesktopCommand.webcam:
        unawaited(ref.read(routerProvider).push(webcamPath));
      case DesktopCommand.screenArea:
        final Uint8List? picture;
        try {
          picture = await ref.read(screenAreaProvider).pick();
        } on ScreenAreaUnavailable {
          return;
        }
        if (picture != null) {
          await _read(picture, CodeOrigin.screen);
        }
      case DesktopCommand.clipboard:
        final String name = context.l10n.importClipboard;
        final List<ImportFile> files = await ref
            .read(importSourcesProvider)
            .clipboard(name);
        final Uint8List? picture = files
            .where((ImportFile f) => f.kind.isPicture)
            .firstOrNull
            ?.bytes;
        if (picture != null) {
          await _read(picture, CodeOrigin.image);
        } else if (mounted) {
          await _menu.notify(
            title: context.l10n.menuNothingFound,
            body: context.l10n.menuNoPicture,
          );
        }
    }
  }

  Future<void> _read(Uint8List picture, CodeOrigin origin) async {
    final QuickScan? scan = await quickScan(ref, picture, origin);
    if (!mounted) {
      return;
    }
    final CodeRow? first = scan?.first;
    final AppLocalizations l10n = context.l10n;
    await _menu.notify(
      title: first == null
          ? l10n.menuNothingFound
          : (first.title.isEmpty ? first.payload : first.title),
      body: first == null
          ? l10n.menuNothingFoundBody
          : l10n.menuFound(
              scan!.saved.length,
              first.payload.isNotEmpty ? 'true' : 'false',
            ),
      codeId: first?.id,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
