import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/db/database.dart';
import '../data/history.dart';
import '../data/providers.dart';
import '../features/import/import_models.dart';
import '../features/scan/quick_scan.dart';
import '../features/settings/lock.dart';
import '../features/settings/menu_bar.dart';
import '../platform/desktop_menu.dart';
import '../platform/file_limits.dart';
import '../platform/import_sources.dart';
import '../platform/screen_area.dart';
import 'l10n.dart';
import 'router.dart';
import 'routes.dart';

/// Runs the menu bar item (macOS) or the tray icon (Windows, Linux): shows
/// it in the app's language, keeps its recent codes (none while History has
/// its lock on) and My codes (which stay, as on the widgets), and does what
/// it asks, also while the window is hidden or closed (Icon in the menu
/// bar keeps the app running): a screen area or the clipboard is read
/// straight into History, the first code copied, and a notification tells
/// what was found.
class DesktopMenuHost extends ConsumerStatefulWidget {
  const DesktopMenuHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<DesktopMenuHost> createState() => _DesktopMenuHostState();
}

class _DesktopMenuHostState extends ConsumerState<DesktopMenuHost> {
  late final DesktopMenu _menu = ref.read(desktopMenuProvider);
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];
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
          // A notification may be old: the code locks with History.
          (String id) => unawaited(
            ref.read(routerProvider).push(resultPath(id, fromHistory: true)),
          ),
        ),
      )
      ..add(
        _menu.mineOpened.listen(
          (String id) =>
              unawaited(ref.read(routerProvider).push(myCodePath(id))),
        ),
      )
      ..add(
        ref
            .read(historyProvider)
            .watchChanges()
            .listen((_) => unawaited(_readRecent())),
      )
      ..add(
        ref
            .read(libraryProvider)
            .watchMyCodes()
            .listen(
              (List<(MyCodeRow, CodeRow)> mine) => unawaited(
                _menu.setMine(<MenuCode>[
                  for (final (MyCodeRow _, CodeRow row) in mine)
                    MenuCode(id: row.id, title: _title(row)),
                ]),
              ),
            ),
      );
    unawaited(_readRecent());
    ref
      ..listenManual(
        lockSettingsProvider.select((LockSettings s) => s.on),
        (bool? was, bool on) => _showRecent(),
      )
      // Sent now, before the menu is shown, and at each change.
      ..listenManual(
        menuBarIconProvider,
        (bool? was, bool on) => unawaited(_menu.setIcon(on: on)),
        fireImmediately: true,
      );
  }

  int _reads = 0;

  /// The newest entries, repeats folded; not all of History each time.
  Future<void> _readRecent() async {
    final int read = ++_reads;
    final List<HistoryEntry> entries = await ref
        .read(historyProvider)
        .entries(const HistoryFilter(), limit: 6);
    if (!mounted || read != _reads) {
      return;
    }
    _rows = <CodeRow>[for (final HistoryEntry e in entries) e.code];
    _showRecent();
  }

  /// The last codes in the menu; none while History is locked.
  void _showRecent() {
    final bool locked = ref.read(lockSettingsProvider).on;
    unawaited(
      _menu.setRecent(<RecentCode>[
        if (!locked)
          for (final CodeRow row
              in _rows.where((CodeRow r) => r.payload.isNotEmpty).take(3))
            RecentCode(title: _title(row), text: row.payload),
      ]),
    );
  }

  static String _title(CodeRow row) =>
      row.title.isEmpty ? row.payload : row.title;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Shown again in a new language.
    final Locale locale = Localizations.localeOf(context);
    if (_menu.supported && locale != _shownIn) {
      _shownIn = locale;
      unawaited(_menu.show(_texts(context.l10n)));
    }
  }

  /// macOS draws the keys ⌥⌘S and ⌥⌘V itself and writes its menus in
  /// title case; the tray of Windows and Linux gets the board's sentence
  /// case and the keys Ctrl+Alt+S and Ctrl+Alt+V as text.
  DesktopMenuTexts _texts(AppLocalizations l10n) =>
      defaultTargetPlatform == TargetPlatform.macOS
      ? DesktopMenuTexts(
          scanArea: l10n.menuScanArea,
          readClipboard: l10n.menuReadClipboard,
          webcam: l10n.menuWebcam,
          recent: l10n.trayRecent,
          myCodes: l10n.menuMyCodes,
          open: l10n.menuOpen,
          settings: '${l10n.settings}…',
          quit: l10n.menuQuit,
        )
      : DesktopMenuTexts(
          scanArea: l10n.trayScanArea,
          readClipboard: l10n.trayReadClipboard,
          webcam: l10n.trayWebcam,
          recent: l10n.trayRecent,
          myCodes: l10n.createMyCodes,
          open: l10n.menuOpen,
          settings: l10n.settings,
          quit: l10n.trayQuit,
          scanAreaKeys: 'Ctrl+Alt+S',
          clipboardKeys: 'Ctrl+Alt+V',
          noKeys: l10n.trayNoKeys,
        );

  @override
  void dispose() {
    for (final StreamSubscription<Object?> s in _subscriptions) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  Future<void> _run(DesktopCommand command) async {
    switch (command) {
      case DesktopCommand.webcam:
        final GoRouter router = ref.read(routerProvider);
        if (sectionsOnTop(router)) {
          unawaited(router.push(webcamPath));
        } else {
          router.go(webcamPath);
        }
      case DesktopCommand.settings:
        unawaited(ref.read(routerProvider).push(settingsPath));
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
        final ImportFile? file = files
            .where((ImportFile f) => f.kind.isPicture)
            .firstOrNull;
        final Uint8List? picture = file?.bytes;
        if (picture != null) {
          await _read(picture, CodeOrigin.image);
        } else if (file != null && file.tooLarge && mounted) {
          await _menu.notify(
            title: context.l10n.menuNothingFound,
            body: context.l10n.fileTooLarge(
              file.name,
              FileLimit.picture.megabytes,
            ),
          );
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
