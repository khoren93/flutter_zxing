import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../features/history/history_state.dart';

/// The names of kinds and formats in the app's language, for what shows
/// codes outside the app: the widgets and the system's search.
abstract interface class CodeLabels {
  /// "Link", "Wi‑Fi".
  String kind(String kind);

  /// "QR Code", "EAN-13".
  String format(String format);
}

/// The names of every kind and format in the language of [BuildContext];
/// equal for the same names, so a rebuild in the same language changes
/// nothing.
@immutable
final class AppCodeLabels implements CodeLabels {
  const AppCodeLabels(this._kinds);

  factory AppCodeLabels.of(BuildContext context) =>
      AppCodeLabels(<String, String>{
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
      other is AppCodeLabels && mapEquals(other._kinds, _kinds);

  @override
  int get hashCode => Object.hashAllUnordered(
    _kinds.entries.map(
      (MapEntry<String, String> e) => Object.hash(e.key, e.value),
    ),
  );
}
