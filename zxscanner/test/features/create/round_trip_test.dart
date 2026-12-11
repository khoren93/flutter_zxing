// Every kind made with the real engine and read back: what the app saves
// is what a scanner reads.

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:zxscanner/features/create/code_design.dart';
import 'package:zxscanner/features/create/create_draft.dart';
import 'package:zxscanner/features/create/create_kinds.dart';
import 'package:zxscanner/platform/code_maker.dart';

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

  test('each format of a kind reads back', () async {
    final CreateDraft text = validSamples[CreateKind.text]!.$1;
    for (final BarcodeFormat f in CreateKind.text.formats) {
      if (f == BarcodeFormat.microQrCode) {
        continue; // Holds a few characters only.
      }
      final Barcode? read = await roundTrip(
        text.withFormat(f),
        const CodeDesign(),
      );
      expect(read?.text, 'Hello, world', reason: f.name);
    }
  });
}
