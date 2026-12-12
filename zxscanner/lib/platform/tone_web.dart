import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'scan_sounds.dart';

web.AudioContext? _context;
final Map<ScanSound, web.AudioBuffer> _buffers = <ScanSound, web.AudioBuffer>{};

/// Plays [sound] through Web Audio from its samples, without a sound file.
void playTone(ScanSound sound) {
  final web.AudioContext context = _context ??= web.AudioContext();
  final web.AudioBuffer buffer = _buffers[sound] ??= _buffer(context, sound);
  final web.AudioBufferSourceNode source = context.createBufferSource()
    ..buffer = buffer
    ..connect(context.destination);
  source.start();
}

web.AudioBuffer _buffer(web.AudioContext context, ScanSound sound) {
  final Float32List samples = Float32List.fromList(scanSoundSamples(sound));
  final web.AudioBuffer buffer = context.createBuffer(
    1,
    samples.length,
    scanSoundRate,
  );
  buffer.copyToChannel(samples.toJS, 0);
  return buffer;
}
