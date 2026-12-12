import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/platform/login_item.dart';

const MethodChannel _channel = MethodChannel('zxscanner/desktop');

/// A runner that records the calls and answers each with [reply].
List<MethodCall> _runner(Object? Function(MethodCall call) reply) {
  final List<MethodCall> calls = <MethodCall>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_channel, (MethodCall call) async {
        calls.add(call);
        return reply(call);
      });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null),
  );
  return calls;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ChannelLoginItem item = ChannelLoginItem();

  test('reads each state the runner tells', () async {
    for (final LoginItemState state in LoginItemState.values) {
      _runner((_) => <String, Object?>{'available': true, 'state': state.name});
      expect(await item.state(), state);
    }
  });

  test('not available: macOS before 13, or a runner without it', () async {
    _runner((_) => <String, Object?>{'available': false, 'state': 'off'});
    expect(await item.state(), isNull);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    expect(await item.state(), isNull);
  });

  test('set sends the switch and reads where it stands then', () async {
    final List<MethodCall> calls = _runner(
      (_) => <String, Object?>{'available': true, 'state': 'needsApproval'},
    );
    expect(await item.set(on: true), LoginItemState.needsApproval);
    expect(calls.single.method, 'setLogin');
    expect(calls.single.arguments, true);
  });

  test('openSystemSettings asks the runner', () async {
    final List<MethodCall> calls = _runner((_) => null);
    await item.openSystemSettings();
    expect(calls.single.method, 'loginSettings');
  });

  test('an unknown state reads as off', () async {
    _runner((_) => <String, Object?>{'available': true, 'state': 'later'});
    expect(await item.state(), LoginItemState.off);
  });
}
