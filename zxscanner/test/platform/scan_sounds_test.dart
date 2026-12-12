import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/platform/scan_sounds.dart';

void main() {
  String ascii(Uint8List b, int at) =>
      String.fromCharCodes(b.sublist(at, at + 4));

  test('a WAV file is 16-bit mono PCM with a 44-byte header', () {
    final Uint8List wav = wavBytes(<double>[0, 0.5, -0.5, 1]);
    final ByteData b = ByteData.sublistView(wav);
    expect(wav, hasLength(wavHeaderSize + 8));
    expect(ascii(wav, 0), 'RIFF');
    expect(b.getUint32(4, Endian.little), wav.length - 8);
    expect(ascii(wav, 8), 'WAVE');
    expect(ascii(wav, 12), 'fmt ');
    expect(b.getUint16(20, Endian.little), 1, reason: 'PCM');
    expect(b.getUint16(22, Endian.little), 1, reason: 'mono');
    expect(b.getUint32(24, Endian.little), scanSoundRate);
    expect(b.getUint32(28, Endian.little), scanSoundRate * 2);
    expect(b.getUint16(32, Endian.little), 2);
    expect(b.getUint16(34, Endian.little), 16);
    expect(ascii(wav, 36), 'data');
    expect(b.getUint32(40, Endian.little), 8);
    expect(
      <int>[for (int i = 0; i < 4; i++) b.getInt16(44 + i * 2, Endian.little)],
      <int>[0, 16384, -16384, 32767],
    );
  });

  test('each sound lasts as long as its notes', () {
    int ms(ScanSound s) => scanSoundSamples(s).length * 1000 ~/ scanSoundRate;
    expect(ms(ScanSound.classic), 100);
    expect(ms(ScanSound.soft), 140);
    expect(ms(ScanSound.chirp), 90);
    expect(ms(ScanSound.twice), 155);
    expect(ms(ScanSound.blip), 35);
    expect(ms(ScanSound.buzz), 330);
    for (final ScanSound sound in ScanSound.values) {
      expect(
        scanSoundWav(sound),
        hasLength(wavHeaderSize + scanSoundSamples(sound).length * 2),
      );
      expect(scanSoundWav(sound).length, lessThan(32 * 1024), reason: '$sound');
    }
  });

  test('no sound clips: the loudest sample is the peak', () {
    for (final ScanSound sound in ScanSound.values) {
      final Float64List samples = scanSoundSamples(sound);
      double peak = 0;
      for (final double v in samples) {
        peak = v.abs() > peak ? v.abs() : peak;
      }
      expect(peak, closeTo(scanSoundPeak, 1e-9), reason: '$sound');
    }
  });

  test(
    'each sound starts and ends at silence, rising and falling smoothly',
    () {
      for (final ScanSound sound in ScanSound.values) {
        final Float64List s = scanSoundSamples(sound);
        expect(s.first, 0, reason: '$sound starts');
        expect(s.last.abs(), lessThan(1e-9), reason: '$sound ends');
        // The first and last millisecond stay well under the peak.
        const int ms = scanSoundRate ~/ 1000;
        for (int i = 0; i < ms ~/ 2; i++) {
          expect(s[i].abs(), lessThan(0.2), reason: '$sound at $i');
          expect(
            s[s.length - 1 - i].abs(),
            lessThan(0.2),
            reason: '$sound end',
          );
        }
      }
    },
  );

  test('Settings offers every sound but the buzz', () {
    expect(ScanSound.choices, isNot(contains(ScanSound.buzz)));
    expect(ScanSound.choices.first, ScanSound.classic);
    expect(ScanSound.choices, hasLength(ScanSound.values.length - 1));
  });
}
