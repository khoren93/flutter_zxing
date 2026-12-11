import 'dart:convert';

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
    required this.kind,
    required this.format,
    required this.text,
    this.image,
    this.time,
  });

  /// The id of the code in History: the widget opens
  /// `zxscanner://mine/<id>` or `zxscanner://result/<id>`.
  final String id;

  /// The line in lists: its name, or the format's for a code without one.
  final String title;

  /// The kind in the app's language, with ×N for repeats: "Wi‑Fi".
  final String subtitle;

  /// The app's kind of content, for an icon: `url`, `wifi`…
  final String kind;

  /// The library's format name, such as `qrCode`.
  final String format;

  /// What the code holds. Only the iOS favourite carries it (never shown
  /// there); Android's widgets never get it.
  final String text;

  /// The code drawn as a PNG in its own style; `null` where it cannot be
  /// drawn (a one-time password keeps no secret) or is not needed.
  final Uint8List? image;

  /// When it was scanned (Recent only); the widget writes it in the
  /// system's way, so "Yesterday" stays true.
  final DateTime? time;
}

/// What the widgets show, made by the app whenever it changes: one for
/// every system, turned into what its widgets read by its [HomeWidgets].
@immutable
final class WidgetSnapshot {
  const WidgetSnapshot({
    required this.mine,
    required this.recent,
    required this.historyLocked,
  });

  /// My codes in their order. Not History, so not withheld by its lock.
  final List<WidgetCode> mine;

  /// The newest entries of History; empty while [historyLocked].
  final List<WidgetCode> recent;

  /// History has its lock on: Recent shows a lock instead.
  final bool historyLocked;
}

/// How much of the app's data a system's widgets show, so the feed reads
/// and draws no more.
@immutable
final class WidgetNeeds {
  const WidgetNeeds({this.mine, this.drawn, this.recent = 0});

  /// How many of My codes, the first ones; `null` for all.
  final int? mine;

  /// How many of those are drawn, the first ones; `null` for all.
  final int? drawn;

  /// How many of the newest History entries go to Recent; 0 for none.
  final int recent;
}

/// The home-screen widgets: the app hands them a [WidgetSnapshot], as they
/// cannot read the database themselves. Each system has its own adapter;
/// where the system has none, [supported] is off and [update] does nothing.
abstract interface class HomeWidgets {
  bool get supported;

  /// What these widgets show.
  WidgetNeeds get needs;

  /// Replaces what the widgets show and redraws them.
  Future<void> update(WidgetSnapshot snapshot);
}

/// The Android widgets (board ZxsOsWidgetsAndroid), drawn by
/// `android/app/.../widgets` from what this sends over `zxscanner/system`
/// (`updateWidgets`): every one of My codes, as a My code widget may show
/// any, and the four newest entries of History, four rows at Recent's
/// largest.
class AndroidHomeWidgets implements HomeWidgets {
  const AndroidHomeWidgets();

  @override
  bool get supported => true;

  @override
  WidgetNeeds get needs => const WidgetNeeds(recent: 4);

  @override
  Future<void> update(WidgetSnapshot snapshot) async {
    try {
      await systemChannel.invokeMethod<void>(
        'updateWidgets',
        payload(snapshot),
      );
    } on MissingPluginException {
      // A runner without widgets.
    } on PlatformException {
      // The widgets keep what they had; the next change tries again.
    }
  }

  /// [snapshot] as `WidgetStore.kt` reads it. Payloads stay out: the
  /// pictures are enough, and Wi‑Fi passwords are not copied into a second
  /// file.
  static Map<String, Object?> payload(WidgetSnapshot snapshot) {
    Map<String, Object?> code(WidgetCode c) => <String, Object?>{
      'id': c.id,
      'title': c.title,
      'subtitle': c.subtitle,
      'format': c.format,
      'image': ?c.image,
      'time': ?c.time?.millisecondsSinceEpoch,
    };
    return <String, Object?>{
      'mine': <Map<String, Object?>>[
        for (final WidgetCode c in snapshot.mine) code(c),
      ],
      'recent': <Map<String, Object?>>[
        for (final WidgetCode c in snapshot.recent) code(c),
      ],
      'historyLocked': snapshot.historyLocked,
    };
  }
}

