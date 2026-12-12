import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/features/create/code_design.dart';
import 'package:zxscanner/features/create/create_data.dart';
import 'package:zxscanner/features/create/logo_image.dart';

/// A [side] px PNG filled with [color].
Future<Uint8List> squarePng(int side, Color color) async {
  final ui.PictureRecorder r = ui.PictureRecorder();
  Canvas(r).drawRect(
    Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()),
    Paint()..color = color,
  );
  final ui.Image image = await r.endRecording().toImage(side, side);
  final ByteData png = (await image.toByteData(
    format: ui.ImageByteFormat.png,
  ))!;
  image.dispose();
  return png.buffer.asUint8List();
}

/// The RGBA pixels of [provider], loaded as the library loads a logo.
Future<(int, Uint8List)> pixels(ImageProvider provider) async {
  final ImageStream stream = provider.resolve(ImageConfiguration.empty);
  final Completer<ui.Image> done = Completer<ui.Image>();
  stream.addListener(
    ImageStreamListener((ImageInfo info, bool _) => done.complete(info.image)),
  );
  final ui.Image image = await done.future;
  final ByteData bytes = (await image.toByteData())!;
  return (image.width, bytes.buffer.asUint8List());
}

void main() {
  group('design JSON', () {
    final Uint8List picture = Uint8List.fromList(<int>[1, 2, 3, 4]);

    test('the card, text and logo options go there and back', () {
      final CodeDesign design = CodeDesign(
        logo: LogoDesign(image: picture, size: 0.18, round: true),
        frame: const FrameDesign(
          below: '@lilit',
          shadow: true,
          lettering: FrameLettering.spaced,
          cardColor: Color(0xFFE8EFFF),
        ),
      );
      final CodeDesign back = CodeDesign.decode(design.encode());
      expect(back, design);
      expect(back.logo!.round, isTrue);
      expect(back.frame!.shadow, isTrue);
      expect(back.frame!.lettering, FrameLettering.spaced);

      // In a made code's row too.
      final SavedDesign saved = SavedDesign.decode(
        SavedDesign(style: design).encode(),
      );
      expect(saved.style, design);
    });

    test('a design of an earlier version still loads', () {
      final String before = jsonEncode(<String, Object?>{
        'v': 1,
        'kind': 'wifi',
        'style': <String, Object?>{
          'color': '#ff0e1218',
          'direction': 'diagonal',
          'background': '#ffffffff',
          'modules': 'rounded',
          'eyes': 'circle',
          'quietZone': true,
          'logo': <String, Object?>{
            'sign': 'wifi',
            'size': 0.22,
            'clear': true,
          },
          'frame': <String, Object?>{
            'above': 'Scan me',
            'below': '',
            'textSize': 'm',
            'card': true,
            'cardColor': '#ffffffff',
            'corners': 'large',
          },
        },
      });
      final CodeDesign d = CodeDesign.decode(before);
      expect(d.modules, ModuleShape.rounded);
      expect(d.logo, const LogoDesign(sign: LogoSign.wifi));
      expect(d.frame, const FrameDesign(above: 'Scan me'));
      expect(d.frame!.shadow, isFalse);
      expect(d.frame!.lettering, FrameLettering.bold);
      expect(d.logo!.round, isFalse);
      // Written back without the new keys: an earlier version reads it as
      // it was.
      final Map<String, Object?> style =
          (jsonDecode(before) as Map<String, Object?>)['style']!
              as Map<String, Object?>;
      expect(jsonDecode(d.encode()), style);
    });

    test('unknown values of the new keys fall back', () {
      final CodeDesign d = CodeDesign.fromJson(const <String, Object?>{
        'logo': <String, Object?>{'sign': 'link', 'round': 'yes'},
        'frame': <String, Object?>{'lettering': 'gothic', 'shadow': 1},
      });
      expect(d.logo!.round, isFalse);
      expect(d.frame!.lettering, FrameLettering.bold);
      expect(d.frame!.shadow, isFalse);
    });
  });

  group('the library style', () {
    test('a shadow, spaced text and a round logo', () {
      final Uint8List picture = Uint8List.fromList(<int>[9, 9]);
      final BarcodeStyle style = CodeDesign(
        logo: LogoDesign(image: picture, round: true),
        frame: const FrameDesign(
          above: 'Lilit',
          below: '@lilit',
          shadow: true,
          lettering: FrameLettering.spaced,
        ),
      ).toStyle();
      expect(style.card!.elevation, 0.04);
      expect(style.caption!.letterSpacing, 0.12);
      expect(style.title!.letterSpacing, 0.12);
      expect(style.caption!.style!.fontWeight, FontWeight.w700);
      expect(style.logo!.image, PictureLogoImage(picture, round: true));
    });

    test('regular text, no shadow, a round sign', () {
      final BarcodeStyle style = const CodeDesign(
        logo: LogoDesign(sign: LogoSign.phone, round: true),
        frame: FrameDesign(below: 'Call', lettering: FrameLettering.regular),
      ).toStyle();
      expect(style.card!.elevation, 0);
      expect(style.caption!.letterSpacing, 0);
      expect(style.caption!.style!.fontWeight, FontWeight.w500);
      expect(
        style.logo!.image,
        const SignLogoImage(LogoSign.phone, round: true),
      );
    });

    test('text on a dark card is white', () {
      final BarcodeStyle style = CodeDesign(
        frame: FrameTemplate.label.frame!.copyWith(below: 'Desk'),
      ).toStyle();
      expect(style.caption!.style!.color, const Color(0xFFFFFFFF));
      expect(style.caption!.size, 0.11);
    });

    test('a picture read again is the same image', () {
      final Uint8List a = Uint8List.fromList(<int>[1, 2, 3]);
      final Uint8List b = Uint8List.fromList(<int>[1, 2, 3]);
      expect(PictureLogoImage(a), PictureLogoImage(b));
      expect(PictureLogoImage(a) == PictureLogoImage(a, round: true), isFalse);
    });
  });

  group('card templates', () {
    test('a template is found by its look, whatever the text', () {
      for (final FrameTemplate t in FrameTemplate.values) {
        expect(
          FrameTemplate.of(t.apply(const CodeDesign(), 'Sample')),
          t,
          reason: t.name,
        );
      }
      expect(
        FrameTemplate.of(
          const CodeDesign(frame: FrameDesign(corners: FrameCorners.square)),
        ),
        isNull,
      );
    });

    test('a template keeps the text, or puts its sample in', () {
      final CodeDesign empty = FrameTemplate.scanMe.apply(
        const CodeDesign(),
        'Scan me',
      );
      expect(empty.frame!.above, 'Scan me');
      expect(empty.frame!.below, '');

      final CodeDesign profile = FrameTemplate.profile.apply(
        const CodeDesign(frame: FrameDesign(below: '@lilit')),
        '@your_name',
      );
      expect(profile.frame!.below, '@lilit');
      expect(profile.frame!.shadow, isTrue);

      expect(FrameTemplate.none.apply(profile, '').frame, isNull);
    });

    test('a profile card makes the logo round', () {
      final CodeDesign d = FrameTemplate.profile.apply(
        const CodeDesign(logo: LogoDesign(sign: LogoSign.mail)),
        '@x',
      );
      expect(d.logo!.round, isTrue);
      expect(
        FrameTemplate.profile.apply(const CodeDesign(), '@x').logo,
        isNull,
      );
    });
  });

  testWidgets('a round picture is cut into a circle', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      final Uint8List png = await squarePng(40, const Color(0xFF00735D));
      final (int side, Uint8List rgba) = await pixels(
        PictureLogoImage(png, round: true),
      );
      expect(side, 40);
      // The corner is clear, the middle is the picture.
      expect(rgba[3], 0);
      const int middle = (20 * 40 + 20) * 4;
      expect(rgba[middle + 3], 255);
      expect(rgba[middle + 1], 0x73);

      final (_, Uint8List square) = await pixels(PictureLogoImage(png));
      expect(square[3], 255);

      final (_, Uint8List sign) = await pixels(
        const SignLogoImage(LogoSign.wifi, round: true),
      );
      expect(sign[3], 0);
    });
  });
}
