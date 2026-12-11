import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'system_channel.dart';

/// One code a home-screen widget shows.
@immutable
final class WidgetCode {
  const WidgetCode({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.format,
    this.image,
    this.time,
  });

  /// The id of the code in History: the widget opens
  /// `zxscanner://mine/<id>` or `zxscanner://result/<id>`.
  final String id;

  /// The line in lists: a network, a host, a name.
  final String title;

  /// The kind in the app's language, with ×N for repeats: "Wi‑Fi".
  final String subtitle;

  /// The library's format name, such as `qrCode`.
  final String format;

  /// The code drawn as a PNG in its own style; `null` where it cannot be
  /// drawn (a one-time password keeps no secret).
  final Uint8List? image;

  /// When it was scanned (Recent only); the widget writes it in the
  /// system's way, so "Yesterday" stays true.
  final DateTime? time;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'format': format,
    'image': ?image,
    'time': ?time?.millisecondsSinceEpoch,
  };
}

/// What the widgets show, written by the app whenever it changes. Payloads
/// stay out: the pictures are enough, and Wi‑Fi passwords are not copied
/// into a second file.
@immutable
final class WidgetSnapshot {
  const WidgetSnapshot({
    required this.mine,
    required this.recent,
    required this.historyLocked,
  });

  /// My codes in their order. Not History, so not hidden by its lock.
  final List<WidgetCode> mine;

  /// The newest entries of History; empty while [historyLocked].
  final List<WidgetCode> recent;

  /// History has its lock on: Recent shows a lock instead.
  final bool historyLocked;

  Map<String, Object?> toMap() => <String, Object?>{
    'mine': <Map<String, Object?>>[for (final WidgetCode c in mine) c.toMap()],
    'recent': <Map<String, Object?>>[
      for (final WidgetCode c in recent) c.toMap(),
    ],
    'historyLocked': historyLocked,
  };
}

/// The home-screen widgets (board ZxsOsWidgetsAndroid): the app hands them
/// a [WidgetSnapshot], as they cannot read the database themselves. Where
/// the system has none, [supported] is off and [update] does nothing.
abstract interface class HomeWidgets {
  bool get supported;

  /// Replaces what the widgets show and redraws them.
  Future<void> update(WidgetSnapshot snapshot);
}

/// The Android widgets, drawn by `android/app/.../widgets` from what this
/// sends over `zxscanner/system` (`updateWidgets`).
class ChannelHomeWidgets implements HomeWidgets {
  const ChannelHomeWidgets();

  @override
  bool get supported => true;

  @override
  Future<void> update(WidgetSnapshot snapshot) async {
    try {
      await systemChannel.invokeMethod<void>('updateWidgets', snapshot.toMap());
    } on MissingPluginException {
      // A runner without widgets.
    } on PlatformException {
      // The widgets keep what they had; the next change tries again.
    }
  }
}

/// No widgets: other systems, tests.
class NoHomeWidgets implements HomeWidgets {
  const NoHomeWidgets();

  @override
  bool get supported => false;

  @override
  Future<void> update(WidgetSnapshot snapshot) async {}
}

/// The widgets of this system; tests put a fake in its place.
final Provider<HomeWidgets> homeWidgetsProvider = Provider<HomeWidgets>(
  (Ref ref) => !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? const ChannelHomeWidgets()
      : const NoHomeWidgets(),
);
