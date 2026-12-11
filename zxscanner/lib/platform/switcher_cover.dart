import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'system_channel.dart';

/// Covers the app's picture in the system's app switcher (iOS) or Recents
/// (Android 13 and later) while History is locked, so a glance at the
/// switcher shows no codes.
abstract interface class SwitcherCover {
  /// Whether this system can cover the picture.
  bool get supported;

  /// Covers the picture from now on, or stops.
  Future<void> set({required bool hide});
}

/// [SwitcherCover] over the app's own channel `zxscanner/system`.
class ChannelSwitcherCover implements SwitcherCover {
  const ChannelSwitcherCover([this._channel = systemChannel]);

  final MethodChannel _channel;

  @override
  bool get supported => true;

  @override
  Future<void> set({required bool hide}) async {
    try {
      await _channel.invokeMethod<void>('hideInSwitcher', <String, Object?>{
        'hide': hide,
      });
    } on PlatformException {
      // The switcher shows the picture, as it did before.
    } on MissingPluginException {
      // An older runner.
    }
  }
}

/// No switcher to cover: computers show their windows live, the web has
/// none of its own.
class NoSwitcherCover implements SwitcherCover {
  const NoSwitcherCover();

  @override
  bool get supported => false;

  @override
  Future<void> set({required bool hide}) async {}
}

/// The cover of this system; tests replace it.
final Provider<SwitcherCover> switcherCoverProvider = Provider<SwitcherCover>(
  (Ref ref) =>
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.iOS ||
              defaultTargetPlatform == TargetPlatform.android)
      ? const ChannelSwitcherCover()
      : const NoSwitcherCover(),
);
