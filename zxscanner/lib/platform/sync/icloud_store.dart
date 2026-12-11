import 'package:flutter/services.dart';

import '../../data/sync/sync_format.dart';
import '../../data/sync/sync_store.dart';

/// iCloud on iPhone, iPad and Mac: the app's files in its iCloud
/// container, through a platform channel.
///
/// The container is the build's: `ZXS_ICLOUD` in `ios/Flutter/ICloud.xcconfig`
/// and `macos/Runner/Configs/ICloud.xcconfig` signs the app with it and
/// names it in Info.plist. A build without it, or without the native side,
/// says the place is not set up. The channel `zxscanner/icloud_sync`
/// (`ios/Runner/ICloudSync.swift`) takes:
/// - `container` → the container's id, or null when the build has none;
/// - `available` → bool: signed in to iCloud with iCloud Drive on;
/// - `list` → `[{name, modified (ms since epoch)}]`;
/// - `read` `{name}` → String;
/// - `write` `{name, text}`;
/// - `remove` `{name}`.
///
/// Errors carry the code `gone` (the file is missing), `notSetUp`,
/// `signedOut`, `offline`, `full` or `failed`.
class ICloudSyncStore implements SyncStore {
  ICloudSyncStore({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('zxscanner/icloud_sync');

  final MethodChannel _channel;
  Future<String?>? _container;
  String? _known;

  /// The container's id once [load] answered; `null` before or without one.
  String? get container => _known;

  /// Whether this build names a container; `false` until [load] answered.
  bool get configured => _known?.isNotEmpty ?? false;

  /// Asks the native side for the build's container, once; answers
  /// [configured].
  Future<bool> load() async {
    _known = await (_container ??= _askContainer());
    return configured;
  }

  Future<String?> _askContainer() async {
    try {
      return await _channel.invokeMethod<String>('container');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Whether iCloud can be used now: signed in with iCloud Drive on.
  /// Throws [SyncException] with [SyncProblem.notSetUp] in a build without
  /// a container.
  Future<bool> available() async =>
      await _call<bool>('available', const <String, Object?>{}) ?? false;

  @override
  Future<List<SyncFile>> list() async {
    final List<Object?> files =
        await _call<List<Object?>>('list', const <String, Object?>{}) ??
        const <Object?>[];
    return <SyncFile>[
      for (final Object? f in files)
        if (f case final Map<Object?, Object?> m when m['name'] is String)
          SyncFile(
            id: m['name']! as String,
            name: m['name']! as String,
            modified: switch (m['modified']) {
              final int ms => DateTime.fromMillisecondsSinceEpoch(
                ms,
                isUtc: true,
              ),
              _ => null,
            },
          ),
    ];
  }

  @override
  Future<String> read(SyncFile file) async =>
      await _call<String>('read', <String, Object?>{'name': file.name}) ?? '';

  @override
  Future<void> write(String name, String text) =>
      _call<void>('write', <String, Object?>{'name': name, 'text': text});

  @override
  Future<void> remove(SyncFile file) async {
    try {
      await _call<void>('remove', <String, Object?>{'name': file.name});
    } on SyncFileGone {
      return;
    }
  }

  Future<T?> _call<T>(String method, Map<String, Object?> args) async {
    if (!await load()) {
      throw const SyncException(SyncProblem.notSetUp);
    }
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      throw const SyncException(SyncProblem.notSetUp, 'no native side');
    } on PlatformException catch (e) {
      throw switch (e.code) {
        'gone' => SyncFileGone('${args['name']}'),
        'notSetUp' => SyncException(SyncProblem.notSetUp, e.message),
        'signedOut' => SyncException(SyncProblem.signedOut, e.message),
        'full' => SyncException(SyncProblem.full, e.message),
        'offline' => SyncException(SyncProblem.offline, e.message),
        _ => SyncException(SyncProblem.failed, e.message),
      };
    }
  }
}
