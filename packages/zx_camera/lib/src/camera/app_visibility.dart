import 'package:flutter/widgets.dart';

/// Whether the app is in the background: none of its windows is shown.
final class AppVisibility with WidgetsBindingObserver {
  AppVisibility._();

  /// Of this app.
  static final AppVisibility instance = AppVisibility._();

  final List<VoidCallback> _listeners = [];

  /// Whether anyone listens.
  @visibleForTesting
  bool get hasListeners => _listeners.isNotEmpty;

  /// Whether the app is in the background.
  bool get isHidden => switch (WidgetsBinding.instance.lifecycleState) {
    AppLifecycleState.hidden ||
    AppLifecycleState.paused ||
    AppLifecycleState.detached => true,
    AppLifecycleState.inactive || AppLifecycleState.resumed || null => false,
  };

  /// Whether the user has the app in front: shown, and on a computer the
  /// window with the focus.
  bool get isInFront =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  /// Calls [listener] when [isHidden] or [isInFront] may have changed.
  void addListener(VoidCallback listener) {
    if (_listeners.isEmpty) {
      WidgetsBinding.instance.addObserver(this);
    }
    _listeners.add(listener);
  }

  /// Does not call [listener] any more.
  void removeListener(VoidCallback listener) {
    if (_listeners.remove(listener) && _listeners.isEmpty) {
      WidgetsBinding.instance.removeObserver(this);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    for (final listener in _listeners.toList()) {
      listener();
    }
  }
}
