import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One History entry as the system's search shows it. A tapped result
/// opens `zxscanner://result/<id>`.
@immutable
final class SearchEntry {
  const SearchEntry({
    required this.id,
    required this.title,
    this.description = '',
    this.keywords = const <String>[],
  });

  /// The id of the entry's code.
  final String id;

  /// The line the result shows.
  final String title;

  /// The lines under it.
  final String description;

  /// More words that find it: its tags and folder.
  final List<String> keywords;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'title': title,
    'description': description,
    'keywords': keywords,
  };

  @override
  bool operator ==(Object other) =>
      other is SearchEntry &&
      other.id == id &&
      other.title == title &&
      other.description == description &&
      listEquals(other.keywords, keywords);

  @override
  int get hashCode =>
      Object.hash(id, title, description, Object.hashAll(keywords));

  @override
  String toString() => 'SearchEntry($id, $title)';
}

/// The system's search over History: Spotlight on iOS. What it holds is
/// all on the device, but anyone holding the unlocked phone can search it,
/// so nothing is indexed while History has its lock on.
abstract interface class SystemSearch {
  /// Whether this system has one.
  bool get supported;

  /// Adds or updates [entries]; with [replace], everything indexed before
  /// goes first.
  Future<void> index(List<SearchEntry> entries, {bool replace = false});

  /// Takes the entries [ids] out.
  Future<void> remove(List<String> ids);

  /// Takes every entry out.
  Future<void> removeAll();
}

/// No search of the system to put History into.
class NoSystemSearch implements SystemSearch {
  const NoSystemSearch();

  @override
  bool get supported => false;

  @override
  Future<void> index(List<SearchEntry> entries, {bool replace = false}) async {}

  @override
  Future<void> remove(List<String> ids) async {}

  @override
  Future<void> removeAll() async {}
}

/// Spotlight through `zxscanner/spotlight` (ios/Runner/SpotlightChannel.swift).
class ChannelSystemSearch implements SystemSearch {
  const ChannelSystemSearch([
    this._channel = const MethodChannel('zxscanner/spotlight'),
  ]);

  final MethodChannel _channel;

  @override
  bool get supported => true;

  @override
  Future<void> index(List<SearchEntry> entries, {bool replace = false}) {
    if (entries.isEmpty && !replace) {
      return Future<void>.value();
    }
    return _call('index', <String, Object?>{
      'entries': <Map<String, Object?>>[
        for (final SearchEntry e in entries) e.toMap(),
      ],
      'replace': replace,
    });
  }

  @override
  Future<void> remove(List<String> ids) => ids.isEmpty
      ? Future<void>.value()
      : _call('remove', <String, Object?>{'ids': ids});

  @override
  Future<void> removeAll() => _call('removeAll');

  /// The index is the system's: a failure leaves it as it was, and the
  /// next change of History tries again.
  Future<void> _call(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<Object?>(method, arguments);
    } on MissingPluginException {
      // A runner without the channel.
    } on PlatformException {
      // See above.
    }
  }
}

/// The search of this system; tests put a fake in its place.
final Provider<SystemSearch> systemSearchProvider = Provider<SystemSearch>(
  (Ref ref) => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
      ? const ChannelSystemSearch()
      : const NoSystemSearch(),
);
