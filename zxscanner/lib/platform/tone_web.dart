import 'package:web/web.dart' as web;

web.AudioContext? _context;

/// A short tone made by Web Audio, without a sound file: high for a code
/// taken, low for one refused or flagged.
void playTone({required bool good}) {
  final web.AudioContext context = _context ??= web.AudioContext();
  final web.OscillatorNode tone = context.createOscillator();
  final web.GainNode volume = context.createGain();
  tone.frequency.value = good ? 1760 : 440;
  volume.gain.value = 0.06;
  tone
    ..connect(volume)
    ..start();
  volume.connect(context.destination);
  tone.stop(context.currentTime + (good ? 0.07 : 0.18));
}
