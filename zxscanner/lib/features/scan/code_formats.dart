import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';

import '../../data/settings.dart';

/// A kind of code Settings › Codes to read turns on or off (board
/// ZxsSettingsFormats): 8 families of 2D codes and 9 of barcodes.
enum CodeFamily {
  qrCode('QR Code', <BarcodeFormat>{
    BarcodeFormat.qrCodeModel1,
    BarcodeFormat.qrCodeModel2,
  }),
  microQr('Micro QR', <BarcodeFormat>{BarcodeFormat.microQrCode}),
  rmqr('rMQR', <BarcodeFormat>{BarcodeFormat.rmqrCode}),
  dataMatrix('Data Matrix', <BarcodeFormat>{BarcodeFormat.dataMatrix}),
  aztec('Aztec', <BarcodeFormat>{BarcodeFormat.aztec}),
  // The engine's PDF417 filter also finds MicroPDF417: there is no format
  // for PDF417 alone.
  pdf417('PDF417', <BarcodeFormat>{BarcodeFormat.pdf417}),
  microPdf417('MicroPDF417', <BarcodeFormat>{BarcodeFormat.microPdf417}),
  maxiCode('MaxiCode', <BarcodeFormat>{BarcodeFormat.maxiCode}),
  eanUpc('EAN / UPC', <BarcodeFormat>{BarcodeFormat.eanUpc}),
  code128('Code 128', <BarcodeFormat>{BarcodeFormat.code128}),
  code39('Code 39', <BarcodeFormat>{BarcodeFormat.code39}),
  code93('Code 93', <BarcodeFormat>{BarcodeFormat.code93}),
  codabar('Codabar', <BarcodeFormat>{BarcodeFormat.codabar}),
  itf('ITF', <BarcodeFormat>{BarcodeFormat.itf}),
  dataBar('DataBar', <BarcodeFormat>{BarcodeFormat.dataBar}),
  telepen('Telepen', <BarcodeFormat>{BarcodeFormat.telepen}),
  dxFilmEdge('DX Film Edge', <BarcodeFormat>{BarcodeFormat.dxFilmEdge});

  const CodeFamily(this.label, this.formats);

  /// The family's name, the same in every language.
  final String label;

  /// The formats the scanner looks for when the family is on.
  final Set<BarcodeFormat> formats;

  /// A 2D code; otherwise a barcode.
  bool get isMatrix => formats.first.isMatrix;

  /// Every format the family stands for, as the scanner's filter reads
  /// them: a base format ([BarcodeFormat.code39]) also finds its variants
  /// (Code 39 Standard, Extended, Code 32, PZN). A variant that is a family
  /// of its own (MicroPDF417 under PDF417) is left to it; a variant only
  /// written, never reported (ISBN, read as EAN-13), comes last.
  List<BarcodeFormat> get includes {
    final List<BarcodeFormat> out = <BarcodeFormat>[];
    for (final BarcodeFormat f in formats) {
      final List<BarcodeFormat> variants = <BarcodeFormat>[
        if (f.symbology == f)
          for (final BarcodeFormat v in BarcodeFormat.values)
            if (v != f &&
                v.symbology == f &&
                (v.canRead || v.canWrite) &&
                !_ofAnother(v))
              v,
      ]..sort((BarcodeFormat a, BarcodeFormat b) => _rank(a) - _rank(b));
      if (variants.isEmpty || _plainSymbols.contains(f)) {
        out.add(f);
      }
      out.addAll(variants);
    }
    return out;
  }

  bool _ofAnother(BarcodeFormat format) => <CodeFamily>[
    for (final CodeFamily other in values)
      if (other != this && other.formats.contains(format)) other,
  ].isNotEmpty;

  /// Read formats first, in the library's order; written-only ones last.
  static int _rank(BarcodeFormat f) =>
      (f.canRead ? 0 : BarcodeFormat.values.length) + f.index;

  /// Base formats that are a symbol of their own as well as the name of
  /// their family: plain ITF and plain PDF417 have no variant standing for
  /// them (Code 39 has Code 39 Standard, Aztec has Aztec Code).
  static const Set<BarcodeFormat> _plainSymbols = <BarcodeFormat>{
    BarcodeFormat.itf,
    BarcodeFormat.pdf417,
  };

  /// How many formats [families] stand for together ([includes]).
  static int formatCount(Iterable<CodeFamily> families) =>
      families.fold(0, (int n, CodeFamily f) => n + f.includes.length);

  /// The 2D families, in the order of the board.
  static List<CodeFamily> get matrix => <CodeFamily>[
    for (final CodeFamily f in values)
      if (f.isMatrix) f,
  ];

