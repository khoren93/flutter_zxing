import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where Open at login stands.
enum LoginItemState {
  /// The app does not start at login.
  off,

  /// The app starts at login, quietly: no window while its icon is on.
  on,

  /// macOS: registered, but the user has still to allow it in System
  /// Settings › Login Items.
  needsApproval,

  /// Windows, the Store package: Windows itself turns it on or off, in
  /// Settings › Apps › Startup; the app cannot tell which.
  bySystem,
}

/// Open at login (board ZxsSettingsDesktop): macOS 13 and later through
/// SMAppService, Windows through the Run key of the user (a plain build) or
/// the package's startup task (the Store package), Linux through an XDG
/// autostart entry (the Background portal in Flatpak). A launch at login
/// starts without a window when the menu bar or tray icon is on.
abstract interface class LoginItem {
  /// Where it stands; `null` where this system cannot start the app at
  /// login: phones, the web, macOS before 13.
  Future<LoginItemState?> state();

  /// Turns it on or off; tells where it stands then.
  Future<LoginItemState> set({required bool on});

  /// Opens the place in the system's settings where the user allows it
  /// ([LoginItemState.needsApproval], [LoginItemState.bySystem]).
  Future<void> openSystemSettings();
}

/// The runners' part, over `zxscanner/desktop` (with the menu bar item,
/// lib/platform/desktop_menu.dart): `login` answers
/// `{available, state}`, `setLogin` takes a bool and answers the same,
/// `loginSettings` opens the system's settings.
class ChannelLoginItem implements LoginItem {
  const ChannelLoginItem();

  static const MethodChannel _channel = MethodChannel('zxscanner/desktop');

  /// The runner's reply: `null` when it is not available.
  static LoginItemState? _read(Object? reply) => switch (reply) {
    {'available': true, 'state': final String state} =>
      LoginItemState.values
              .where((LoginItemState s) => s.name == state)
              .firstOrNull ??
          LoginItemState.off,
    _ => null,
  };

  @override
  Future<LoginItemState?> state() async {
    try {
      return _read(await _channel.invokeMethod<Object?>('login'));
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<LoginItemState> set({required bool on}) async =>
      _read(await _channel.invokeMethod<Object?>('setLogin', on)) ??
      LoginItemState.off;

  @override
  Future<void> openSystemSettings() =>
      _channel.invokeMethod<void>('loginSettings');
}

/// No login item: phones and the web.
class NoLoginItem implements LoginItem {
  const NoLoginItem();

  @override
  Future<LoginItemState?> state() async => null;

  @override
  Future<LoginItemState> set({required bool on}) async => LoginItemState.off;

  @override
  Future<void> openSystemSettings() async {}
}

/// The login item of this system; tests put a fake in its place.
final Provider<LoginItem> loginItemProvider = Provider<LoginItem>(
  (Ref ref) =>
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.macOS ||
              defaultTargetPlatform == TargetPlatform.windows ||
              defaultTargetPlatform == TargetPlatform.linux)
      ? const ChannelLoginItem()
      : const NoLoginItem(),
);
