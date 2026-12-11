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
        format: 'qrCode',
        image: Uint8List.fromList(<int>[1, 2, 3]),
      ),
    ],
    recent: <WidgetCode>[
      WidgetCode(
        id: 'id-2',
        title: 'pub.dev',
        subtitle: 'Link ×2',
        format: 'qrCode',
        time: DateTime.utc(2026, 12, 6, 9),
      ),
    ],
    historyLocked: false,
  );

  test('update sends the snapshot over zxscanner/system', () async {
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

    await const ChannelHomeWidgets().update(snapshot);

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
    expect(mine.containsKey('time'), isFalse);
    final Map<Object?, Object?> recent =
        (sent['recent']! as List<Object?>).single! as Map<Object?, Object?>;
    expect(recent['time'], DateTime.utc(2026, 12, 6, 9).millisecondsSinceEpoch);
    expect(recent.containsKey('image'), isFalse);
  });

  test('a runner without widgets is no error', () async {
    // No handler on the channel: MissingPluginException inside.
    await const ChannelHomeWidgets().update(snapshot);
  });

  test('a failing runner is no error', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          systemChannel,
          (MethodCall call) async => throw PlatformException(code: 'io'),
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(systemChannel, null),
    );
    await const ChannelHomeWidgets().update(snapshot);
  });

  test('only Android has widgets', () {
    for (final (TargetPlatform platform, bool supported)
        in <(TargetPlatform, bool)>[
          (TargetPlatform.android, true),
          (TargetPlatform.iOS, false),
          (TargetPlatform.macOS, false),
          (TargetPlatform.windows, false),
        ]) {
      debugDefaultTargetPlatformOverride = platform;
      try {
        final ProviderContainer c = ProviderContainer.test();
        expect(c.read(homeWidgetsProvider).supported, supported);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }
  });
}
