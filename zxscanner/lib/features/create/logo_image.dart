import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIconData;

import '../../ui/icons.dart';
import 'code_design.dart';

/// The icon of a built-in logo.
ScannerIconData signIcon(LogoSign sign) => switch (sign) {
  LogoSign.wifi => ZxIcons.wifi,
  LogoSign.link => ZxIcons.link,
  LogoSign.phone => ZxIcons.phone,
  LogoSign.mail => ZxIcons.mail,
};

/// A built-in logo as a picture for `BarcodeLogo`: the app's line icon,
/// white on a dark rounded square, drawn at 256 px.
@immutable
class SignLogoImage extends ImageProvider<SignLogoImage> {
  const SignLogoImage(this.sign);

  final LogoSign sign;

  static const double _side = 256;

  @override
  Future<SignLogoImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<SignLogoImage>(this);

  @override
  ImageStreamCompleter loadImage(
    SignLogoImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_draw());

  Future<ImageInfo> _draw() async {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, _side, _side),
        const Radius.circular(_side * 0.24),
      ),
      Paint()..color = const Color(0xFF0E1218),
    );
    final ScannerIconData icon = signIcon(sign);
    // The 24-unit icon box, inset so the lines keep clear of the edge.
    const double scale = _side * 0.62 / 24;
    canvas
      ..translate(_side * 0.19, _side * 0.19)
      ..scale(scale);
    canvas.drawPath(
      svgPath(icon.stroke),
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final ui.Image image = await recorder.endRecording().toImage(
      _side.toInt(),
      _side.toInt(),
    );
    return ImageInfo(image: image);
  }

  @override
  bool operator ==(Object other) =>
      other is SignLogoImage && other.sign == sign;

  @override
  int get hashCode => sign.hashCode;
}

/// SVG path data with M, L, H, V, A, C, Q and Z (and their relative
/// forms), as the app's icons are written.
Path svgPath(String data) {
  final Path path = Path();
  final Iterable<RegExpMatch> tokens = RegExp(
    r'[MLHVACQZmlhvacqz]|-?(?:\d+\.?\d*|\.\d+)(?:[eE]-?\d+)?',
  ).allMatches(data);
  final List<String> t = <String>[for (final RegExpMatch m in tokens) m[0]!];
  int i = 0;
  String command = 'M';
  Offset current = Offset.zero;
  Offset start = Offset.zero;
  double next() => double.parse(t[i++]);
  bool number() => i < t.length && !RegExp('[A-Za-z]').hasMatch(t[i]);
  while (i < t.length) {
    if (!number()) {
      command = t[i++];
      if (command == 'Z' || command == 'z') {
        path.close();
        current = start;
        continue;
      }
    }
    final bool rel = command == command.toLowerCase();
    Offset point(double x, double y) =>
        rel ? current + Offset(x, y) : Offset(x, y);
    switch (command.toUpperCase()) {
      case 'M':
        current = point(next(), next());
        start = current;
        path.moveTo(current.dx, current.dy);
        // Pairs after a move are lines.
        command = rel ? 'l' : 'L';
      case 'L':
        current = point(next(), next());
        path.lineTo(current.dx, current.dy);
      case 'H':
        final double x = next();
        current = Offset(rel ? current.dx + x : x, current.dy);
        path.lineTo(current.dx, current.dy);
      case 'V':
        final double y = next();
        current = Offset(current.dx, rel ? current.dy + y : y);
        path.lineTo(current.dx, current.dy);
      case 'C':
        final Offset a = point(next(), next());
        final Offset b = point(next(), next());
        current = point(next(), next());
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, current.dx, current.dy);
      case 'Q':
        final Offset a = point(next(), next());
        current = point(next(), next());
        path.quadraticBezierTo(a.dx, a.dy, current.dx, current.dy);
      case 'A':
        final double rx = next();
        final double ry = next();
        final double rotation = next();
        final bool large = next() != 0;
        final bool sweep = next() != 0;
        current = point(next(), next());
        path.arcToPoint(
          current,
          radius: Radius.elliptical(rx, ry),
          rotation: rotation,
          largeArc: large,
          clockwise: sweep,
        );
      default:
        // An unknown command: skip its number.
        i++;
    }
  }
  return path;
}
