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
/// white on a dark rounded square (a circle when [round]), drawn at 256 px.
@immutable
class SignLogoImage extends ImageProvider<SignLogoImage> {
  const SignLogoImage(this.sign, {this.round = false});

  final LogoSign sign;
  final bool round;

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
        Radius.circular(round ? _side / 2 : _side * 0.24),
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
      other is SignLogoImage && other.sign == sign && other.round == round;

  @override
  int get hashCode => Object.hash(sign, round);
}

/// The user's picture as a logo, cut into a circle when [round] (an
/// avatar). Equal by its bytes, so a design read again draws the same
/// image without loading it twice.
@immutable
class PictureLogoImage extends ImageProvider<PictureLogoImage> {
  PictureLogoImage(this.bytes, {this.round = false})
    : _hash = Object.hashAll(bytes);

  final Uint8List bytes;
  final bool round;
  final int _hash;

  @override
  Future<PictureLogoImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<PictureLogoImage>(this);

  @override
  ImageStreamCompleter loadImage(
    PictureLogoImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_load(decode));

  Future<ImageInfo> _load(ImageDecoderCallback decode) async {
    final ui.Codec codec = await decode(
      await ui.ImmutableBuffer.fromUint8List(bytes),
    );
    final ui.Image image = (await codec.getNextFrame()).image;
    codec.dispose();
    if (!round) {
      return ImageInfo(image: image);
    }
    // The middle square of the picture, in a circle.
    final int side = image.width < image.height ? image.width : image.height;
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Rect out = Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble());
    Canvas(recorder)
      ..clipPath(Path()..addOval(out))
      ..drawImageRect(
        image,
        Rect.fromLTWH(
          (image.width - side) / 2,
          (image.height - side) / 2,
          side.toDouble(),
          side.toDouble(),
        ),
        out,
        Paint()..filterQuality = FilterQuality.high,
      );
    final ui.Image circle = await recorder.endRecording().toImage(side, side);
    image.dispose();
    return ImageInfo(image: circle);
  }

  @override
  bool operator ==(Object other) =>
      other is PictureLogoImage &&
      other._hash == _hash &&
      other.round == round &&
      listEquals(other.bytes, bytes);

  @override
  int get hashCode => Object.hash(_hash, round);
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
