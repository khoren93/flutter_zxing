import 'dart:async';

import 'package:flutter/services.dart';

import 'host/host.dart' as host;
import 'scan_sounds.dart';
import 'tone.dart';

/// Writes a temporary file; see [host.writeTempFile].
typedef TempWriter = Future<String?> Function(String name, Uint8List bytes);

/// Plays the [ScanSound]s, made once as WAV files and handed to the
/// system ahead of the first scan so they start at once: the runners keep
/// them ready over `zxscanner/system` (AVAudioPlayer on iOS and macOS,
/// a static AudioTrack on Android, PlaySound on Windows); Linux plays the
/// files with the sound server's player (`paplay`, `pw-play` or `aplay`);
/// browsers play the samples through Web Audio. Where none of these works
/// the system's alert sound plays instead.
class ScanSoundPlayer {
  ScanSoundPlayer({
    required this._platform,
    required this._isWeb,
    required this._channel,
    required this._runCommand,
    this._writeTemp = host.writeTempFile,
  });

  final TargetPlatform _platform;
  final bool _isWeb;
  final MethodChannel _channel;
  final Future<host.CommandRun?> Function(String, List<String>) _runCommand;
  final TempWriter _writeTemp;

  Future<void>? _loading;
  bool _ready = false;

  /// Whether the runner holds the sounds.
  bool _native = false;

  /// The sound files, on Linux.
  final Map<ScanSound, String> _files = <ScanSound, String>{};

  /// The players Linux tries, in turn, until one is there.
  static const List<List<String>> _linuxPlayers = <List<String>>[
    <String>['paplay'],
    <String>['pw-play'],
    <String>['aplay', '-q'],
  ];
  int _linuxPlayer = 0;

  /// Makes the sounds and hands them to the system; once.
  Future<void> prepare() => _loading ??= _load();

  Future<void> _load() async {
    try {
      if (_isWeb) {
        return;
      }
      if (_platform == TargetPlatform.linux) {
        for (final ScanSound sound in ScanSound.values) {
          final String? path = await _writeTemp(
            'scan-${sound.name}.wav',
            scanSoundWav(sound),
          );
          if (path != null) {
            _files[sound] = path;
          }
        }
        return;
      }
      await _channel.invokeMethod<void>('loadSounds', <String, Object?>{
        'rate': scanSoundRate,
        'header': wavHeaderSize,
        'sounds': <String, Uint8List>{
          for (final ScanSound sound in ScanSound.values)
            sound.name: scanSoundWav(sound),
        },
      });
      _native = true;
    } on Exception {
      // An older runner, or none: the alert sound plays instead.
    } finally {
      _ready = true;
    }
  }

  /// Plays [sound] now; the first time, as soon as it is ready.
  void play(ScanSound sound) {
    if (_isWeb) {
      playTone(sound);
      return;
    }
    if (_ready) {
      unawaited(_play(sound));
    } else {
      unawaited(prepare().then((_) => _play(sound)));
    }
  }

  Future<void> _play(ScanSound sound) async {
    if (_native) {
      try {
        await _channel.invokeMethod<void>('playSound', <String, Object?>{
          'name': sound.name,
        });
      } on Exception {
        // Nothing to play it with: silence, as the scan goes on.
      }
      return;
    }
    if (_files[sound] case final String path) {
      while (_linuxPlayer < _linuxPlayers.length) {
        final List<String> player = _linuxPlayers[_linuxPlayer];
        final host.CommandRun? run = await _runCommand(player.first, <String>[
          ...player.skip(1),
          path,
        ]);
        if (run != null) {
          return;
        }
        _linuxPlayer++;
      }
    }
    await SystemSound.play(SystemSoundType.alert);
  }
}