  /// The barcode families, in the order of the board.
  static List<CodeFamily> get linear => <CodeFamily>[
    for (final CodeFamily f in values)
      if (!f.isMatrix) f,
  ];
}

/// Which codes the camera reads (Settings › Codes to read). Photos and
/// files always try every kind.
@immutable
final class ReadFormats {
  const ReadFormats({
    this.all = true,
    this.chosen = const <CodeFamily>{...CodeFamily.values},
    this.inverted = true,
    this.mirrored = false,
  });

  /// Every kind, whatever [chosen] holds.
  final bool all;

  /// The kinds read when not [all]; kept while [all] is on, so turning it
  /// off brings the choice back.
  final Set<CodeFamily> chosen;

  /// Light codes on dark ones as well.
  final bool inverted;

  /// Codes seen through glass or in a mirror. Stored for the reader: the
  /// engine has no switch for it yet and reads mirrored QR codes anyway.
  final bool mirrored;

  /// The kinds read now.
  Set<CodeFamily> get families => all ? CodeFamily.values.toSet() : chosen;

  /// The formats for the scanner: `null` for every kind.
  Set<BarcodeFormat>? get formats => all
      ? null
      : <BarcodeFormat>{for (final CodeFamily f in chosen) ...f.formats};

  /// The camera's reader options with these settings.
  ReaderOptions get cameraOptions =>
      const ReaderOptions.camera().copyWith(tryInvert: inverted);

  ReadFormats copyWith({
    bool? all,
    Set<CodeFamily>? chosen,
    bool? inverted,
    bool? mirrored,
  }) => ReadFormats(
    all: all ?? this.all,
    chosen: chosen ?? this.chosen,
    inverted: inverted ?? this.inverted,
    mirrored: mirrored ?? this.mirrored,
  );

  @override
  bool operator ==(Object other) =>
      other is ReadFormats &&
      other.all == all &&
      setEquals(other.chosen, chosen) &&
      other.inverted == inverted &&
      other.mirrored == mirrored;

  @override
  int get hashCode =>
      Object.hash(all, Object.hashAllUnordered(chosen), inverted, mirrored);
}

/// The codes the camera reads; the scan page and the webcam feed it to
/// their scanners. Kept between launches.
final NotifierProvider<ReadFormatsNotifier, ReadFormats> readFormatsProvider =
    NotifierProvider<ReadFormatsNotifier, ReadFormats>(ReadFormatsNotifier.new);

/// Holds the [ReadFormats].
class ReadFormatsNotifier extends StoredNotifier<ReadFormats> {
  ReadFormatsNotifier() : super('scan.formats', const ReadFormats());

  @override
  ReadFormats decode(Object json) {
    final Map<String, Object?> map = (json as Map<Object?, Object?>)
        .cast<String, Object?>();
    final Set<CodeFamily> chosen = <CodeFamily>{
      for (final Object? name in map['chosen'] as List<Object?>? ?? <Object?>[])
        // A kind a later version removed is left out.
        if (CodeFamily.values.asNameMap()[name] case final CodeFamily f) f,
    };
    return ReadFormats(
      all: readBool(map, 'all', true) || chosen.isEmpty,
      chosen: chosen.isEmpty ? CodeFamily.values.toSet() : chosen,
      inverted: readBool(map, 'inverted', true),
      mirrored: readBool(map, 'mirrored', false),
    );
  }

  @override
  Object encode(ReadFormats value) => <String, Object?>{
    'all': value.all,
    'chosen': <String>[for (final CodeFamily f in value.chosen) f.name],
    'inverted': value.inverted,
    'mirrored': value.mirrored,
  };

  /// Every kind, or only the chosen ones.
  void readAll(bool all) => save(state.copyWith(all: all));

  /// Reads only the chosen kinds, starting from every kind but [family].
  void readAllExcept(CodeFamily family) => save(
    state.copyWith(
      all: false,
      chosen: <CodeFamily>{...CodeFamily.values}..remove(family),
    ),
  );

  /// Turns [family] on or off. The last kind stays on: the scanner needs
  /// one.
  void toggle(CodeFamily family) {
    final Set<CodeFamily> chosen = <CodeFamily>{...state.chosen};
    if (!chosen.remove(family)) {
      chosen.add(family);
    }
    if (chosen.isEmpty) {
      return;
    }
    save(state.copyWith(chosen: chosen));
  }

  /// Light codes on dark ones.
  void setInverted(bool on) => save(state.copyWith(inverted: on));

  /// Mirrored codes.
  void setMirrored(bool on) => save(state.copyWith(mirrored: on));
}
