import 'dart:math' as math;
import 'dart:typed_data';

/// The sounds a scan plays, made in code rather than kept as files.
enum ScanSound {
  /// A shop scanner's beep: 2.9 kHz, a tenth of a second, bright.
  classic,

  /// A low, round beep: 1.2 kHz, pure.
  soft,

  /// A tone gliding up from 1.8 to 3.2 kHz.
  chirp,

  /// Two short bright beeps.
  twice,

  /// A very short tick-like beep.
  blip,

  /// A low double buzz, for a code refused or flagged; not offered as a
  /// choice.
  buzz;

  /// The sounds Settings offers for a code taken.
  static const List<ScanSound> choices = <ScanSound>[
    classic,
    soft,
    chirp,
    twice,
    blip,
  ];
}

/// The sample rate of every scan sound.
const int scanSoundRate = 44100;

/// The loudest a scan sound gets, of full scale: loud enough to hear over a
/// shop, with room left so nothing clips.
const double scanSoundPeak = 0.8;

/// One stretch of a sound: a tone from [hz] to [toHz], or silence when
/// [hz] is 0.
final class _Note {
  const _Note(this.hz, this.ms, {double? toHz, this.attackMs = 4})
    : toHz = toHz ?? hz;

  const _Note.rest(this.ms) : hz = 0, toHz = 0, attackMs = 0;

  final double hz;
  final double toHz;
  final int ms;
  final int attackMs;
}

/// How [sound] is made: its notes, how many odd harmonics each tone has
/// (1 is a pure sine; more sound like a square wave, kept under the
/// Nyquist limit) and how long each tone fades out.
({List<_Note> notes, int harmonics, int releaseMs}) _recipe(ScanSound sound) =>
    switch (sound) {
      ScanSound.classic => (
        notes: const <_Note>[_Note(2900, 100)],
        harmonics: 3,
        releaseMs: 12,
      ),
      ScanSound.soft => (
        notes: const <_Note>[_Note(1200, 140, attackMs: 8)],
        harmonics: 1,
        releaseMs: 50,
      ),
      ScanSound.chirp => (
        notes: const <_Note>[_Note(1800, 90, toHz: 3200)],
        harmonics: 1,
        releaseMs: 15,
      ),
      ScanSound.twice => (
        notes: const <_Note>[_Note(2700, 55), _Note.rest(45), _Note(2700, 55)],
        harmonics: 3,
        releaseMs: 10,
      ),
      ScanSound.blip => (
        notes: const <_Note>[_Note(2400, 35, attackMs: 2)],
        harmonics: 1,
        releaseMs: 12,
      ),
      ScanSound.buzz => (
        notes: const <_Note>[
          _Note(330, 130, attackMs: 6),
          _Note.rest(70),
          _Note(330, 130, attackMs: 6),
        ],
        harmonics: 5,
        releaseMs: 20,
      ),
    };

/// The samples of [sound], from -1 to 1 at [scanSoundRate]: each tone
/// fades in and out on a raised cosine, so it starts and ends at silence
/// without a click, and the loudest sample is [scanSoundPeak].
Float64List scanSoundSamples(ScanSound sound) {
  final ({List<_Note> notes, int harmonics, int releaseMs}) r = _recipe(sound);
  int count(int ms) => (scanSoundRate * ms / 1000).round();
  final Float64List out = Float64List(
    r.notes.fold(0, (int sum, _Note n) => sum + count(n.ms)),
  );
  const double nyquist = scanSoundRate / 2;
  int at = 0;
  for (final _Note note in r.notes) {
    final int n = count(note.ms);
    if (note.hz > 0) {
      final int attack = math.min(count(note.attackMs), n ~/ 3);
      final int release = math.min(count(r.releaseMs), n ~/ 2);
      double phase = 0;
      for (int i = 0; i < n; i++) {
        final double hz = note.hz + (note.toHz - note.hz) * i / n;
        double value = 0;
        for (int k = 0; k < r.harmonics; k++) {
          final int h = 2 * k + 1;
          if (hz * h < nyquist * 0.9) {
            value += math.sin(phase * h) / h;
          }
        }
        out[at + i] = value * _envelope(i, n, attack, release);
        phase += 2 * math.pi * hz / scanSoundRate;
      }
    }
    at += n;
  }
  double peak = 0;
  for (final double v in out) {
    peak = math.max(peak, v.abs());
  }
  if (peak > 0) {
    for (int i = 0; i < out.length; i++) {
      out[i] = out[i] / peak * scanSoundPeak;
    }
  }
  return out;
}

/// 0 at the first and last sample of a tone of [n] samples, rising over
/// [attack] and falling over [release] samples.
double _envelope(int i, int n, int attack, int release) {
  if (attack > 0 && i < attack) {
    return 0.5 - 0.5 * math.cos(math.pi * i / attack);
  }
  final int left = n - 1 - i;
  if (release > 0 && left < release) {
    return 0.5 - 0.5 * math.cos(math.pi * left / release);
  }
  return 1;
}

/// The size of the header [wavBytes] writes.
const int wavHeaderSize = 44;

/// [samples], from -1 to 1, as a 16-bit mono PCM WAV file at [rate].
Uint8List wavBytes(List<double> samples, {int rate = scanSoundRate}) {
  final int dataSize = samples.length * 2;
  final ByteData b = ByteData(wavHeaderSize + dataSize);
  void ascii(int at, String text) {
    for (int i = 0; i < text.length; i++) {
      b.setUint8(at + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  b.setUint32(4, 36 + dataSize, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  b
    ..setUint32(16, 16, Endian.little) // the fmt chunk's size
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * 2, Endian.little) // bytes a second
    ..setUint16(32, 2, Endian.little) // bytes a frame
    ..setUint16(34, 16, Endian.little); // bits a sample
  ascii(36, 'data');
  b.setUint32(40, dataSize, Endian.little);
  for (int i = 0; i < samples.length; i++) {
    final int v = (samples[i].clamp(-1.0, 1.0) * 32767).round();
    b.setInt16(wavHeaderSize + i * 2, v, Endian.little);
  }
  return b.buffer.asUint8List();
}

/// [sound] as a WAV file.
Uint8List scanSoundWav(ScanSound sound) => wavBytes(scanSoundSamples(sound));
