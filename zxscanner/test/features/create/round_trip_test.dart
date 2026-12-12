// Every kind made with the real engine and read back: what the app saves
// is what a scanner reads.

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:flutter_zxing/scanner.dart' show LinkService, LinkServiceInput;
import 'package:zxscanner/features/create/by_format.dart';
import 'package:zxscanner/features/create/code_design.dart';
import 'package:zxscanner/features/create/create_draft.dart';
import 'package:zxscanner/features/create/create_kinds.dart';
import 'package:zxscanner/features/create/format_fit.dart';
import 'package:zxscanner/features/create/frame_caption.dart';
import 'package:zxscanner/features/create/service_preset.dart';
import 'package:zxscanner/platform/code_maker.dart';

import 'code_design_test.dart' show squarePng;
import 'samples.dart';

void main() {
  // Logos and text are drawn by the engine of Flutter.
  TestWidgetsFlutterBinding.ensureInitialized();
  const LibraryCodeMaker maker = LibraryCodeMaker();

  Future<Barcode?> roundTrip(CreateDraft draft, CodeDesign design) async {
    final DraftBuild build = buildDraft(draft);
    expect(build.ok, isTrue, reason: '${build.problems}');
    final CodeSpec spec = CodeSpec(
      format: draft.format,
      payload: build.payload,
      bytes: build.bytes,
      gs1: build.gs1,
      errorCorrection: build.errorCorrection,
    );
    final BarcodeStyle style = draft.kind == CreateKind.swiss
        ? BarcodeStyle.swissQrBill
        : design.toStyle();
    final BarcodeSymbol symbol = await maker.encode(spec, style);
    final Uint8List png = await maker.png(symbol, style, 800);
    return maker.read(png);
  }

  for (final MapEntry<CreateKind, (CreateDraft, Type?)> e
      in validSamples.entries) {
    test('${e.key.name} reads back', () async {
      final CreateDraft draft = e.value.$1;
      final Barcode? read = await roundTrip(draft, const CodeDesign());
      expect(read, isNotNull);
      final DraftBuild build = buildDraft(draft);
      if (build.bytes != null) {
        expect(listEquals(read!.bytes, build.bytes), isTrue);
      } else if (draft.kind == CreateKind.product) {
        // The check digit is worked out by the writer.
        expect(read!.text, CheckDigit.gs1.append(build.payload!));
      } else {
        expect(read!.text, build.payload);
      }
    });
  }

  test('every built-in logo reads back, small and large, at 300 and '
      '1200 px', () async {
    final CreateDraft link = validSamples[CreateKind.link]!.$1;
    final DraftBuild build = buildDraft(link);
    final CodeSpec spec = CodeSpec(format: link.format, payload: build.payload);
    for (final LogoSign sign in LogoSign.values) {
      for (final double size in <double>[logoMin, logoMax]) {
        final CodeDesign design = CodeDesign(
          modules: ModuleShape.rounded,
          quietZone: 2,
          logo: LogoDesign(
            sign: sign,
            size: size,
            color: sign.index.isEven ? null : const Color(0xFF229ED9),
            round: sign.index % 3 == 0,
          ),
        );
        final BarcodeStyle style = design.toStyle();
        final BarcodeSymbol symbol = await maker.encode(spec, style);
        for (final int px in <int>[300, 1200]) {
          final Barcode? read = await maker.read(
            await maker.png(symbol, style, px),
          );
          expect(read?.text, build.payload, reason: '${sign.name} $size $px');
        }
      }
    }
  });

  test('the profile code of every service reads back, its error correction '
      'raised for the logo, at 300 and 1200 px', () async {
    for (final LinkService service in LinkService.values) {
      if (serviceSign(service) == null) {
        continue;
      }
      final CreateDraft draft = draftOf(CreateKind.link, <String, String>{
        'linkTo': 'service',
        'service': service.name,
        'value': service.input == LinkServiceInput.phone
            ? '+374 91 234567'
            : 'lilit_studio',
      });
      final DraftBuild build = buildDraft(draft);
      expect(build.ok, isTrue, reason: service.name);
      final CodeSpec spec = CodeSpec(
        format: draft.format,
        payload: build.payload,
      );
      // On the classic style, and on a default style whose level was
      // chosen low before.
      for (final CodeDesign base in <CodeDesign>[
        const CodeDesign(),
        const CodeDesign(
          color: Color(0xFF1F3A5F),
          modules: ModuleShape.rounded,
          eyes: FinderShape.rounded,
          errorCorrection: ErrorCorrection.low,
        ),
      ]) {
        final CodeDesign design = servicePreset(
          base,
          service,
          caption: suggestedCaption(draft)!,
        );
        expect(design.logo?.sign, serviceSign(service));
        expect(design.frame?.below, isNotEmpty);
        final BarcodeStyle style = design.toStyle();
        expect(
          style.autoErrorCorrection(spec.format),
          // A fifth of the code, as in Telegram's own profile code: Q.
          ErrorCorrection.quartile,
          reason: service.name,
        );
        // A level below what the logo needs gives way to Auto.
        expect(design.errorCorrectionFor(spec.format), isNull);
        final BarcodeSymbol symbol = await maker.encode(
          spec.withErrorCorrection(design.errorCorrectionFor(spec.format)),
          style,
        );
        for (final int px in <int>[300, 1200]) {
          final Barcode? read = await maker.read(
            await maker.png(symbol, style, px),
          );
          expect(read?.text, build.payload, reason: '${service.name} $px');
        }
      }
    }
  });

  test('every built-in style reads back', () async {
    final CreateDraft wifi = validSamples[CreateKind.wifi]!.$1;
    for (final MapEntry<String, CodeDesign> d in builtInDesigns.entries) {
      final Barcode? read = await roundTrip(
        wifi,
        d.value.copyWith(
          frame: () => const FrameDesign(above: 'Scan me', below: 'Studio'),
        ),
      );
      expect(read?.text, buildDraft(wifi).payload, reason: d.key);
    }
  });

  test('every card template reads back, with a round picture logo', () async {
    final CreateDraft wifi = validSamples[CreateKind.wifi]!.$1;
    final Uint8List avatar = await squarePng(64, const Color(0xFF6D28D9));
    for (final FrameTemplate t in FrameTemplate.values) {
      final CodeDesign design = t.apply(
        CodeDesign(
          color: const Color(0xFF1F3A5F),
          logo: LogoDesign(image: avatar, size: 0.18),
        ),
        '@lilit',
      );
      final Barcode? read = await roundTrip(wifi, design);
      expect(read?.text, buildDraft(wifi).payload, reason: t.name);
    }
  });

  test('a profile card exports as SVG and PDF', () async {
    final CreateDraft wifi = validSamples[CreateKind.wifi]!.$1;
    final BarcodeStyle style = FrameTemplate.profile
        .apply(
          CodeDesign(
            logo: LogoDesign(
              image: await squarePng(32, const Color(0xFF00735D)),
              size: 0.18,
            ),
          ),
          '@lilit',
        )
        .toStyle();
    final CodeSpec spec = CodeSpec(
      format: wifi.format,
      payload: buildDraft(wifi).payload,
    );
    final BarcodeSymbol symbol = await maker.encode(spec, style);
    final String svg = await maker.svg(symbol, style);
    expect(svg, contains('@lilit'));
    expect(svg, contains('letter-spacing'));
    expect(svg, contains('<image'));
    final Uint8List pdf = await maker.pdf(symbol, style, width: 50);
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
  });

  test('each format of a kind reads back', () async {
    final CreateDraft text = validSamples[CreateKind.text]!.$1;
    for (final BarcodeFormat f in CreateKind.text.formats) {
      if (f == BarcodeFormat.microQrCode) {
        continue; // Holds a few characters only.
      }
      // Greyed out in the menu: Code 39 and Codabar take a few characters.
      if (fitProblem(f, 'Hello, world') != null) {
        continue;
      }
      final Barcode? read = await roundTrip(
        text.withFormat(f),
        const CodeDesign(),
      );
      expect(read?.text, 'Hello, world', reason: f.name);
    }
  });

  test('the sample of every format in By format is made', () async {
    for (final BarcodeFormat f in byFormatOrder()) {
      final BarcodeSymbol symbol = await maker.encode(
        CodeSpec(format: f, payload: f.input!.example),
        const BarcodeStyle(quietZone: false),
      );
      expect(symbol.width, greaterThan(0), reason: f.name);
    }
  });

  test('each format of Text that may hold a text takes it', () async {
    for (final BarcodeFormat f in CreateKind.text.formats) {
      for (final String text in <String>[
        'Hello, world',
        'HELLO 42',
        'A40156B',
      ]) {
        if (fitProblem(f, text) != null) {
          continue;
        }
        final BarcodeSymbol symbol = await maker.encode(
          CodeSpec(format: f, payload: text),
          BarcodeStyle.classic,
        );
        expect(symbol.width, greaterThan(0), reason: '${f.name} $text');
      }
    }
  });
}
