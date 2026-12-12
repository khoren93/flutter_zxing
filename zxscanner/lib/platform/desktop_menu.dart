import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the menu bar item or the system-wide keys ask for.
enum DesktopCommand {
  /// Select an area of the screen and read it (⌥⌘S).
  screenArea,

  /// Read the picture on the clipboard (⌥⌘V).
  clipboard,

  /// Open the webcam page.
  webcam,

  /// Open the settings.
  settings,
}

/// The texts of the menu, in the app's language.
@immutable
final class DesktopMenuTexts {
  const DesktopMenuTexts({
    required this.scanArea,
    required this.readClipboard,
    required this.webcam,
    required this.recent,
    required this.myCodes,
    required this.open,
    required this.settings,
    required this.quit,
    this.scanAreaKeys,
    this.clipboardKeys,
    this.noKeys,
  });

  final String scanArea;
  final String readClipboard;
  final String webcam;

  /// The heading over the recent codes.
  final String recent;

  /// The submenu of My codes.
  final String myCodes;
  final String open;
  final String settings;
  final String quit;

  /// The system-wide keys written beside Scan Screen Area and Read
  /// Clipboard where the system does not draw them (Windows, Linux).
  final String? scanAreaKeys;
  final String? clipboardKeys;

  /// Said in the menu where system-wide keys cannot work (Linux on Wayland).
  final String? noKeys;

  Map<String, String> toMap() => <String, String>{
    'scanArea': scanArea,
    'readClipboard': readClipboard,
    'webcam': webcam,
    'recent': recent,
    'myCodes': myCodes,
    'open': open,
    'settings': settings,
    'quit': quit,
    if (scanAreaKeys case final String keys) 'scanAreaKeys': keys,
    if (clipboardKeys case final String keys) 'clipboardKeys': keys,
    if (noKeys case final String text) 'noKeys': text,
  };
}

/// What the system could give the menu: its item in the menu bar or the
/// tray, and the system-wide keys.
@immutable
final class DesktopMenuStatus {
  const DesktopMenuStatus({required this.tray, required this.keys});

  /// The reply of the runner to `show`; an empty reply means both.
  factory DesktopMenuStatus.fromReply(Object? reply) => switch (reply) {
    {'tray': final bool tray, 'keys': final bool keys} => DesktopMenuStatus(
      tray: tray,
      keys: keys,
    ),
    _ => const DesktopMenuStatus(tray: true, keys: true),
  };

  /// Neither: phones, the web.
  static const DesktopMenuStatus none = DesktopMenuStatus(
    tray: false,
    keys: false,
  );

  /// The item in the menu bar or the tray is there (on Linux it needs
  /// AppIndicator).
  final bool tray;

  /// The system-wide keys work (not on Linux under Wayland, nor where
  /// another app holds them).
  final bool keys;
}

/// A code of the menu's recent list: a click copies [text].
@immutable
final class RecentCode {
  const RecentCode({required this.title, required this.text});

  final String title;
  final String text;

  Map<String, String> toMap() => <String, String>{'title': title, 'text': text};
}

/// One of My codes in the menu's submenu: a click opens [id] full screen.
@immutable
final class MenuCode {
  const MenuCode({required this.id, required this.title});

  /// The code's id in History.
  final String id;
  final String title;

  Map<String, String> toMap() => <String, String>{'id': id, 'title': title};
}

/// The item in the menu bar (macOS) or the tray (Windows, Linux) with its
/// system-wide keys, and the notification after a scan from it (boards
/// `ZxsOsMenuBar` and `ZxsOsTray`). Where the system has none,
/// [supported] is off and the calls do nothing.
abstract interface class DesktopMenu {
  bool get supported;

  /// What the menu and the keys ask for.
  Stream<DesktopCommand> get commands;

  /// The code a notification opens, by its id in History.
  Stream<String> get opened;

  /// One of My codes picked in the menu, by its id in History.
  Stream<String> get mineOpened;

  /// Shows the item and turns on the keys; tells what of them the system
  /// gave. The item stays out while [setIcon] has it off.
  Future<DesktopMenuStatus> show(DesktopMenuTexts texts);

