import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIconData;

import '../../ui/icons.dart';
import 'code_design.dart';

/// The glyph of a built-in logo, in a 24-unit box like the app's icons.
///
/// The services' glyphs are simple generic drawings made for this app (a
/// paper plane, a bubble with a handset, a camera outline…), not the
/// services' own logos: they only say which service a code opens.
ScannerIconData signIcon(LogoSign sign) => switch (sign) {
  LogoSign.wifi => ZxIcons.wifi,
  LogoSign.link => ZxIcons.link,
  LogoSign.web => ZxIcons.globe,
  LogoSign.phone => ZxIcons.phone,
  LogoSign.mail => ZxIcons.mail,
  LogoSign.message => ZxIcons.msg,
  LogoSign.location => ZxIcons.pin,
  LogoSign.contact => ZxIcons.user,
  LogoSign.payment => ZxIcons.wallet,
  LogoSign.calendar => ZxIcons.calendar,
  LogoSign.telegram => _SignGlyphs.telegram,
  LogoSign.whatsapp => _SignGlyphs.whatsapp,
  LogoSign.instagram => _SignGlyphs.instagram,
  LogoSign.facebook => _SignGlyphs.facebook,
  LogoSign.messenger => _SignGlyphs.messenger,
  LogoSign.viber => _SignGlyphs.viber,
  LogoSign.signal => _SignGlyphs.signal,
  LogoSign.x => _SignGlyphs.x,
  LogoSign.youtube => _SignGlyphs.youtube,
  LogoSign.tiktok => _SignGlyphs.tiktok,
  LogoSign.linkedin => _SignGlyphs.linkedin,
};

/// The glyphs of the services, drawn for the app.
abstract final class _SignGlyphs {
  /// A handset, inside the bubbles of the calling messengers.
  static const String _handset =
      'M9.2 8.3c.3-.4.8-.4 1.1 0l.8 1.3c.2.3.1.7-.1.9l-.5.5c.5 1.1 1.3 1.9 2.4 2.4l.5-.5c.2-.2.6-.3.9-.1l1.3.8c.4.3.4.8 0 1.1l-.6.6c-.6.6-1.5.7-2.2.3-1.9-1-3.3-2.4-4.3-4.3-.4-.7-.3-1.6.3-2.2z';

  /// A paper plane.
  static const ScannerIconData telegram = ScannerIconData(
    fill: 'M2.5 11.3L20.6 4.2C21.4 3.9 22.1 4.6 21.9 5.4L18.9 19.3C18.7 20.2 17.8 20.5 17.1 20L12.3 16.5L9.9 18.8C9.6 19.1 9.1 18.9 9.1 18.5V15.2L16.8 8.1L7.6 13.9L3.3 12.6C2.4 12.3 2.4 11.7 2.5 11.3Z',
  );

  /// A round bubble with a handset.
  static const ScannerIconData whatsapp = ScannerIconData(
    stroke: 'M12 3.5A8.5 8.5 0 1 1 7.75 19.36L3.5 20.5L4.64 16.25A8.5 8.5 0 0 1 12 3.5Z',
    fill: _handset,
  );

  /// A rounded square with a lens.
  static const ScannerIconData instagram = ScannerIconData(
    stroke: 'M7.5 3.5H16.5A4 4 0 0 1 20.5 7.5V16.5A4 4 0 0 1 16.5 20.5H7.5A4 4 0 0 1 3.5 16.5V7.5A4 4 0 0 1 7.5 3.5ZM8 12A4 4 0 1 0 16 12A4 4 0 1 0 8 12Z',
    fill: 'M16.4 6.6A1.1 1.1 0 1 0 16.4 8.8A1.1 1.1 0 1 0 16.4 6.6Z',
  );

  /// A lower-case f.
  static const ScannerIconData facebook = ScannerIconData(
    stroke: 'M15.5 3.5H14A3.5 3.5 0 0 0 10.5 7V20.5M7.5 11H15',
    strokeWidth: 2.2,
  );

  /// A bubble with a zigzag.
  static const ScannerIconData messenger = ScannerIconData(
    stroke: 'M12 3.5C16.7 3.5 20.5 7 20.5 11.5C20.5 16 16.7 19.5 12 19.5C11.1 19.5 10.3 19.4 9.5 19.1L6.5 20.5V17.6C4.6 16.1 3.5 13.9 3.5 11.5C3.5 7 7.3 3.5 12 3.5ZM7.5 13.5L10.5 10.5L13 12.5L16.5 9.5',
  );

  /// A square bubble with a handset.
  static const ScannerIconData viber = ScannerIconData(
    stroke: 'M12 3.5C17 3.5 20 5.5 20 11C20 16.5 17 18.5 12 18.5H11L8 21V18.2C5.3 17.3 4 15.4 4 11C4 5.5 7 3.5 12 3.5Z',
    fill: _handset,
  );

  /// A bubble in a dashed ring.
  static const ScannerIconData signal = ScannerIconData(
    stroke: 'M21.21 13.29A9.3 9.3 0 0 1 19.43 17.60M17.60 19.43A9.3 9.3 0 0 1 13.29 21.21M10.71 21.21A9.3 9.3 0 0 1 6.40 19.43M4.57 17.60A9.3 9.3 0 0 1 2.79 13.29M2.79 10.71A9.3 9.3 0 0 1 4.57 6.40M6.40 4.57A9.3 9.3 0 0 1 10.71 2.79M13.29 2.79A9.3 9.3 0 0 1 17.60 4.57M19.43 6.40A9.3 9.3 0 0 1 21.21 10.71',
    fill: 'M12 5.8A6.2 6.2 0 1 1 8.9 17.37L5.8 18.2L6.63 15.1A6.2 6.2 0 0 1 12 5.8Z',
    strokeWidth: 1.5,
  );

