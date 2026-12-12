// Where a barcode, its title, caption and card go, in modules: one source
// for BarcodeView, the PNG and the SVG, so that they look the same. Not
// exported from the package.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../writing/symbol_layout.dart';
import 'barcode_style.dart';

/// The color of text drawn with [style] (the digits under EAN/UPC, a title
/// or caption without a color of its own): the first color of its
/// gradient, else its color.
Color textColorOf(BarcodeStyle style) =>
    style.gradient?.colors.first ?? style.color;

/// Line height of captions, as a multiple of the font size.
const double captionLineHeight = 1.25;

/// The height of capital letters, as a fraction of the font size: about
/// right for the common sans fonts (Roboto 0.71, SF Pro 0.71, Inter 0.73).
/// Text in a card is centred on its capitals, from their tops to the
/// baseline, not on its line box, whose room for accents and descenders
/// would set it off centre.
const double capHeightRatio = 0.7;

/// A caption or title, laid out: the text, its box and font in modules.
final class FrameText {
  FrameText._(this.caption, this.rect, this.fontSize, this.style, this.lines);

  final BarcodeCaption caption;

  /// The text's box, in modules, in the frame.
  final Rect rect;

  /// Font size, in modules.
  final double fontSize;

  /// The full text style, without a size (see [fontSize]).
  final TextStyle style;

  /// The lines as wrapped, with the baseline of each from the box's top, in
  /// modules: for the SVG, which does not wrap.
  final List<(String, double)> lines;

  /// The top of the capitals of the first line, from the box's top, in
  /// modules.
  double get inkTop =>
      lines.isEmpty ? 0 : lines.first.$2 - fontSize * capHeightRatio;

  /// The baseline of the last line, from the box's top, in modules.
  double get inkBottom => lines.isEmpty ? rect.height : lines.last.$2;

  /// This text with its box's top at [top].
  FrameText _at(double top) => FrameText._(
    caption,
    Rect.fromLTWH(rect.left, top, rect.width, rect.height),
    fontSize,
    style,
    lines,
  );

  /// A painter for [scale] pixels per module, laid out to the box's width.
  TextPainter painter(double scale, TextDirection direction) => TextPainter(
    text: TextSpan(
      text: caption.text,
      style: style.copyWith(
        fontSize: fontSize * scale,
        height: captionLineHeight,
        // A fraction of the font size, like CSS em: it scales with it.
        letterSpacing: caption.letterSpacing * fontSize * scale,
      ),
    ),
    textAlign: caption.align,
    textDirection: direction,
    maxLines: caption.maxLines,
    ellipsis: '…',
  )..layout(minWidth: rect.width * scale, maxWidth: rect.width * scale);

  /// Lays out [caption] to [width] modules, its top at [top]; its size is a
  /// fraction of [unit], the symbol's width.
  static FrameText _measure(
    BarcodeCaption caption,
    double left,
    double top,
    double width,
    double unit,
    TextStyle base,
    Color color,
  ) {
    final double fontSize = caption.size * unit;
    final TextStyle style = base
        .merge(caption.style)
        .copyWith(
          color: caption.style?.color ?? color,
          fontWeight: caption.style?.fontWeight ?? FontWeight.w700,
          // The ink of the canvas, not a widget's decoration.
          decoration: TextDecoration.none,
        )
        // Ignored, like the font size: BarcodeCaption.letterSpacing.
        .copyWith(letterSpacing: 0);
    // Measured at a comfortable pixel size: wrapping scales with the font.
    final double scale = 40 / math.max(fontSize, 0.01);
    final FrameText laidOut = FrameText._(
      caption,
      Rect.fromLTWH(left, top, width, 0),
      fontSize,
      style,
      const <(String, double)>[],
    );
    final TextPainter tp = laidOut.painter(scale, TextDirection.ltr);
    final List<ui.LineMetrics> metrics = tp.computeLineMetrics();
    final List<(String, double)> lines = <(String, double)>[];
    int start = 0;
    final String text = caption.text;
    for (final ui.LineMetrics m in metrics) {
      // After a last line break, an empty line.
      final TextRange range = start >= text.length
          ? TextRange.collapsed(text.length)
          : tp.getLineBoundary(TextPosition(offset: start));
      String line = text.substring(range.start, range.end).trimRight();
      // The last line shown, cut with more text after it: as painted, with
      // an ellipsis. A line break of its own is not a cut.
      if (m.lineNumber == caption.maxLines - 1 &&
          range.end < text.trimRight().length &&
          !text.substring(range.end).startsWith(RegExp(r' *\n'))) {
        line = '$line…';
      }
      lines.add((line, m.baseline / scale));
      start = range.end;
      while (start < text.length && text[start] == ' ') {
        start++;
      }
      // This line's break only: the next one is a blank line.
      if (start < text.length && text[start] == '\n') {
        start++;
      }
    }
    final double height = tp.height / scale;
    tp.dispose();
    return FrameText._(
      caption,
      Rect.fromLTWH(left, top, width, height),
      fontSize,
      style,
      lines,
    );
  }
}

