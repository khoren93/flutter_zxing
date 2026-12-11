import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:pasteboard/pasteboard.dart';
import 'package:url_launcher/url_launcher.dart';

import '../screen_area.dart';

/// The system's selection of an area of the screen, as a PNG.
Future<Uint8List?> pickScreenArea() async {
  if (Platform.isMacOS) {
    // Interactive, a selection only, without the shutter sound. macOS asks
    // once for Screen Recording; without it the picture shows only the
    // desktop.
    return _intoFile(
      (String path) => Process.run('/usr/sbin/screencapture', <String>[
        '-i',
        '-s',
        '-x',
        path,
      ]),
    );
  }
  if (Platform.isWindows) {
    return _snippingTool();
  }
  if (Platform.isLinux) {
    return _linux();
  }
  throw const ScreenAreaUnavailable();
}

/// Runs [capture] to write a picture into a new file; its bytes, `null`
/// when the tool wrote none (the user cancelled).
Future<Uint8List?> _intoFile(
  Future<Object?> Function(String path) capture,
) async {
  final Directory dir = await Directory.systemTemp.createTemp('zxs-area');
  try {
    final File file = File('${dir.path}${Platform.pathSeparator}area.png');
    await capture(file.path);
    if (!file.existsSync() || file.lengthSync() == 0) {
      return null;
    }
    return await file.readAsBytes();
  } finally {
    unawaited(dir.delete(recursive: true).then((_) {}, onError: (_) {}));
  }
}

/// The Snipping Tool's selection (`ms-screenclip:`) puts the picture on
/// the clipboard; it is new there once the user has selected. Waits a
/// minute at most.
Future<Uint8List?> _snippingTool() async {
  final Uint8List? before = await _clipboardImage();
  if (!await launchUrl(Uri.parse('ms-screenclip:'))) {
    throw const ScreenAreaUnavailable();
  }
  final DateTime end = DateTime.now().add(const Duration(minutes: 1));
  while (DateTime.now().isBefore(end)) {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final Uint8List? now = await _clipboardImage();
    if (now != null && !_same(now, before)) {
      return now;
    }
  }
  return null;
}

Future<Uint8List?> _clipboardImage() async {
  try {
    return await Pasteboard.image;
  } on Object {
    return null;
  }
}

bool _same(Uint8List a, Uint8List? b) {
  if (b == null || a.length != b.length) {
    return false;
  }
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

/// The first screenshot tool of the desktop that is installed, each with
/// its own way to select an area.
Future<Uint8List?> _linux() async {
  final bool wayland =
      (Platform.environment['WAYLAND_DISPLAY'] ?? '').isNotEmpty;
  final Map<String, List<String> Function(String path)> tools =
      <String, List<String> Function(String path)>{
        if (wayland && _installed('slurp'))
          'grim': (String p) => <String>[
            'sh',
            '-c',
            r'area=$(slurp) && grim -g "$area" "$1"',
            'sh',
            p,
          ],
        'spectacle': (String p) => <String>[
          'spectacle',
          '-r',
          '-b',
          '-n',
          '-o',
          p,
        ],
        'gnome-screenshot': (String p) => <String>[
          'gnome-screenshot',
          '-a',
          '-f',
          p,
        ],
        'flameshot': (String p) => <String>['flameshot', 'gui', '-p', p],
        if (!wayland) 'maim': (String p) => <String>['maim', '-s', p],
        if (!wayland) 'scrot': (String p) => <String>['scrot', '-s', p],
      };
  for (final MapEntry<String, List<String> Function(String)> tool
      in tools.entries) {
    if (!_installed(tool.key)) {
      continue;
    }
    return _intoFile((String path) {
      final List<String> command = tool.value(path);
      return Process.run(command.first, command.sublist(1));
    });
  }
  throw const ScreenAreaUnavailable();
}

/// Whether [name] is a program on the PATH.
bool _installed(String name) => (Platform.environment['PATH'] ?? '')
    .split(':')
    .any((String dir) => dir.isNotEmpty && File('$dir/$name').existsSync());
