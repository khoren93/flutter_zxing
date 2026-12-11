import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/settings.dart';
import '../../platform/device_lock.dart';

/// How long the app may be away before History locks again.
enum LockAfter {
  immediately(Duration.zero),
  minute(Duration(minutes: 1)),
  minutes5(Duration(minutes: 5)),
  minutes15(Duration(minutes: 15)),
  hour(Duration(hours: 1));

  const LockAfter(this.away);

  /// The time away that locks History.
  final Duration away;
}

/// The lock of History (Settings › Privacy and lock, board
/// ZxsSettingsPrivacy).
@immutable
final class LockSettings {
  const LockSettings({
    this.on = false,
    this.after = LockAfter.minute,
    this.hideInSwitcher = true,
  });

  /// History asks for Face ID, Touch ID, a fingerprint, Windows Hello or
  /// the device's passcode. Off by default.
  final bool on;

  /// How long the app may be away before History locks again.
  final LockAfter after;

  /// While the lock is on, the system's app switcher shows the app covered.
  final bool hideInSwitcher;

  LockSettings copyWith({bool? on, LockAfter? after, bool? hideInSwitcher}) =>
      LockSettings(
        on: on ?? this.on,
        after: after ?? this.after,
        hideInSwitcher: hideInSwitcher ?? this.hideInSwitcher,
      );

  @override
  bool operator ==(Object other) =>
      other is LockSettings &&
      other.on == on &&
      other.after == after &&
      other.hideInSwitcher == hideInSwitcher;

  @override
  int get hashCode => Object.hash(on, after, hideInSwitcher);
}

/// The lock of History; kept between launches.
///
/// Whatever shows History outside its own pages must leave it out while
/// [LockSettings.on]: the menu bar's recent codes do (DesktopMenuHost), and
/// so do Spotlight and the widgets' Recent (SystemSurfacesHost, which also
/// says why the widgets keep My codes).
final NotifierProvider<LockSettingsNotifier, LockSettings>
lockSettingsProvider = NotifierProvider<LockSettingsNotifier, LockSettings>(
  LockSettingsNotifier.new,
);

/// Holds the [LockSettings].
class LockSettingsNotifier extends StoredNotifier<LockSettings> {
  LockSettingsNotifier() : super('lock', const LockSettings());

  @override
  LockSettings decode(Object json) {
    final Map<String, Object?> map = (json as Map<Object?, Object?>)
        .cast<String, Object?>();
    const LockSettings d = LockSettings();
    return LockSettings(
      on: readBool(map, 'on', d.on),
      after: LockAfter.values.asNameMap()[map['after']] ?? d.after,
      hideInSwitcher: readBool(map, 'hideInSwitcher', d.hideInSwitcher),
    );
  }

  @override
  Object encode(LockSettings value) => <String, Object?>{
    'on': value.on,
    'after': value.after.name,
    'hideInSwitcher': value.hideInSwitcher,
  };

  /// Locks History or not. The page asks the owner first
  /// ([LockSession.unlock]).
  void setOn(bool on) => save(state.copyWith(on: on));

  /// Locks History again after [after] away.
  void setAfter(LockAfter after) => save(state.copyWith(after: after));

  /// Covers the app in the system's app switcher while the lock is on.
  void setHideInSwitcher(bool hide) =>
      save(state.copyWith(hideInSwitcher: hide));
}

/// Whether the system's app switcher shows the app covered now: while the
/// lock is on and the owner wants it.
final Provider<bool> hideInSwitcherProvider = Provider<bool>(
  (Ref ref) => ref.watch(
    lockSettingsProvider.select((LockSettings s) => s.on && s.hideInSwitcher),
  ),
);

/// How this device checks its owner, or `null` when it cannot; checked
/// again each time the app comes back, as the user may have set a
/// passcode meanwhile.
final FutureProvider<LockMethod?> lockMethodProvider =
    FutureProvider<LockMethod?>(
      (Ref ref) => ref.watch(deviceLockProvider).method(),
    );

/// Whether History is locked now: the lock is on, the device can check its
/// owner, and the owner has not unlocked it since the app was last away
/// for long. While the device is still being asked, History stays locked.
final Provider<bool> historyLockedProvider = Provider<bool>((Ref ref) {
  if (!ref.watch(lockSettingsProvider.select((LockSettings s) => s.on))) {
    return false;
  }
  final AsyncValue<LockMethod?> method = ref.watch(lockMethodProvider);
  if (method.hasValue && method.value == null) {
    // No lock on this device any more: History cannot be kept shut.
    return false;
  }
  return !ref.watch(lockSessionProvider).unlocked;
});

/// Where the owner is with the lock in this run of the app.
@immutable
final class LockSessionState {
  const LockSessionState({
    this.unlocked = false,
    this.unlocking = false,
    this.last,
  });

  /// The owner unlocked History, and the app has not been away for long
  /// since.
  final bool unlocked;

  /// The system's prompt is open.
  final bool unlocking;

  /// How the last unlock ended, to say why History is still locked.
  final UnlockResult? last;
}

/// The lock's state in this run: unlocked by the owner, locked again after
/// [LockSettings.after] away (hidden or in the background; a prompt over
/// the app does not count).
final NotifierProvider<LockSession, LockSessionState> lockSessionProvider =
    NotifierProvider<LockSession, LockSessionState>(LockSession.new);

/// Holds the [LockSessionState] and watches the app go away and come back.
class LockSession extends Notifier<LockSessionState> {
  DateTime? _awayAt;

  @override
  LockSessionState build() {
    final AppLifecycleListener listener = AppLifecycleListener(
      onStateChange: _changed,
    );
    ref.onDispose(listener.dispose);
    return const LockSessionState();
  }

  void _changed(AppLifecycleState app) {
    switch (app) {
      case AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        // The system's own passcode screen hides the app on Android.
        if (!state.unlocking) {
          _awayAt ??= clock.now();
        }
      case AppLifecycleState.resumed:
        final DateTime? away = _awayAt;
        _awayAt = null;
        if (away == null) {
          return;
        }
        ref.invalidate(lockMethodProvider);
        final Duration after = ref.read(lockSettingsProvider).after.away;
        if (state.unlocked && clock.now().difference(away) >= after) {
          state = const LockSessionState();
        }
      case AppLifecycleState.inactive:
        break;
    }
  }

  /// Asks the system to check the owner; History opens when it does.
  Future<UnlockResult> unlock(UnlockTexts texts) async {
    if (state.unlocking) {
      return UnlockResult.cancelled;
    }
    state = LockSessionState(unlocked: state.unlocked, unlocking: true);
    final UnlockResult result = await ref
        .read(deviceLockProvider)
        .unlock(texts);
    if (!ref.mounted) {
      return result;
    }
    _awayAt = null;
    state = LockSessionState(
      unlocked: state.unlocked || result == UnlockResult.unlocked,
      last: result,
    );
    if (result == UnlockResult.unavailable) {
      ref.invalidate(lockMethodProvider);
    }
    return result;
  }
}
