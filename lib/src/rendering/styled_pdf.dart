// BarcodeStyle.toPdf: one code and its frame as a PDF page, on the
// geometry of the PNG and the SVG (FrameLayout) and the PDF of
// BarcodeLabelSheet. Not exported from the package.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../writing/barcode_writer.dart';
import '../writing/symbol_layout.dart';
import 'barcode_style.dart';
import 'frame_layout.dart';
import 'label_sheet.dart';
import 'label_sheet_output.dart';
import 'logo_symbol.dart';
import 'symbol_shapes.dart';

/// The width of a code on a page of its own when none is given, in
/// millimetres.
const double defaultPdfWidth = 50;

/// How much of the paper a code takes when no width is given.
const double _paperShare = 0.75;

/// Resolution of the text of a frame, in dots per inch: as sharp as print.
const double _textDpi = 600;

/// Resolution of a card's shadow: soft, so a screen's is enough.
const double _shadowDpi = 150;

/// The logo's resolution, as a label sheet embeds it.
const double _logoDpi = 300;

/// [symbol] drawn with [style] as a one-page PDF: see `BarcodeStyle.toPdf`.
Future<Uint8List> styledPdf(
  BarcodeSymbol symbol,
  BarcodeStyle style, {
  double? width,
  PaperSize? paper,
}) async {
  assert(logoFits(symbol, style.logo), logoFitsMessage(symbol, style.logo!));
  if (style.gradient is SweepGradient) {
    throw UnsupportedError(
      'PDF has no sweep gradients: export a SweepGradient with toPng',
    );
  }
  final BarcodeSymbol shown = styledSymbol(symbol, style);
  final SymbolLayout layout = SymbolLayout(shown);
  final FrameLayout frame = FrameLayout(layout, style);
  final SymbolShapes shapes = SymbolShapes(shown, layout, style);

  // The drawing, in modules: the frame and the shadow's reach around it.
  final double o = frame.outset;
  final double modulesWide = frame.width + 2 * o;
  final double modulesHigh = frame.height + 2 * o;
  final double drawn;
  if (width != null) {
    if (!(width > 0) || width.isInfinite) {
      throw ArgumentError.value(width, 'width', 'must be positive');
    }
    drawn = width;
  } else if (paper != null) {
    drawn = math.min(
      paper.width * _paperShare,
      paper.height * _paperShare * modulesWide / modulesHigh,
    );
  } else {
    drawn = defaultPdfWidth;
  }
  // Millimetres per module.
  final double k = drawn / modulesWide;
  final double drawnHigh = modulesHigh * k;
  final double pageWidth = paper?.width ?? drawn;
  final double pageHeight = paper?.height ?? drawnHigh;
  if (paper != null && (drawn > paper.width || drawnHigh > paper.height)) {
    throw ArgumentError.value(
      width,
      'width',
      'makes the code ${_mm(drawn)} x ${_mm(drawnHigh)} mm, larger than '
          'the paper (${_mm(paper.width)} x ${_mm(paper.height)} mm)',
    );
  }
  // The frame's top-left corner on the page, in millimetres.
  final ui.Offset at = ui.Offset(
    (pageWidth - drawn) / 2 + o * k,
    (pageHeight - drawnHigh) / 2 + o * k,
  );

  final PdfWriter pdf = PdfWriter();
  final LogoBox? logoBox = shapes.logo;
  final BarcodeLogo? logo = style.logo;
  final PdfStyleResources shared = PdfStyleResources(
    pdf,
    logoBox == null || logo == null
        ? null
        : await loadPdfLogo(
            logo,
            math.max(32, logoBox.rect.width * k / 25.4 * _logoDpi),
          ),
  );
  final PdfPageResources resources = PdfPageResources(shared);
  final StringBuffer out = StringBuffer()
    ..write('q\n')
    ..write(pdfMillimetres(pageHeight))
    // The frame in modules.
    ..write('q ${_f(k)} 0 0 ${_f(k)} ${_f(at.dx)} ${_f(at.dy)} cm\n');

  final ui.Color? cardColor = frame.cardColor;
  if (cardColor != null) {
    if (frame.shadowBlur > 0) {
      final ui.Rect area = ui.Rect.fromLTWH(-o, -o, modulesWide, modulesHigh);
      final SheetLogo shadow = await _drawn(area, k, _shadowDpi, (
        ui.Canvas canvas,
        double m,
      ) {
        canvas.drawRRect(
          _scaled(
            frame.cardRRect,
            m,
          ).shift(ui.Offset(0, frame.shadowOffset * m)),
          ui.Paint()
            ..color = FrameLayout.shadowColor
            ..maskFilter = ui.MaskFilter.blur(
              ui.BlurStyle.normal,
              Shadow.convertRadiusToSigma(frame.shadowBlur * m),
            ),
        );
      });
      _image(out, resources.image(shadow), area);
    }
    if (cardColor.a > 0) {
      out.write('${_rgb(cardColor)} rg\n');
      _roundedRect(out, frame.cardRRect);
      out.write('f\n');
    }
  } else if (_painted(style.backgroundColor)) {
    out.write(
      '${_rgb(style.backgroundColor)} rg\n'
      '0 0 ${_f(frame.width)} ${_f(frame.height)} re f\n',
    );
  }
  // A card of another color: the code keeps its own background.
  final ui.Rect code = frame.codeRect;
  if (cardColor != null &&
      cardColor != style.backgroundColor &&
      style.backgroundColor.a > 0) {
    out.write(
      '${_rgb(style.backgroundColor)} rg\n'
      '${_f(code.left)} ${_f(code.top)} ${_f(code.width)} ${_f(code.height)} '
      're f\n',
    );
  }
  out.write('0 g\n');
  // pdfCode draws in millimetres: the frame's space is undone around it.
  out.write('Q\n');
  pdfCode(
    out,
    shown,
    layout,
    style,
    ui.Rect.fromLTWH(
      at.dx + code.left * k,
      at.dy + code.top * k,
      code.width * k,
      code.height * k,
    ),
    pageHeight,
    resources,
  );
  final List<FrameText> texts = <FrameText>[?frame.title, ?frame.caption];
  if (texts.isNotEmpty) {
    out.write('q ${_f(k)} 0 0 ${_f(k)} ${_f(at.dx)} ${_f(at.dy)} cm\n');
  }
  for (final FrameText t in texts) {
    final SheetLogo text = await _drawn(t.rect, k, _textDpi, (
      ui.Canvas canvas,
      double m,
    ) {
      final TextPainter painter = t.painter(m, ui.TextDirection.ltr);
      painter.paint(canvas, t.rect.topLeft * m);
      painter.dispose();
    });
    _image(out, resources.image(text), t.rect);
  }
  if (texts.isNotEmpty) {
    out.write('Q\n');
  }
  out.write('Q\n');
  pdf.addPage(
    pageWidth,
    pageHeight,
    out.toString(),
    resources: resources.entries,
  );
  return pdf.close();
}

