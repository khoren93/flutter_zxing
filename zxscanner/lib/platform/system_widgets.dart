import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One of My codes as the widgets show it.
@immutable
final class WidgetCode {
  const WidgetCode({
    required this.id,
    required this.title,
    required this.kind,
    required this.format,
    required this.text,
    this.picture,
  });

  /// The id of its History row: `zxscanner://mine/<id>` opens it.
  final String id;

  /// Its name under the code.
  final String title;

  /// The app's kind of content, for an icon: `url`, `wifi`…
  final String kind;

  /// The library's name of the format, such as `qrCode`.
  final String format;

  /// What the code holds.
  final String text;

  /// The code drawn as the app draws it (PNG), for the widgets that show
  /// it; `null` for a code that cannot be drawn.
  final Uint8List? picture;

  /// The PNG's name in the widgets' folder.
  String get pictureName => '$id.png';

  @override
  bool operator ==(Object other) =>
      other is WidgetCode &&
      other.id == id &&
      other.title == title &&
      other.kind == kind &&
      other.format == format &&
      other.text == text &&
      listEquals(other.picture, picture);

  @override
  int get hashCode => Object.hash(
    id,
    title,
    kind,
    format,
    text,
    picture == null ? null : Object.hashAll(picture!),
  );
}

/// What the widgets get: the favourite code, which is the first of My
/// codes, and the first few of My codes. The text of a code goes to the
/// favourite only; the rest give their names.
@immutable
final class WidgetShelf {
  const WidgetShelf(this.mine);

  /// My codes in their order.
  final List<WidgetCode> mine;

  /// The small widget's code.
  WidgetCode? get favourite => mine.isEmpty ? null : mine.first;

  /// The shelf as the widget extension reads it
  /// (ios/Runner/WidgetShelf.swift).
  String toJson() {
    Map<String, Object?> code(WidgetCode c, {required bool text}) =>
        <String, Object?>{
          'id': c.id,
          'title': c.title,
          'kind': c.kind,
          if (text) 'format': c.format,
          if (text) 'text': c.text,
          if (c.picture != null) 'picture': c.pictureName,
        };
    return jsonEncode(<String, Object?>{
      'favourite': switch (favourite) {
        final WidgetCode c => code(c, text: true),
        null => null,
      },
      'mine': <Map<String, Object?>>[
        for (final WidgetCode c in mine) code(c, text: false),
      ],
    });
  }

  /// The pictures by their names in the widgets' folder.
  Map<String, Uint8List> get pictures => <String, Uint8List>{
    for (final WidgetCode c in mine)
      if (c.picture case final Uint8List png) c.pictureName: png,
  };

  @override
  bool operator ==(Object other) =>
      other is WidgetShelf && listEquals(other.mine, mine);

  @override
  int get hashCode => Object.hashAll(mine);
}

/// The data of the app's widgets on the Home Screen and the Lock Screen:
/// written for them to read, and emptied while History has its lock on.
abstract interface class SystemWidgets {
  /// Whether this system has widgets that read it.
  bool get supported;

  /// Gives the widgets [shelf] and redraws them.
  Future<void> update(WidgetShelf shelf);

  /// Takes everything from the widgets: they show a way into the app.
  Future<void> clear();
}

/// No widgets to feed.
class NoSystemWidgets implements SystemWidgets {
  const NoSystemWidgets();

  @override
  bool get supported => false;

  @override
  Future<void> update(WidgetShelf shelf) async {}

  @override
  Future<void> clear() async {}
}

/// iOS: the shelf goes into the App Group through `zxscanner/widgets`
/// (ios/Runner/WidgetsChannel.swift). Without the group (the Apple team
/// lacks it) the runner keeps nothing and the widgets show their
/// placeholders.
class ChannelSystemWidgets implements SystemWidgets {
  const ChannelSystemWidgets([
    this._channel = const MethodChannel('zxscanner/widgets'),
  ]);

  final MethodChannel _channel;

  @override
  bool get supported => true;

  @override
  Future<void> update(WidgetShelf shelf) => _call('update', <String, Object?>{
    'shelf': shelf.toJson(),
    'pictures': shelf.pictures,
  });

  @override
  Future<void> clear() => _call('clear');

  Future<void> _call(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<Object?>(method, arguments);
    } on MissingPluginException {
      // A runner without the channel.
    } on PlatformException {
      // The widgets keep what they had until the next change.
    }
  }
}

/// The widgets of this system; tests put a fake in its place.
final Provider<SystemWidgets> systemWidgetsProvider = Provider<SystemWidgets>(
  (Ref ref) => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
      ? const ChannelSystemWidgets()
      : const NoSystemWidgets(),
);
