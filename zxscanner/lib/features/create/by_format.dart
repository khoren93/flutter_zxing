import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show SliverConstraints;
import 'package:flutter_zxing/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/routes.dart';
import '../../platform/code_maker.dart';
import '../../ui/large_content.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'code_image.dart';
import 'create_kinds.dart';
import 'create_widgets.dart';

/// Every format the app makes, each once: the 2D codes, then the
/// barcodes, in the order of the library's format picker
/// (`BarcodeFormat.writable`), a variant next to its family.
List<BarcodeFormat> byFormatOrder() {
  final List<BarcodeFormat> picker = BarcodeFormat.writable.toList();
  double rank(BarcodeFormat f) {
    final int own = picker.indexOf(f);
    return own >= 0 ? own.toDouble() : picker.indexOf(f.symbology) + 0.5;
  }

  return <BarcodeFormat>[...writableFormats]
    ..sort((BarcodeFormat a, BarcodeFormat b) {
      final int byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : a.index - b.index;
    });
}

/// The kind a tile of [format] opens: Product for the shop codes, whose
/// form checks the number; Any format for the rest.
CreateKind kindForFormat(BarcodeFormat format) =>
    CreateKind.product.formats.contains(format)
    ? CreateKind.product
    : CreateKind.anyFormat;

/// What goes in a code of [format] and where it is used, in a few words.
String formatHint(AppLocalizations l, BarcodeFormat format) => switch (format) {
  BarcodeFormat.qrCode => l.createFormatHintQrCode,
  BarcodeFormat.microQrCode => l.createFormatHintMicroQrCode,
  BarcodeFormat.rmqrCode => l.createFormatHintRmqrCode,
  BarcodeFormat.dataMatrix => l.createFormatHintDataMatrix,
  BarcodeFormat.aztec => l.createFormatHintAztec,
  BarcodeFormat.aztecRune => l.createFormatHintAztecRune,
  BarcodeFormat.pdf417 => l.createFormatHintPdf417,
  BarcodeFormat.compactPdf417 => l.createFormatHintCompactPdf417,
  BarcodeFormat.microPdf417 => l.createFormatHintMicroPdf417,
  BarcodeFormat.code128 => l.createFormatHintCode128,
  BarcodeFormat.code39 => l.createFormatHintCode39,
  BarcodeFormat.code39Extended => l.createFormatHintCode39Extended,
  BarcodeFormat.code93 => l.createFormatHintCode93,
  BarcodeFormat.codabar => l.createFormatHintCodabar,
  BarcodeFormat.itf => l.createFormatHintItf,
  BarcodeFormat.ean13 => l.createFormatHintEan13,
  BarcodeFormat.ean8 => l.createFormatHintEan8,
  BarcodeFormat.upcA => l.createFormatHintUpcA,
  BarcodeFormat.upcE => l.createFormatHintUpcE,
  BarcodeFormat.isbn => l.createFormatHintIsbn,
  BarcodeFormat.dataBarOmni => l.createFormatHintDataBarOmni,
  BarcodeFormat.dataBarStacked => l.createFormatHintDataBarStacked,
  BarcodeFormat.dataBarStackedOmni => l.createFormatHintDataBarStackedOmni,
  BarcodeFormat.dataBarLimited => l.createFormatHintDataBarLimited,
  BarcodeFormat.dataBarExpanded => l.createFormatHintDataBarExpanded,
  BarcodeFormat.dataBarExpandedStacked =>
    l.createFormatHintDataBarExpandedStacked,
  BarcodeFormat.code32 => l.createFormatHintCode32,
  BarcodeFormat.pzn => l.createFormatHintPzn,
  BarcodeFormat.telepen => l.createFormatHintTelepen,
  BarcodeFormat.dxFilmEdge => l.createFormatHintDxFilmEdge,
  _ => '',
};

/// The samples are drawn plain, without a quiet zone: the tile is their
/// margin.
const BarcodeStyle _sampleStyle = BarcodeStyle(quietZone: false);

