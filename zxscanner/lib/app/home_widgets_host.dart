import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../data/db/database.dart';
import '../data/history.dart';
import '../data/providers.dart';
import '../features/create/code_design.dart';
import '../features/create/code_image.dart';
import '../features/create/create_data.dart';
import '../features/history/history_state.dart';
import '../features/settings/lock.dart';
import '../platform/code_maker.dart';
import '../platform/home_widgets.dart';

/// How many entries of History the Recent widget gets: four rows at its
/// largest (board ZxsOsWidgetsAndroid).
const int widgetRecentCount = 4;

/// The side of the codes drawn for the widgets, in pixels: sharp on a
/// large My code widget; lists scale it down.
const int widgetImageSize = 640;

/// Keeps the home-screen widgets up to date while the app runs: My codes,
/// the newest entries of History (none while History has its lock on) and
/// the texts in the app's language.
class HomeWidgetsHost extends ConsumerStatefulWidget {
  const HomeWidgetsHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<HomeWidgetsHost> createState() => _HomeWidgetsHostState();
}

class _HomeWidgetsHostState extends ConsumerState<HomeWidgetsHost> {
  late final HomeWidgets _widgets = ref.read(homeWidgetsProvider);
  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];
  List<(MyCodeRow, CodeRow)> _mine = const <(MyCodeRow, CodeRow)>[];
  Locale? _locale;
  Timer? _soon;
  bool _sending = false;
  bool _again = false;

  /// Pictures drawn before, by code and version, so a change elsewhere
  /// does not draw every code again.
  final Map<String, Uint8List?> _images = <String, Uint8List?>{};

  @override
  void initState() {
    super.initState();
    if (!_widgets.supported) {
      return;
    }
    _subscriptions
      ..add(
        ref.read(libraryProvider).watchMyCodes().listen((
          List<(MyCodeRow, CodeRow)> mine,
        ) {
          _mine = mine;
          _schedule();
        }),
      )
      ..add(
        ref.read(historyProvider).watchChanges().listen((_) => _schedule()),
      );
    ref.listenManual(
      lockSettingsProvider.select((LockSettings s) => s.on),
      // Turning the lock on clears Recent at once.
      (bool? was, bool on) => _schedule(now: on),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The kinds are named again in a new language.
    final Locale locale = Localizations.localeOf(context);
    if (_widgets.supported && locale != _locale) {
      _locale = locale;
      _schedule();
    }
  }

  /// Sends once changes settle: a batch scan changes History many times.
  void _schedule({bool now = false}) {
    _soon?.cancel();
    _soon = Timer(
      now ? Duration.zero : const Duration(milliseconds: 400),
      () => unawaited(_send()),
    );
  }

  /// One send at a time, the last state last: a slow send made before the
  /// lock was turned on never lands after the one that hides History.
  Future<void> _send() async {
    if (_sending) {
      _again = true;
      return;
    }
    _sending = true;
    try {
      do {
        _again = false;
        final WidgetSnapshot? snapshot = await _snapshot();
        if (snapshot == null || !mounted) {
          return;
        }
        // The lock turned on while it was drawn: History must not go out.
        if (snapshot.historyLocked != ref.read(lockSettingsProvider).on) {
          _again = true;
          continue;
        }
        await _widgets.update(snapshot);
      } while (_again && mounted);
    } finally {
      _sending = false;
    }
  }

  Future<WidgetSnapshot?> _snapshot() async {
    final bool locked = ref.read(lockSettingsProvider).on;
    final List<HistoryEntry> entries = locked
        ? const <HistoryEntry>[]
        : await ref
              .read(historyProvider)
              .entries(const HistoryFilter(), limit: widgetRecentCount);
    if (!mounted) {
      return null;
    }
    final Set<String> used = <String>{};
    final List<WidgetCode> mine = <WidgetCode>[
      for (final (MyCodeRow _, CodeRow row) in _mine)
        await _code(row, used: used),
    ];
    final List<WidgetCode> recent = <WidgetCode>[
      for (final HistoryEntry entry in entries)
        await _code(entry.code, repeats: entry.repeats, time: true, used: used),
    ];
    _images.removeWhere((String key, _) => !used.contains(key));
    if (!mounted) {
      return null;
    }
    return WidgetSnapshot(mine: mine, recent: recent, historyLocked: locked);
  }

  Future<WidgetCode> _code(
    CodeRow row, {
    required Set<String> used,
    int repeats = 1,
    bool time = false,
  }) async {
    final String key = '${row.id}@${row.updatedAt.millisecondsSinceEpoch}';
    used.add(key);
    final Uint8List? image = _images.containsKey(key)
        ? _images[key]
        : _images[key] = await _draw(row);
    final String kind = mounted ? kindLabel(context, row.kind) : row.kind;
    return WidgetCode(
      id: row.id,
      title: row.title.isEmpty ? formatLabel(row.format) : row.title,
      subtitle: repeats > 1 ? '$kind ×$repeats' : kind,
      format: row.format,
      image: image,
      time: time ? row.createdAt : null,
    );
  }

  /// The code in its own style, as My codes shows it full screen.
  Future<Uint8List?> _draw(CodeRow row) async {
    final CodeSpec? spec = specOfRow(row);
    if (spec == null) {
      return null;
    }
    final CodeMaker maker = ref.read(codeMakerProvider);
    final BarcodeStyle style = CodeDesign.decode(row.design).toStyle();
    try {
      final BarcodeSymbol symbol = await encodeCached(maker, spec, style);
      return await maker.png(symbol, style, widgetImageSize);
    } on Object catch (error) {
      // A code the writer refuses shows without its picture.
      debugPrint('Widget picture of ${row.id}: $error');
      return null;
    }
  }

  @override
  void dispose() {
    _soon?.cancel();
    for (final StreamSubscription<Object?> s in _subscriptions) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