  /// Icon in the menu bar (the tray): on, the item shows and closing the
  /// window keeps the app running in it, with its keys; off, the item goes
  /// and closing the window quits. The keys work either way while the app
  /// runs. Sent before [show] too, so an icon that is off never flashes.
  Future<void> setIcon({required bool on});

  /// The last codes, newest first.
  Future<void> setRecent(List<RecentCode> codes);

  /// My codes, in their order; none hides the submenu.
  Future<void> setMine(List<MenuCode> codes);

  /// Tells what a scan from the menu found; a click opens [codeId].
  Future<void> notify({
    required String title,
    required String body,
    String? codeId,
  });
}

/// The menu bar item of macOS and the tray icon of Windows and Linux, drawn
/// by the runners (`macos/Runner/MainFlutterWindow.swift`,
/// `windows/runner/desktop_menu.cpp`, `linux/runner/desktop_menu.cc`) over
/// `zxscanner/desktop`.
class ChannelDesktopMenu implements DesktopMenu {
  ChannelDesktopMenu() {
    _channel.setMethodCallHandler(_handle);
  }

  static const MethodChannel _channel = MethodChannel('zxscanner/desktop');

  final StreamController<DesktopCommand> _commands =
      StreamController<DesktopCommand>.broadcast();
  final StreamController<String> _opened = StreamController<String>.broadcast();
  final StreamController<String> _mineOpened =
      StreamController<String>.broadcast();

  Future<Object?> _handle(MethodCall call) async {
    switch (call.method) {
      case 'command':
        final DesktopCommand? command = DesktopCommand.values
            .where((DesktopCommand c) => c.name == call.arguments)
            .firstOrNull;
        if (command != null) {
          _commands.add(command);
        }
      case 'open':
        if (call.arguments case final String id) {
          _opened.add(id);
        }
      case 'openMine':
        if (call.arguments case final String id) {
          _mineOpened.add(id);
        }
    }
    return null;
  }

  @override
  bool get supported => true;

  @override
  Stream<DesktopCommand> get commands => _commands.stream;

  @override
  Stream<String> get opened => _opened.stream;

  @override
  Stream<String> get mineOpened => _mineOpened.stream;

  @override
  Future<DesktopMenuStatus> show(DesktopMenuTexts texts) async =>
      DesktopMenuStatus.fromReply(
        await _channel.invokeMethod<Object?>('show', texts.toMap()),
      );

  @override
  Future<void> setIcon({required bool on}) =>
      _channel.invokeMethod<void>('icon', on);

  @override
  Future<void> setRecent(List<RecentCode> codes) => _channel.invokeMethod<void>(
    'recent',
    <Map<String, String>>[for (final RecentCode c in codes) c.toMap()],
  );

  @override
  Future<void> setMine(List<MenuCode> codes) => _channel.invokeMethod<void>(
    'mine',
    <Map<String, String>>[for (final MenuCode c in codes) c.toMap()],
  );

  @override
  Future<void> notify({
    required String title,
    required String body,
    String? codeId,
  }) => _channel.invokeMethod<void>('notify', <String, String?>{
    'title': title,
    'body': body,
    'id': codeId,
  });
}

/// No menu item: phones and the web.
class NoDesktopMenu implements DesktopMenu {
  const NoDesktopMenu();

  @override
  bool get supported => false;

  @override
  Stream<DesktopCommand> get commands => const Stream<DesktopCommand>.empty();

  @override
  Stream<String> get opened => const Stream<String>.empty();

  @override
  Stream<String> get mineOpened => const Stream<String>.empty();

  @override
  Future<DesktopMenuStatus> show(DesktopMenuTexts texts) async =>
      DesktopMenuStatus.none;

  @override
  Future<void> setIcon({required bool on}) async {}

  @override
  Future<void> setRecent(List<RecentCode> codes) async {}

  @override
  Future<void> setMine(List<MenuCode> codes) async {}

  @override
  Future<void> notify({
    required String title,
    required String body,
    String? codeId,
  }) async {}
}

/// The menu of this system; tests put a fake in its place.
final Provider<DesktopMenu> desktopMenuProvider = Provider<DesktopMenu>(
  (Ref ref) =>
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.macOS ||
              defaultTargetPlatform == TargetPlatform.windows ||
              defaultTargetPlatform == TargetPlatform.linux)
      ? ChannelDesktopMenu()
      : const NoDesktopMenu(),
);
