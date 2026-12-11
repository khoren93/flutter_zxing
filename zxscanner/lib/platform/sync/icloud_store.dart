import 'package:flutter/services.dart';

import '../../data/sync/sync_format.dart';
import '../../data/sync/sync_store.dart';

/// iCloud on iPhone, iPad and Mac: the app's files in its iCloud
/// container, through a platform channel.
///
/// The native side is not written yet: it needs the iCloud container,
/// which the Apple team must create, and the iCloud entitlement. Until
/// then every call meets [MissingPluginException] and Sync says the place
/// is not set up. The channel `zxscanner/icloud_sync` takes:
/// - `available` `{container}` → bool: signed in to iCloud with Drive on;
/// - `list` `{container}` → `[{name, modified (ms since epoch)}]`;
/// - `read` `{container, name}` → String; error code `gone` when missing;
/// - `write` `{container, name, text}`;
/// - `remove` `{container, name}`.
///
/// Errors with code `signedOut` or `full` map to those problems.
class ICloudSyncStore implements SyncStore {
  ICloudSyncStore({String? container, MethodChannel? channel})
    : container = container ?? _buildContainer,
      _channel = channel ?? const MethodChannel('zxscanner/icloud_sync');

  /// `--dart-define=ZXS_ICLOUD_CONTAINER=iCloud.…`; empty until the
  /// container exists.
  static const String _buildContainer = String.fromEnvironment(
    'ZXS_ICLOUD_CONTAINER',
  );

  /// The container's id.
  final String container;
  final MethodChannel _channel;

  /// Whether this build names a container.
  bool get configured => container.isNotEmpty;

  /// Whether iCloud can be used now; `false` in a build without the
  /// native side.
  Future<bool> available() async {
    if (!configured) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>('available', <String, Object?>{
            'container': container,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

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
    if (!configured) {
      throw const SyncException(SyncProblem.notSetUp);
    }
    try {
      return await _channel.invokeMethod<T>(method, <String, Object?>{
        'container': container,
        ...args,
      });
    } on MissingPluginException {
      throw const SyncException(SyncProblem.notSetUp, 'no native side');
    } on PlatformException catch (e) {
      throw switch (e.code) {
        'gone' => SyncFileGone('${args['name']}'),
        'signedOut' => SyncException(SyncProblem.signedOut, e.message),
        'full' => SyncException(SyncProblem.full, e.message),
        'offline' => SyncException(SyncProblem.offline, e.message),
        _ => SyncException(SyncProblem.failed, e.message),
      };
    }
  }
}