/// The frame of a code: its [title], [caption] and [card] around the
/// [code], in modules.
final class FrameLayout {
  /// Lays out [code] with [style]'s title, caption and card. [base] gives
  /// the font (BarcodeView: the app's).
  factory FrameLayout(
    SymbolLayout code,
    BarcodeStyle style, {
    TextStyle base = const TextStyle(),
  }) {
    // Lengths are fractions of the symbol itself, without its quiet zone,
    // and measured from it. The quiet zone is the least they can be, so it
    // is never added on top: text stays out of it, and a card's padding
    // already keeps it clear.
    final double q = code.quietZone.toDouble();
    // Left and right: the quiet zone, or the room of EAN/UPC digits outside.
    final double qx = code.marginX.toDouble();
    final double unit = code.width - 2 * qx;
    final BarcodeCard? card = style.card;
    final double pad = card == null ? 0 : card.padding * unit;
    final double side = card == null ? qx : math.max(pad, qx);
    final double width = unit + 2 * side;
    final double textLeft = card == null ? 0 : pad;
    final double textWidth = width - 2 * textLeft;
    final Color ink = textColorOf(style);

    // A card of another color keeps the code on its own ground, quiet
    // zone included: the text's band starts at that ground's edge.
    final Color? cardColor = card == null
        ? null
        : card.color ?? style.backgroundColor;
    final bool ownGround =
        cardColor != null &&
        cardColor != style.backgroundColor &&
        style.backgroundColor.a > 0;
    // Space from the code's edge (its ground's, or its modules') to the
    // capitals of the text, and from their baseline to the card's edge:
    // the same both ways, so that the text sits in the middle of its band.
    double space(BarcodeCaption t) => ownGround
        ? math.max(pad, t.gap * unit)
        : math.max(pad, math.max(t.gap * unit, q));
    final double edge = ownGround ? q : 0;

    FrameText? title;
    double contentTop;
    if (style.title case final BarcodeCaption t when t.text.isNotEmpty) {
      title = FrameText._measure(t, textLeft, pad, textWidth, unit, base, ink);
      if (card == null) {
        contentTop = title.rect.bottom + math.max(t.gap * unit, q);
      } else {
        final double s = space(t);
        title = title._at(math.max(0, s - title.inkTop));
        contentTop = math.max(
          title.rect.top + title.inkBottom + s + edge,
          // Descenders stay out of the quiet zone.
          ownGround ? 0 : title.rect.bottom + q,
        );
      }
    } else {
      contentTop = card == null ? q : math.max(pad, q);
    }
    final double contentBottom = contentTop + code.height - 2 * q;
    FrameText? caption;
    double bottom;
    if (style.caption case final BarcodeCaption c when c.text.isNotEmpty) {
      caption = FrameText._measure(
        c,
        textLeft,
        contentBottom + math.max(c.gap * unit, q),
        textWidth,
        unit,
        base,
        ink,
      );
      if (card == null) {
        bottom = caption.rect.bottom;
      } else {
        final double s = space(c);
        caption = caption._at(
          math.max(
            contentBottom + edge + s - caption.inkTop,
            // The line box stays out of the code's own ground.
            contentBottom + edge,
          ),
        );
        bottom = math.max(
          caption.rect.top + caption.inkBottom + s,
          caption.rect.bottom,
        );
      }
    } else {
      bottom = contentBottom + (card == null ? q : math.max(pad, q));
    }
    return FrameLayout._(
      code: code,
      width: width,
      height: bottom,
      codeOrigin: Offset(side - qx, contentTop - q),
      title: title,
      caption: caption,
      card: card,
      cardColor: cardColor,
      ownGround: ownGround,
      cardRadius: card == null ? 0 : card.radius * unit,
      shadowBlur: card == null ? 0 : card.elevation * unit,
    );
  }

  FrameLayout._({
    required this.code,
    required this.width,
    required this.height,
    required this.codeOrigin,
    required this.title,
    required this.caption,
    required this.card,
    required this.cardColor,
    required this.ownGround,
    required this.cardRadius,
    required this.shadowBlur,
  });

  /// The code's own layout.
  final SymbolLayout code;

  /// Total width and height, in modules.
  final double width;
  final double height;

  /// The code's top-left corner, in modules.
  final Offset codeOrigin;

  final FrameText? title;
  final FrameText? caption;
  final BarcodeCard? card;

  /// The card's color, `null` without a card.
  final Color? cardColor;

  /// Whether the code keeps its own background on the card: a square of
  /// [BarcodeStyle.backgroundColor], quiet zone included, on a card of
  /// another color.
  final bool ownGround;

  /// The card's corner radius, in modules.
  final double cardRadius;

  /// Blur of the card's shadow, in modules; 0 for none.
  final double shadowBlur;

  /// How far down the shadow falls, in modules.
  double get shadowOffset => shadowBlur / 2;

  /// The color of the shadow.
  static const Color shadowColor = Color(0x47000000);

  /// How far the shadow reaches past the frame on every side, in modules:
  /// the margin an export adds.
  double get outset => shadowBlur == 0 ? 0 : shadowBlur * 1.5 + shadowOffset;

  /// The card's shape, in modules.
  RRect get cardRRect => RRect.fromRectAndRadius(
    Rect.fromLTWH(0, 0, width, height),
    Radius.circular(cardRadius),
  );

  /// The code's box, in modules.
  Rect get codeRect => codeOrigin & Size(code.width * 1.0, code.height * 1.0);
}
