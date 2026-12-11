import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../data/db/database.dart';
import '../data/providers.dart';
import '../features/create/code_image.dart';
import '../features/create/create_data.dart';
import '../features/history/history_state.dart';
import '../features/settings/lock.dart';
import '../platform/code_maker.dart';
import '../platform/system_search.dart';
import '../platform/system_widgets.dart';
import 'search_index.dart';
import 'widget_feed.dart';

/// Feeds what shows the app's data outside it: History in the system's
/// search ([HistorySearchIndex]) and My codes in the widgets
/// ([WidgetFeed]). Both stop, and take back what they gave, while History
/// has its lock on.
class SystemSurfacesHost extends ConsumerStatefulWidget {
  const SystemSurfacesHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SystemSurfacesHost> createState() => _SystemSurfacesHostState();
}

class _SystemSurfacesHostState extends ConsumerState<SystemSurfacesHost> {
  HistorySearchIndex? _index;
  WidgetFeed? _feed;
  _Labels? _labels;

  @override
  void initState() {
    super.initState();
    final SystemSearch search = ref.read(systemSearchProvider);
    final SystemWidgets widgets = ref.read(systemWidgetsProvider);
    if (!search.supported && !widgets.supported) {
      return;
    }
    if (widgets.supported) {
      _feed = WidgetFeed(
        library: ref.read(libraryProvider),
        widgets: widgets,
        picture: _draw,
      );
    }
    ref.listenManual<bool>(
      lockSettingsProvider.select((LockSettings s) => s.on),
      (bool? was, bool locked) {
        unawaited(_index?.setOn(!locked));
        unawaited(_feed?.setOn(!locked));
      },
      fireImmediately: true,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final SystemSearch search = ref.read(systemSearchProvider);
    if (!search.supported) {
      return;
    }
    final _Labels labels = _Labels.of(context);
    if (labels == _labels) {
      return;
    }
    _labels = labels;
    final HistorySearchIndex? index = _index;
    if (index != null) {
      unawaited(index.setLabels(labels));
      return;
    }
    final HistorySearchIndex created = _index = HistorySearchIndex(
      history: ref.read(historyProvider),
      search: search,
      labels: labels,
    );
    unawaited(created.setOn(!ref.read(lockSettingsProvider).on));
  }

  /// The code as My codes shows it: its own style, large enough for the
  /// widget at the screen's scale.
  Future<Uint8List?> _draw(CodeRow row) async {
    final CodeSpec? spec = specOfRow(row);
    if (spec == null) {
      return null;
    }
    final CodeMaker maker = ref.read(codeMakerProvider);
    final BarcodeStyle style = SavedDesign.decode(row.design).style.toStyle();
    final BarcodeSymbol symbol = await encodeCached(maker, spec, style);
    return maker.png(symbol, style, 480);
  }

  @override
  void dispose() {
    _index?.dispose();
    _feed?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The names of every kind and format in the language of the moment.
@immutable
final class _Labels implements SearchLabels {
  const _Labels(this._kinds);

  factory _Labels.of(BuildContext context) => _Labels(<String, String>{
    for (final String k in <String>[
      ...mainKinds,
      ...moreKinds,
      'driverLicense',
    ])
      k: kindLabel(context, k),
  });

  final Map<String, String> _kinds;

  @override
  String kind(String kind) => _kinds[kind] ?? _kinds['text'] ?? kind;

  @override
  String format(String format) => formatLabel(format);

  @override
  bool operator ==(Object other) =>
      other is _Labels && mapEquals(other._kinds, _kinds);

  @override
  int get hashCode => Object.hashAllUnordered(
    _kinds.entries.map(
      (MapEntry<String, String> e) => Object.hash(e.key, e.value),
    ),
  );
}