/// "By format" at the bottom of the Create tab: a tile for every format
/// the app makes, with a small sample of it, for someone who knows the
/// format and not the kind that holds it. Slivers, so the tiles are built
/// as they scroll in.
List<Widget> byFormatSlivers(BuildContext context) {
  final AppLocalizations l = context.l10n;
  final List<BarcodeFormat> all = byFormatOrder();
  return <Widget>[
    SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(top: space5),
        child: CreateSection(l.createByFormat),
      ),
    ),
    ..._group(l.settingsFormats2d, <BarcodeFormat>[
      for (final BarcodeFormat f in all)
        if (f.isMatrix) f,
    ]),
    ..._group(l.settingsFormats1d, <BarcodeFormat>[
      for (final BarcodeFormat f in all)
        if (f.isLinear) f,
    ]),
  ];
}

List<Widget> _group(String title, List<BarcodeFormat> formats) => <Widget>[
  SliverToBoxAdapter(child: ZxSectionLabel(title)),
  const SliverToBoxAdapter(child: SizedBox(height: space1)),
  SliverLayoutBuilder(
    builder: (BuildContext context, SliverConstraints box) {
      final ZxTheme zx = ZxTheme.of(context);
      final TextScaler scaler = MediaQuery.textScalerOf(context);
      // As many as fit: two on a small phone, three on most phones, four
      // or five on a phone on its side, more on wide windows; wider tiles
      // at large text.
      final double width = box.crossAxisExtent;
      final int columns = isLargeText(context)
          ? (width / (150 * scaler.scale(1))).floor().clamp(1, 4)
          : width < 600
          ? (width / 112).floor().clamp(2, 4)
          : (width / 160).floor().clamp(4, 7);
      double lines(TextStyle style, int n) =>
          n *
          scaler.scale(style.fontSize ?? 14) *
          math.max(style.height ?? 1.4, 1.4);
      // Square tiles: the sample in the top half, the name and what goes
      // in it in the bottom half; taller when large text needs it.
      final double tile = (width - (columns - 1) * space2) / columns;
      final double text =
          6 +
          lines(zx.text.label, _FormatTile.nameLines(context)) +
          2 +
          lines(zx.text.rowDetail, 2);
      final double extent = math.max(tile, 2 * text + 2 * space2 + 2);
      return SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: space2,
          crossAxisSpacing: space2,
          mainAxisExtent: extent,
        ),
        delegate: SliverChildBuilderDelegate(
          (BuildContext context, int i) => _FormatTile(format: formats[i]),
          childCount: formats.length,
        ),
      );
    },
  ),
];

/// A format: a small sample of it drawn by the library, its name, and
/// what goes in it.
class _FormatTile extends StatelessWidget {
  const _FormatTile({required this.format});

  final BarcodeFormat format;

  /// Lines of the name: whole words at large text.
  static int nameLines(BuildContext context) => isLargeText(context) ? 2 : 1;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final String hint = formatHint(l, format);
    final CreateKind kind = kindForFormat(format);
    return Tappable(
      key: ValueKey<String>('by-format-${format.name}'),
      onTap: () => unawaited(
        context.push(createFormPath(kind.name, format: format.name)),
      ),
      semanticLabel: '${format.displayName}, $hint',
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusLg),
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: Container(
          padding: const EdgeInsets.all(space2),
          decoration: ShapeDecoration(
            color: state.hovered
                ? Color.alphaBlend(c.ink.withValues(alpha: 0.04), c.raised)
                : c.raised,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusLg),
              side: BorderSide(color: c.line, width: zx.edgeWidth),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // The sample on white in both themes, as codes are printed.
              Expanded(child: FormatSample(format)),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const SizedBox(height: 6),
                    Text(
                      format.displayName,
                      textAlign: TextAlign.center,
                      maxLines: nameLines(context),
                      overflow: TextOverflow.ellipsis,
                      style: zx.text.label.copyWith(
                        letterSpacing: 0,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small sample of [format] drawn by the library, on white in both
/// themes, as codes are printed: in the By format tiles and the format
/// menu of the form.
class FormatSample extends StatelessWidget {
  const FormatSample(
    this.format, {
    this.padding = space2,
    this.radius = radiusMd,
    super.key,
  });

  final BarcodeFormat format;
  final double padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final String? sample = format.input?.example;
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: sample == null
          ? null
          : FittedBox(
              child: CodeImage(
                spec: CodeSpec(format: format, payload: sample),
                style: _sampleStyle,
                size: 120,
              ),
            ),
    );
  }
}
