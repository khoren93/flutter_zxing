import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/features/create/code_check.dart';
import 'package:zxscanner/features/create/code_design.dart';
import 'package:zxscanner/features/create/export_sheet.dart';
import 'package:zxscanner/platform/code_maker.dart';

import '../../support/codes.dart';
import '../../support/fake_code_maker.dart';

const CodeSpec wifi = CodeSpec(
  format: BarcodeFormat.qrCode,
  payload: 'WIFI:T:WPA;S:Studio 5G;P:lagoon-guest-24;;',
);

Future<CodeCheck> check(
  CodeMaker maker,
  CodeDesign design, {
  CodeSpec spec = wifi,
}) async {
  final BarcodeStyle style = design.toStyle();
  return CodeCheck.run(
    maker,
    spec: spec,
    symbol: await maker.encode(spec, style),
    style: style,
    design: design,
  );
}

void main() {
  group('reads as', () {
    test('the same text, bytes or a product with its check digit', () {
      expect(readsAs(wifi, qr(wifi.payload!)), isTrue);
      expect(readsAs(wifi, qr('WIFI:S:Other;;')), isFalse);
      expect(readsAs(wifi, null), isFalse);
      const CodeSpec ean = CodeSpec(
        format: BarcodeFormat.ean13,
        payload: '400638133393',
      );
      expect(readsAs(ean, qr('4006381333931')), isTrue);
      expect(readsAs(ean, qr('40063813339312')), isFalse);
      final CodeSpec bytes = CodeSpec(
        format: BarcodeFormat.qrCode,
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
      );
      expect(readsAs(bytes, qr('\x01\x02\x03')), isTrue);
      expect(readsAs(bytes, qr('\x01\x02')), isFalse);
    });
  });

  group('check', () {
    final FakeCodeMaker maker = FakeCodeMaker();

    test('a classic code is ready', () async {
      final CodeCheck k = await check(maker, const CodeDesign());
      expect(k.reads, isTrue);
      expect(k.contrast, greaterThan(15));
      expect(k.logoHides, isNull);
      // 21 modules and a quiet zone of 1 on each side.
      expect(k.minWidthMm, closeTo(23 * 0.5, 0.001));
      expect(k.minPixels, 23 * modulePixels);
      expect(k.verdict, CheckLevel.ok);
    });

    test('a code that does not read back is bad', () async {
      final FakeCodeMaker blind = FakeCodeMaker()..unreadable = true;
      final CodeCheck k = await check(blind, const CodeDesign());
      expect(k.verdict, CheckLevel.bad);
    });

    test('light mint on white is a warning', () async {
      final CodeCheck k = await check(
        maker,
        const CodeDesign(color: Color(0xFF7FDCC0)),
      );
      expect(k.contrast, lessThan(minContrast));
      expect(k.verdict, CheckLevel.warn);
    });

    test('a light code on a dark ground is a warning', () async {
      final CodeCheck k = await check(
        maker,
        const CodeDesign(
          color: Color(0xFFFFFFFF),
          background: Color(0xFF0E1218),
        ),
      );
      expect(k.inverted, isTrue);
      expect(k.verdict, CheckLevel.warn);
    });

    test('a logo is measured against error correction', () async {
      final CodeCheck k = await check(
        maker,
        const CodeDesign(logo: LogoDesign(sign: LogoSign.wifi, size: 0.28)),
      );
      expect(k.logoHides, closeTo(0.0784, 0.0001));
      expect(k.logoRestores, 0.30);
      expect(k.logoLevel, CheckLevel.ok);

      final CodeCheck matrix = await check(
        maker,
        const CodeDesign(logo: LogoDesign(sign: LogoSign.wifi)),
        spec: const CodeSpec(format: BarcodeFormat.dataMatrix, payload: 'x'),
      );
      expect(matrix.logoRestores, isNull);
      expect(matrix.verdict, CheckLevel.warn);
    });
  });

  group('fixes', () {
    test('darker colours reach 4.5 : 1', () {
      final CodeDesign d = withContrast(
        const CodeDesign(
          color: Color(0xFF7FDCC0),
          gradient: (Color(0xFF7FDCC0), Color(0xFFB0C8FF)),
        ),
      );
      expect(contrastRatio(d.darkest, d.ground), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(d.lightest, d.ground), greaterThanOrEqualTo(4.5));
    });

    test('a dark ground turns white', () {
      final CodeDesign d = withContrast(
        const CodeDesign(
          color: Color(0xFFFFFFFF),
          background: Color(0xFF0E1218),
        ),
      );
      expect(d.background, const Color(0xFFFFFFFF));
      expect(contrastRatio(d.color, d.ground), greaterThanOrEqualTo(4.5));
    });

    test('the logo steps down, then goes', () {
      const CodeDesign big = CodeDesign(logo: LogoDesign(sign: LogoSign.link));
      expect(withSmallerLogo(big).logo?.size, 0.18);
      final CodeDesign small = big.copyWith(
        logo: () => const LogoDesign(sign: LogoSign.link, size: 0.12),
      );
      expect(withSmallerLogo(small).logo, isNull);
    });
  });

  test('file names are lower case words joined by hyphens', () {
    expect(exportFileName('Studio 5G', 'wifi'), 'studio-5g-wifi');
    expect(exportFileName('Кофе «Лагуна»', 'link'), 'кофе-лагуна-link');
    expect(exportFileName('', 'text'), 'text');
    expect(exportFileName('', ''), 'code');
  });

  group('with the engine', () {
    // Logos and text are drawn by the engine of Flutter.
    TestWidgetsFlutterBinding.ensureInitialized();
    const LibraryCodeMaker engine = LibraryCodeMaker();

    test('a styled code with a logo and a frame is ready', () async {
      final CodeCheck k = await check(
        engine,
        builtInDesigns['Studio']!.copyWith(
          frame: () => const FrameDesign(above: 'Scan me'),
        ),
      );
      expect(k.reads, isTrue);
      expect(k.logoRestores, 0.30);
      expect(k.verdict, CheckLevel.ok);
    });

    test('a code too pale to see does not read back', () async {
      final CodeCheck k = await check(
        engine,
        const CodeDesign(color: Color(0xFFF7F7F7)),
      );
      expect(k.verdict, CheckLevel.bad);
    });
  });
}
