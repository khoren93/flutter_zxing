import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/platform/host/host.dart' as host;
import 'package:zxscanner/platform/scan_sound_player.dart';
import 'package:zxscanner/platform/scan_sounds.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel('test/sounds');
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> calls;
  late List<String> alerts;

  setUp(() {
    calls = <MethodCall>[];
    alerts = <String>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform, (
      MethodCall call,
    ) async {
      if (call.method == 'SystemSound.play') {
        alerts.add('${call.arguments}');
      }
      return null;
    });
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(channel, null)
      ..setMockMethodCallHandler(SystemChannels.platform, null);
  });

  ScanSoundPlayer player(
    TargetPlatform platform, {
    Future<host.CommandRun?> Function(String, List<String>)? run,
    TempWriter? writeTemp,
  }) => ScanSoundPlayer(
    platform: platform,
    isWeb: false,
    channel: channel,
    runCommand: run ?? (String p, List<String> a) async => null,
    writeTemp: writeTemp ?? (String name, Uint8List bytes) async => null,
  );

  test('the runner gets every sound once, then plays them by name', () async {
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      calls.add(call);
      return null;
    });
    final ScanSoundPlayer sounds = player(TargetPlatform.iOS);
    // Played before it was ready: it plays once the sounds are loaded.
    sounds.play(ScanSound.chirp);
    await sounds.prepare();
    await sounds.prepare();
    await pumpEventQueue();
    sounds.play(ScanSound.buzz);
    await pumpEventQueue();

    expect(calls.map((MethodCall c) => c.method), <String>[
      'loadSounds',
      'playSound',
      'playSound',
    ]);
    final Map<Object?, Object?> load =
        calls.first.arguments as Map<Object?, Object?>;
    expect(load['rate'], scanSoundRate);
    expect(load['header'], wavHeaderSize);
    final Map<Object?, Object?> wavs = load['sounds']! as Map<Object?, Object?>;
    expect(
      wavs.keys,
      unorderedEquals(ScanSound.values.map((ScanSound s) => s.name)),
    );
    expect(wavs['classic'], scanSoundWav(ScanSound.classic));
    expect(
      calls
          .skip(1)
          .map(
            (MethodCall c) => (c.arguments as Map<Object?, Object?>)['name'],
          ),
      <String>['chirp', 'buzz'],
    );
    expect(alerts, isEmpty);
  });

  test('a runner without the sounds plays the alert sound', () async {
    final ScanSoundPlayer sounds = player(TargetPlatform.android);
    await sounds.prepare();
    sounds.play(ScanSound.classic);
    await pumpEventQueue();
    expect(alerts, <String>['SystemSoundType.alert']);
  });

  test('Linux plays the files with the first player there', () async {
    final Map<String, Uint8List> files = <String, Uint8List>{};
    final List<String> runs = <String>[];
    final ScanSoundPlayer sounds = player(
      TargetPlatform.linux,
      writeTemp: (String name, Uint8List bytes) async {
        files[name] = bytes;
        return '/tmp/$name';
      },
      run: (String program, List<String> args) async {
        runs.add(<String>[program, ...args].join(' '));
        return program == 'paplay' ? null : (exitCode: 0, output: '');
      },
    );
    await sounds.prepare();
    expect(files, hasLength(ScanSound.values.length));
    expect(files['scan-blip.wav'], scanSoundWav(ScanSound.blip));

    sounds.play(ScanSound.blip);
    await pumpEventQueue();
    sounds.play(ScanSound.soft);
    await pumpEventQueue();
    expect(runs, <String>[
      'paplay /tmp/scan-blip.wav',
      'pw-play /tmp/scan-blip.wav',
      'pw-play /tmp/scan-soft.wav',
    ]);
    expect(alerts, isEmpty);
  });

  test('Linux without a player plays the alert sound', () async {
    final ScanSoundPlayer sounds = player(
      TargetPlatform.linux,
      writeTemp: (String name, Uint8List bytes) async => '/tmp/$name',
    );
    sounds.play(ScanSound.classic);
    await pumpEventQueue();
    expect(alerts, <String>['SystemSoundType.alert']);
  });
}