/// [area] (modules, of a frame drawn [k] millimetres a module) painted by
/// [paint] at [dpi], as pixels for the PDF. [paint] draws in the frame's
/// pixels, [area]'s top left at the image's: it gets the canvas and the
/// pixels per module.
Future<SheetLogo> _drawn(
  ui.Rect area,
  double k,
  double dpi,
  void Function(ui.Canvas canvas, double pixelsPerModule) paint,
) async {
  final double m = k / 25.4 * dpi;
  final int w = math.max(1, (area.width * m).ceil());
  final int h = math.max(1, (area.height * m).ceil());
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final ui.Canvas canvas = ui.Canvas(recorder)
    ..translate(-area.left * m, -area.top * m);
  paint(canvas, m);
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(w, h);
  picture.dispose();
  try {
    return await pdfPixels(image);
  } finally {
    image.dispose();
  }
}

/// Draws the image [name] into [box], in a space with y down.
void _image(StringBuffer out, String name, ui.Rect box) {
  // Image space is a unit square, y up. The image covers whole pixels, a
  // little past the box: it is drawn at its own proportions.
  out.write(
    'q ${_f(box.width)} 0 0 ${_f(-box.height)} ${_f(box.left)} '
    '${_f(box.bottom)} cm /$name Do Q\n',
  );
}

/// [r] as a closed path: four corner curves (the circle's 0.5523).
void _roundedRect(StringBuffer out, ui.RRect r) {
  final double radius = math.min(r.tlRadiusX, math.min(r.width, r.height) / 2);
  final double c = radius * (1 - 0.5522847498);
  final double l = r.left, t = r.top, rt = r.right, b = r.bottom;
  out
    ..write('${_f(l + radius)} ${_f(t)} m\n')
    ..write('${_f(rt - radius)} ${_f(t)} l\n')
    ..write('${_f(rt - c)} ${_f(t)} ${_f(rt)} ${_f(t + c)} ')
    ..write('${_f(rt)} ${_f(t + radius)} c\n')
    ..write('${_f(rt)} ${_f(b - radius)} l\n')
    ..write('${_f(rt)} ${_f(b - c)} ${_f(rt - c)} ${_f(b)} ')
    ..write('${_f(rt - radius)} ${_f(b)} c\n')
    ..write('${_f(l + radius)} ${_f(b)} l\n')
    ..write('${_f(l + c)} ${_f(b)} ${_f(l)} ${_f(b - c)} ')
    ..write('${_f(l)} ${_f(b - radius)} c\n')
    ..write('${_f(l)} ${_f(t + radius)} l\n')
    ..write('${_f(l)} ${_f(t + c)} ${_f(l + c)} ${_f(t)} ')
    ..write('${_f(l + radius)} ${_f(t)} c\n')
    ..write('h\n');
}

ui.RRect _scaled(ui.RRect r, double m) => ui.RRect.fromLTRBR(
  r.left * m,
  r.top * m,
  r.right * m,
  r.bottom * m,
  ui.Radius.circular(r.tlRadiusX * m),
);

/// Whether [c] is painted: not transparent and not the paper's white.
bool _painted(ui.Color c) => c.a > 0 && c.toARGB32() != 0xFFFFFFFF;

/// [c] as PDF RGB components, opaque.
String _rgb(ui.Color c) {
  final int v = c.toARGB32();
  return '${_f(((v >> 16) & 0xFF) / 255)} ${_f(((v >> 8) & 0xFF) / 255)} '
      '${_f((v & 0xFF) / 255)}';
}

/// [v] with at most 4 decimals, without trailing zeros.
String _f(double v) {
  final String s = v.toStringAsFixed(4);
  final String t = s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
  return t == '-0' ? '0' : t;
}

String _mm(double v) => v.toStringAsFixed(1);