/// What the iOS widgets read: the favourite code, which is the first of My
/// codes, and the first few of My codes. The text of a code goes to the
/// favourite only; the rest give their names.
@immutable
final class WidgetShelf {
  WidgetShelf(List<WidgetCode> mine)
    : json = _json(mine),
      pictures = <String, Uint8List>{
        for (final WidgetCode c in mine)
          if (c.image case final Uint8List png) pictureName(c): png,
      };

  /// The shelf as the widget extension reads it
  /// (ios/Runner/WidgetShelf.swift).
  final String json;

  /// The pictures by their names in the widgets' folder.
  final Map<String, Uint8List> pictures;

  /// The PNG's name of [code] in the widgets' folder.
  static String pictureName(WidgetCode code) => '${code.id}.png';

  static String _json(List<WidgetCode> mine) {
    Map<String, Object?> code(WidgetCode c, {required bool text}) =>
        <String, Object?>{
          'id': c.id,
          'title': c.title,
          'kind': c.kind,
          if (text) 'format': c.format,
          if (text) 'text': c.text,
          if (c.image != null) 'picture': pictureName(c),
        };
    return jsonEncode(<String, Object?>{
      'favourite': mine.isEmpty ? null : code(mine.first, text: true),
      'mine': <Map<String, Object?>>[
        for (final WidgetCode c in mine) code(c, text: false),
      ],
    });
  }

  @override
  bool operator ==(Object other) =>
      other is WidgetShelf &&
      other.json == json &&
      other.pictures.length == pictures.length &&
      pictures.entries.every(
        (MapEntry<String, Uint8List> e) =>
            listEquals(other.pictures[e.key], e.value),
      );

  @override
  int get hashCode => Object.hash(json, Object.hashAllUnordered(pictures.keys));
}

/// The iOS widgets on the Home Screen and the Lock Screen: the first four
/// of My codes, the first two drawn (the small widget shows one, the medium
/// two), as a [WidgetShelf] that goes into the App Group through
/// `zxscanner/widgets` (ios/Runner/WidgetsChannel.swift). They show no
/// History, so the lock changes nothing here. Without the group (the Apple
/// team lacks it) the runner keeps nothing and the widgets show their
/// placeholders.
class IosHomeWidgets implements HomeWidgets {
  IosHomeWidgets([this._channel = const MethodChannel('zxscanner/widgets')]);

  final MethodChannel _channel;

  /// What the widgets were given last, to skip writing the same again.
  WidgetShelf? _given;

  @override
  bool get supported => true;

  @override
  WidgetNeeds get needs => const WidgetNeeds(mine: 4, drawn: 2);

  @override
  Future<void> update(WidgetSnapshot snapshot) async {
    final WidgetShelf shelf = WidgetShelf(
      snapshot.mine.take(needs.mine!).toList(),
    );
    if (shelf == _given) {
      return;
    }
    try {
      await _channel.invokeMethod<Object?>('update', <String, Object?>{
        'shelf': shelf.json,
        'pictures': shelf.pictures,
      });
      _given = shelf;
    } on MissingPluginException {
      // A runner without the channel.
    } on PlatformException {
      // The widgets keep what they had until the next change.
    }
  }
}

/// No widgets: other systems, tests.
class NoHomeWidgets implements HomeWidgets {
  const NoHomeWidgets();

  @override
  bool get supported => false;

  @override
  WidgetNeeds get needs => const WidgetNeeds(mine: 0, drawn: 0);

  @override
  Future<void> update(WidgetSnapshot snapshot) async {}
}

/// The widgets of this system; tests put a fake in its place.
final Provider<HomeWidgets> homeWidgetsProvider = Provider<HomeWidgets>(
  (Ref ref) => switch (kIsWeb ? null : defaultTargetPlatform) {
    TargetPlatform.android => const AndroidHomeWidgets(),
    TargetPlatform.iOS => IosHomeWidgets(),
    _ => const NoHomeWidgets(),
  },
);
