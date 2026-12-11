import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../data/db/database.dart';
import '../data/providers.dart';
import '../features/create/code_design.dart';
import '../features/create/code_image.dart';
import '../features/create/create_data.dart';
import '../features/settings/lock.dart';
import '../platform/code_maker.dart';
import '../platform/home_widgets.dart';
import '../platform/system_search.dart';
import 'code_labels.dart';
import 'search_index.dart';
import 'widget_feed.dart';

/// The side of the codes drawn for the widgets, in pixels: sharp on a
/// large My code widget; lists scale it down.
const int widgetImageSize = 640;

/// Feeds what shows the app's data outside it, on every system: the
/// home-screen widgets ([WidgetFeed], through this system's [HomeWidgets])
/// and History in the system's search ([HistorySearchIndex]). It is the one
/// place that follows the History lock and the language for both.
///
/// The lock rule: while History has its lock on ([LockSettings.on]), what
/// comes from History stays in the app. Spotlight is emptied and gets
/// nothing new, and the widgets' Recent is empty and shows a lock. My codes
/// are not History: the app opens them without the lock, so the widgets
/// keep showing them, on Android and iOS alike.
class SystemSurfacesHost extends ConsumerStatefulWidget {
  const SystemSurfacesHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SystemSurfacesHost> createState() => _SystemSurfacesHostState();
}

class _SystemSurfacesHostState extends ConsumerState<SystemSurfacesHost> {
  late final HomeWidgets _widgets = ref.read(homeWidgetsProvider);
  late final SystemSearch _search = ref.read(systemSearchProvider);
  WidgetFeed? _feed;
  HistorySearchIndex? _index;
  CodeLabels? _labels;

  bool get _supported => _widgets.supported || _search.supported;

  @override
  void initState() {
    super.initState();
    if (!_supported) {
      return;
    }
    ref.listenManual<bool>(
      lockSettingsProvider.select((LockSettings s) => s.on),
      (bool? was, bool locked) => _lock(locked),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_supported) {
      return;
    }
    // Kinds are named again in a new language.
    final CodeLabels labels = AppCodeLabels.of(context);
    if (labels == _labels) {
      return;
    }
    final bool first = _labels == null;
    _labels = labels;
    if (!first) {
      _feed?.setLabels(labels);
      unawaited(_index?.setLabels(labels));
      return;
    }
    if (_widgets.supported) {
      _feed = WidgetFeed(
        library: ref.read(libraryProvider),
        history: ref.read(historyProvider),
        widgets: _widgets,
        picture: _draw,
        labels: labels,
      );
    }
    if (_search.supported) {
      _index = HistorySearchIndex(
        history: ref.read(historyProvider),
        search: _search,
        labels: labels,
      );
    }
    _lock(ref.read(lockSettingsProvider).on);
  }

  /// Tells everything fed here whether History is locked.
  void _lock(bool locked) {
    _feed?.setLocked(locked);
    unawaited(_index?.setOn(!locked));
  }

  /// The code in its own style, as My codes shows it full screen.
  Future<Uint8List?> _draw(CodeRow row) async {
    final CodeSpec? spec = specOfRow(row);
    if (spec == null) {
      return null;
    }
    final CodeMaker maker = ref.read(codeMakerProvider);
    final BarcodeStyle style = CodeDesign.decode(row.design).toStyle();
    final BarcodeSymbol symbol = await encodeCached(maker, spec, style);
    return maker.png(symbol, style, widgetImageSize);
  }

  @override
  void dispose() {
    _feed?.dispose();
    _index?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