  /// A crossed letter X: one stroke wide, one thin.
  static const ScannerIconData x = ScannerIconData(
    stroke: 'M19.5 4L4.5 20',
    fill: 'M4 4H8.5L20 20H15.5Z',
  );

  /// A play button.
  static const ScannerIconData youtube = ScannerIconData(
    fill: 'M5.5 5.5H18.5A3 3 0 0 1 21.5 8.5V15.5A3 3 0 0 1 18.5 18.5H5.5A3 3 0 0 1 2.5 15.5V8.5A3 3 0 0 1 5.5 5.5ZM10 8.8V15.2L15.2 12Z',
  );

  /// A note.
  static const ScannerIconData tiktok = ScannerIconData(
    stroke: 'M13.5 3.5V15A3.5 3.5 0 1 1 10 11.5M13.5 3.5C13.5 6 15.5 8 18 8',
    strokeWidth: 2.2,
  );

  /// The letters "in".
  static const ScannerIconData linkedin = ScannerIconData(
    stroke: 'M7 10.5V18.5M11 10.5V18.5M11 13.5A3 3 0 0 1 17 13.5V18.5',
    fill: 'M7 5.2A1.4 1.4 0 1 0 7 8A1.4 1.4 0 1 0 7 5.2Z',
    strokeWidth: 2.2,
  );
}

/// The colour of a sign's plate when its logo follows nothing: the
/// default code colour.
const Color signPlateColor = Color(0xFF0E1218);

/// Draws [sign] on a [side]-wide plate of [plate] (a circle when [round]):
/// a white glyph, or a dark one on a light plate.
void paintSign(
  Canvas canvas,
  double side,
  LogoSign sign, {
  Color plate = signPlateColor,
  bool round = false,
}) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, side, side),
      Radius.circular(round ? side / 2 : side * 0.24),
    ),
    Paint()..color = plate,
  );
  final Color ink = plate.computeLuminance() > 0.45
      ? const Color(0xFF0E1218)
      : const Color(0xFFFFFFFF);
  final ScannerIconData icon = signIcon(sign);
  canvas
    ..save()
    // The 24-unit box, inset so the glyph keeps clear of the edge.
    ..translate(side * 0.19, side * 0.19)
    ..scale(side * 0.62 / 24);
  if (icon.fill.isNotEmpty) {
    canvas.drawPath(
      svgPath(icon.fill)..fillType = PathFillType.evenOdd,
      Paint()..color = ink,
    );
  }
  if (icon.stroke.isNotEmpty) {
    canvas.drawPath(
      svgPath(icon.stroke),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        // The app's icons are drawn 1.8 wide; a logo a little bolder.
        ..strokeWidth = icon.strokeWidth * 1.22
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }
  canvas.restore();
}

/// Paints a built-in logo as [paintSign] does, in the middle of its box.
class SignPainter extends CustomPainter {
  const SignPainter(this.sign, this.plate, {this.round = false});

  final LogoSign sign;
  final Color plate;
  final bool round;

  @override
  void paint(Canvas canvas, Size size) {
    final double side = size.shortestSide;
    canvas
      ..save()
      ..translate((size.width - side) / 2, (size.height - side) / 2);
    paintSign(canvas, side, sign, plate: plate, round: round);
    canvas.restore();
  }

  @override
  bool shouldRepaint(SignPainter old) =>
      old.sign != sign || old.plate != plate || old.round != round;
}

/// A built-in logo as a picture for `BarcodeLogo`: [sign] on a plate of
/// [color] (a circle when [round]), drawn as sharp as it is shown: 128
/// logical pixels at the device's pixel ratio, an export at its own size.
@immutable
class SignLogoImage extends ImageProvider<SignLogoKey> {
  const SignLogoImage(
    this.sign, {
    this.round = false,
    this.color = signPlateColor,
  });

  final LogoSign sign;
  final bool round;
  final Color color;

  /// The side in logical pixels.
  static const double side = 128;

  @override
  Future<SignLogoKey> obtainKey(ImageConfiguration configuration) {
    final double ratio = configuration.devicePixelRatio ?? 1;
    final int pixels = (side * ratio).ceil().clamp(side.toInt(), 4096);
    return SynchronousFuture<SignLogoKey>(SignLogoKey(this, pixels));
  }

  @override
  ImageStreamCompleter loadImage(
    SignLogoKey key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_draw(key.pixels));

  Future<ImageInfo> _draw(int pixels) async {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    paintSign(
      Canvas(recorder),
      pixels.toDouble(),
      sign,
      plate: color,
      round: round,
    );
    final ui.Image image = await recorder.endRecording().toImage(
      pixels,
      pixels,
    );
    return ImageInfo(image: image, scale: pixels / side);
  }

  @override
  bool operator ==(Object other) =>
      other is SignLogoImage &&
      other.sign == sign &&
      other.round == round &&
      other.color == color;

  @override
  int get hashCode => Object.hash(sign, round, color);
}

/// A [SignLogoImage] drawn [pixels] wide.
@immutable
final class SignLogoKey {
  const SignLogoKey(this.image, this.pixels);

  final SignLogoImage image;
  final int pixels;

  @override
  bool operator ==(Object other) =>
      other is SignLogoKey && other.image == image && other.pixels == pixels;

  @override
  int get hashCode => Object.hash(image, pixels);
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
