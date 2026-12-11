import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/platform/switcher_cover.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel('test/system');

  test('asks the runner to cover the app, and copes without one', () async {
    final List<MethodCall> calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          calls.add(call);
          return null;
        });
    const ChannelSwitcherCover cover = ChannelSwitcherCover(channel);
    await cover.set(hide: true);
    await cover.set(hide: false);
    expect(calls.map((MethodCall c) => c.method), <String>[
      'hideInSwitcher',
      'hideInSwitcher',
    ]);
    expect(
      calls.map(
        (MethodCall c) => (c.arguments as Map<Object?, Object?>)['hide'],
      ),
      <bool>[true, false],
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await cover.set(hide: true); // No runner: nothing breaks.
  });
}
