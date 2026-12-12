import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/platform/desktop_menu.dart';

const MethodChannel _channel = MethodChannel('zxscanner/desktop');

const DesktopMenuTexts _texts = DesktopMenuTexts(
  scanArea: 'Scan an area of the screen',
  readClipboard: 'Read the clipboard',
  webcam: 'Scan with the webcam',
  recent: 'Recent · click to copy',
  myCodes: 'My codes',
  open: 'Open ZXScanner',
  settings: 'Settings',
  quit: 'Quit',
  scanAreaKeys: 'Ctrl+Alt+S',
  clipboardKeys: 'Ctrl+Alt+V',
  noKeys: 'Ctrl+Alt+S and Ctrl+Alt+V work only in an X11 session',
);

/// A runner that records the calls and answers `show` with [status].
List<MethodCall> _runner({Object? status}) {
  final List<MethodCall> calls = <MethodCall>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_channel, (MethodCall call) async {
        calls.add(call);
        return call.method == 'show' ? status : null;
      });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null),
  );
  return calls;
}

/// A call from the runner, as a click in the tray or a key sends it.
Future<void> _fromRunner(String method, Object? arguments) async {
  final Completer<void> done = Completer<void>();
  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(
        _channel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall(method, arguments),
        ),
        (_) => done.complete(),
      );
  await done.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('show sends every text and reads what the system gave', () async {
    final List<MethodCall> calls = _runner(
      status: <String, Object?>{'tray': true, 'keys': false},
    );
    final DesktopMenuStatus status = await ChannelDesktopMenu().show(_texts);
    expect(status.tray, isTrue);
    expect(status.keys, isFalse);
    final Map<Object?, Object?> sent =
        calls.single.arguments as Map<Object?, Object?>;
    expect(sent['scanArea'], 'Scan an area of the screen');
    expect(sent['recent'], 'Recent · click to copy');
    expect(sent['settings'], 'Settings');
    expect(sent['myCodes'], 'My codes');
    expect(sent['scanAreaKeys'], 'Ctrl+Alt+S');
    expect(sent['clipboardKeys'], 'Ctrl+Alt+V');
    expect(sent['noKeys'], startsWith('Ctrl+Alt+S'));
  });

  test('setIcon sends whether the icon is on', () async {
    final List<MethodCall> calls = _runner();
    await ChannelDesktopMenu().setIcon(on: false);
    expect(calls.single.method, 'icon');
    expect(calls.single.arguments, false);
  });

  test('a runner without a reply has the item and the keys', () async {
    _runner();
    final DesktopMenuStatus status = await ChannelDesktopMenu().show(
      const DesktopMenuTexts(
        scanArea: 'Scan Screen Area',
        readClipboard: 'Read Clipboard',
        webcam: 'Webcam…',
        recent: 'Recent · click to copy',
        myCodes: 'My Codes',
        open: 'Open ZXScanner',
        settings: 'Settings…',
        quit: 'Quit ZXScanner',
      ),
    );
    expect(status.tray, isTrue);
    expect(status.keys, isTrue);
  });

  test('a Linux runner without AppIndicator says there is no tray', () async {
    _runner(status: <String, Object?>{'tray': false, 'keys': true});
    final DesktopMenuStatus status = await ChannelDesktopMenu().show(_texts);
    expect(status.tray, isFalse);
    expect(status.keys, isTrue);
  });

  test('recent codes and notifications go to the runner', () async {
    final List<MethodCall> calls = _runner();
    final ChannelDesktopMenu menu = ChannelDesktopMenu();
    await menu.setRecent(const <RecentCode>[
      RecentCode(title: 'pub.dev', text: 'https://pub.dev'),
    ]);
    await menu.notify(title: 'pub.dev', body: 'Saved to History', codeId: '7');
    expect(calls.map((MethodCall c) => c.method), <String>['recent', 'notify']);
    expect(calls.first.arguments, <Object?>[
      <Object?, Object?>{'title': 'pub.dev', 'text': 'https://pub.dev'},
    ]);
    expect(calls.last.arguments, <Object?, Object?>{
      'title': 'pub.dev',
      'body': 'Saved to History',
      'id': '7',
    });
  });

  test('My codes go to the runner, a click on one comes back', () async {
    final List<MethodCall> calls = _runner();
    final ChannelDesktopMenu menu = ChannelDesktopMenu();
    final List<String> opened = <String>[];
    final StreamSubscription<String> s = menu.mineOpened.listen(opened.add);
    addTearDown(s.cancel);
    await menu.setMine(const <MenuCode>[
      MenuCode(id: '3', title: 'Home Wi‑Fi'),
    ]);
    expect(calls.single.method, 'mine');
    expect(calls.single.arguments, <Object?>[
      <Object?, Object?>{'id': '3', 'title': 'Home Wi‑Fi'},
    ]);
    await _fromRunner('openMine', '3');
    await pumpEventQueue();
    expect(opened, <String>['3']);
  });

  test(
    'the tray and the keys ask for commands, a click opens a code',
    () async {
      _runner();
      final ChannelDesktopMenu menu = ChannelDesktopMenu();
      final List<DesktopCommand> commands = <DesktopCommand>[];
      final List<String> opened = <String>[];
      final StreamSubscription<DesktopCommand> a = menu.commands.listen(
        commands.add,
      );
      final StreamSubscription<String> b = menu.opened.listen(opened.add);
      addTearDown(() async {
        await a.cancel();
        await b.cancel();
      });

      await _fromRunner('command', 'screenArea');
      await _fromRunner('command', 'settings');
      await _fromRunner('command', 'unknown');
      await _fromRunner('open', '42');
      await pumpEventQueue();
      expect(commands, <DesktopCommand>[
        DesktopCommand.screenArea,
        DesktopCommand.settings,
      ]);
      expect(opened, <String>['42']);
    },
  );

  test('macOS, Windows and Linux have the menu; phones do not', () {
    try {
      for (final TargetPlatform platform in TargetPlatform.values) {
        debugDefaultTargetPlatformOverride = platform;
        final ProviderContainer c = ProviderContainer();
        final bool desktop =
            platform == TargetPlatform.macOS ||
            platform == TargetPlatform.windows ||
            platform == TargetPlatform.linux;
        expect(
          c.read(desktopMenuProvider).supported,
          desktop,
          reason: '$platform',
        );
        c.dispose();
      }
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  test('no menu tells the app so', () async {
    expect(await const NoDesktopMenu().show(_texts), DesktopMenuStatus.none);
  });
}
