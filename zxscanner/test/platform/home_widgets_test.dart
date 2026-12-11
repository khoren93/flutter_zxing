import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/platform/home_widgets.dart';
import 'package:zxscanner/platform/system_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final WidgetSnapshot snapshot = WidgetSnapshot(
    mine: <WidgetCode>[
      WidgetCode(
        id: 'id-1',
        title: 'Studio 5G',
        subtitle: 'Wi‑Fi network',
        kind: 'wifi',
        format: 'qrCode',
        text: 'WIFI:S:Studio 5G;T:WPA;P:secret;;',
        image: Uint8List.fromList(<int>[1, 2, 3]),
      ),
    ],
    recent: <WidgetCode>[
      WidgetCode(
        id: 'id-2',
        title: 'pub.dev',
        subtitle: 'Link ×2',
        kind: 'url',
        format: 'qrCode',
        text: 'https://pub.dev',
        time: DateTime.utc(2026, 12, 6, 9),
      ),
    ],
    historyLocked: false,
  );

  test('Android: update sends the snapshot over zxscanner/system', () async {
    final List<MethodCall> calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(systemChannel, (MethodCall call) async {
          calls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(systemChannel, null),
    );

    await const AndroidHomeWidgets().update(snapshot);

    expect(calls.single.method, 'updateWidgets');
    final Map<Object?, Object?> sent =
        calls.single.arguments as Map<Object?, Object?>;
    expect(sent['historyLocked'], false);
    final Map<Object?, Object?> mine =
        (sent['mine']! as List<Object?>).single! as Map<Object?, Object?>;
    expect(mine['id'], 'id-1');
    expect(mine['title'], 'Studio 5G');
    expect(mine['subtitle'], 'Wi‑Fi network');
    expect(mine['format'], 'qrCode');
    expect(mine['image'], <int>[1, 2, 3]);
    // No payloads leave the app: a Wi‑Fi password stays in the database.
    expect(mine.containsKey('payload'), isFalse);
    expect(mine.containsKey('text'), isFalse);
    expect(mine.values, isNot(contains(contains('secret'))));
    expect(mine.containsKey('time'), isFalse);
    final Map<Object?, Object?> recent =
        (sent['recent']! as List<Object?>).single! as Map<Object?, Object?>;
    expect(recent['time'], DateTime.utc(2026, 12, 6, 9).millisecondsSinceEpoch);
    expect(recent.containsKey('image'), isFalse);
  });

  test('Android: a runner without widgets is no error', () async {
    // No handler on the channel: MissingPluginException inside.
    await const AndroidHomeWidgets().update(snapshot);
  });

  test('Android: a failing runner is no error', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          systemChannel,
          (MethodCall call) async => throw PlatformException(code: 'io'),
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(systemChannel, null),
    );
    await const AndroidHomeWidgets().update(snapshot);
  });

  group('iOS', () {
    const MethodChannel channel = MethodChannel('zxscanner/widgets');
    late List<MethodCall> calls;

    setUp(() {
      calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            calls.add(call);
            return true;
          });
    });

    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    WidgetCode code(int i, {bool drawn = true}) => WidgetCode(
      id: 'id-$i',
      title: 'Code $i',
      subtitle: 'Link',
      kind: 'url',
      format: 'qrCode',
      text: 'https://example.com/$i',
      image: drawn ? Uint8List.fromList(<int>[i]) : null,
    );

    test('the shelf: the favourite with its text, the rest by name', () {
      final WidgetShelf shelf = WidgetShelf(<WidgetCode>[
        code(1),
        code(2),
        code(3, drawn: false),
      ]);
      expect(shelf.pictures.keys, <String>['id-1.png', 'id-2.png']);
      final Map<String, Object?> json =
          jsonDecode(shelf.json) as Map<String, Object?>;
      final Map<String, Object?> favourite =
          json['favourite']! as Map<String, Object?>;
      expect(favourite['id'], 'id-1');
      expect(favourite['title'], 'Code 1');
      expect(favourite['kind'], 'url');
      expect(favourite['format'], 'qrCode');
      expect(favourite['text'], 'https://example.com/1');
      expect(favourite['picture'], 'id-1.png');
      final List<Object?> list = json['mine']! as List<Object?>;
      expect(list, hasLength(3));
      // Only the favourite carries what a code holds.
      expect((list[1]! as Map<String, Object?>).containsKey('text'), isFalse);
      expect((list[1]! as Map<String, Object?>)['picture'], 'id-2.png');
      expect(
        (list[2]! as Map<String, Object?>).containsKey('picture'),
        isFalse,
      );
    });

    test('no My codes give an empty shelf', () {
      expect(
        jsonDecode(WidgetShelf(const <WidgetCode>[]).json),
        <String, Object?>{'favourite': null, 'mine': <Object?>[]},
      );
    });

    test('update writes the first four of My codes, and no History', () async {
      final IosHomeWidgets widgets = IosHomeWidgets();
      await widgets.update(
        WidgetSnapshot(
          mine: <WidgetCode>[for (int i = 1; i <= 5; i++) code(i)],
          recent: snapshot.recent,
          historyLocked: false,
        ),
      );
      expect(calls.single.method, 'update');
      final Map<Object?, Object?> args =
          calls.single.arguments as Map<Object?, Object?>;
      final Map<String, Object?> json =
          jsonDecode(args['shelf']! as String) as Map<String, Object?>;
      expect(
        (json['mine']! as List<Object?>).map(
          (Object? c) => (c! as Map<String, Object?>)['id'],
        ),
        <String>['id-1', 'id-2', 'id-3', 'id-4'],
      );
      expect(args['shelf'], isNot(contains('pub.dev')));
      expect((args['pictures']! as Map<Object?, Object?>).keys, hasLength(4));
    });

    test('writes again only when the shelf changes', () async {
      final IosHomeWidgets widgets = IosHomeWidgets();
      WidgetSnapshot of(List<WidgetCode> mine, {bool locked = false}) =>
          WidgetSnapshot(
            mine: mine,
            recent: const <WidgetCode>[],
            historyLocked: locked,
          );
      await widgets.update(of(<WidgetCode>[code(1)]));
      await widgets.update(of(<WidgetCode>[code(1)]));
      // The lock changes nothing on the shelf: My codes stay.
      await widgets.update(of(<WidgetCode>[code(1)], locked: true));
      expect(calls, hasLength(1));

      await widgets.update(of(<WidgetCode>[code(1), code(2)]));
      expect(calls, hasLength(2));
      expect(calls.every((MethodCall c) => c.method == 'update'), isTrue);
    });

    test('a runner without the channel is no error', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await IosHomeWidgets().update(snapshot);
    });
  });

  test('Android and iOS have widgets, each its own', () {
    for (final (TargetPlatform platform, Type? type)
        in <(TargetPlatform, Type?)>[
          (TargetPlatform.android, AndroidHomeWidgets),
          (TargetPlatform.iOS, IosHomeWidgets),
          (TargetPlatform.macOS, null),
          (TargetPlatform.windows, null),
          (TargetPlatform.linux, null),
        ]) {
      debugDefaultTargetPlatformOverride = platform;
      try {
        final ProviderContainer c = ProviderContainer.test();
        final HomeWidgets widgets = c.read(homeWidgetsProvider);
        expect(widgets.supported, type != null);
        if (type != null) {
          expect(widgets.runtimeType, type);
        }
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }
  });

  test('Android needs every one of My codes and four of History; iOS four '
      'of My codes, two drawn', () {
    final WidgetNeeds android = const AndroidHomeWidgets().needs;
    expect((android.mine, android.drawn, android.recent), (null, null, 4));
    final WidgetNeeds ios = IosHomeWidgets().needs;
    expect((ios.mine, ios.drawn, ios.recent), (4, 2, 0));
  });
}
