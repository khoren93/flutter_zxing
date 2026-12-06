// What a real task found, drawn over the preview of either plugin, and the
// panels above the works: the code's text, the page, the focus, the color.
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;

import 'package:material_ui/material_ui.dart';
import 'package:zx_camera/zx_camera.dart';

import '../look.dart';
import 'seen.dart';
import 'vision.dart';

/// [seen] over a preview laid out as [layout], in [color].
class SeenOverlay extends StatelessWidget {
  /// Creates the overlay.
  const SeenOverlay({
    super.key,
    required this.seen,
    required this.layout,
    required this.color,
  });

  /// What the task found, as it changes.
  final ValueListenable<Seen?> seen;

  /// Where the picture is.
  final ZxPreviewLayout layout;

  /// The plugin's color.
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: ValueListenableBuilder<Seen?>(
        valueListenable: seen,
        builder: (context, seen, _) => CustomPaint(
          size: Size.infinite,
          painter: _Painter(seen, layout, color),
        ),
      ),
    ),
  );
}

class _Painter extends CustomPainter {
  _Painter(this.seen, this.layout, this.color);

  final Seen? seen;
  final ZxPreviewLayout layout;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final seen = this.seen;
    if (seen == null) return;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    for (final mark in seen.marks) {
      switch (mark) {
        case Outline(:final points, :final label, :final dots):
          if (points.length < 2) continue;
          final view = [for (final p in points) layout.toView(p)];
          canvas.drawPath(Path()..addPolygon(view, true), line);
          for (final d in dots) {
            canvas.drawCircle(layout.toView(d), 3, fill);
          }
          if (label != null) {
            // Over the top left corner as the screen shows it.
            final top = view.reduce(
              (a, b) => a.dy + a.dx * 0.2 < b.dy + b.dx * 0.2 ? a : b,
            );
            _label(canvas, label, top, size);
          }
        case Tracks(:final from, :final to):
          final trail = Paint()
            ..color = color.withValues(alpha: 0.75)
            ..strokeWidth = 1.6;
          for (var i = 0; i < to.length; i++) {
            final end = layout.toView(to[i]);
            if (i < from.length) {
              canvas.drawLine(layout.toView(from[i]), end, trail);
            }
            canvas.drawCircle(end, 2.6, fill);
          }
        case Ring(:final center, :final radius, :final label):
          final c = layout.toView(center);
          final r = radius * layout.pictureRect.width;
          canvas.drawCircle(c, r, line);
          for (final d in const [
            Offset(0, -1),
            Offset(0, 1),
            Offset(-1, 0),
            Offset(1, 0),
          ]) {
            canvas.drawLine(c + d * (r + 4), c + d * (r + 16), line);
          }
          if (label != null) {
            _label(canvas, label, c + Offset(-r, -r - 6), size);
          }
        case Cells(:final columns, :final rows, :final lit):
          final cell = Paint()..color = color.withValues(alpha: 0.28);
          for (var r = 0; r < rows; r++) {
            for (var c = 0; c < columns; c++) {
              if (lit[r * columns + c] == 0) continue;
              final box = layout.pictureRectToView(
                Rect.fromLTWH(c / columns, r / rows, 1 / columns, 1 / rows),
              );
              canvas.drawRRect(
                RRect.fromRectAndRadius(
                  box.deflate(1),
                  const Radius.circular(3),
                ),
                cell,
              );
            }
          }
      }
    }
  }

  void _label(Canvas canvas, String text, Offset at, Size size) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: Txt.number(12, color: Look.ground, weight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final box = Rect.fromLTWH(
      at.dx.clamp(4, size.width - painter.width - 16),
      (at.dy - painter.height - 6).clamp(4, size.height - painter.height - 8),
      painter.width + 12,
      painter.height + 4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(5)),
      Paint()..color = color,
    );
    painter.paint(canvas, box.topLeft + const Offset(6, 2));
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.seen != seen || old.layout != layout || old.color != color;
}

/// What the task found that is not drawn on the picture: above the works.
class SeenPanel extends StatelessWidget {
  /// Creates the panel.
  const SeenPanel({
    super.key,
    required this.seen,
    required this.color,
    this.hue,
    this.onHue,
  });

  /// What the task found.
  final Seen? seen;

  /// The plugin's color.
  final Color color;

  /// The color to find, for the color task.
  final Hue? hue;

  /// Picks another color to find.
  final ValueChanged<Hue>? onHue;

  @override
  Widget build(BuildContext context) {
    final seen = this.seen;
    final children = <Widget>[
      if (onHue != null)
        _Hues(hue: hue ?? Hue.red, color: color, onHue: onHue!),
      if (seen?.text case final text?) _Code(text: text, color: color),
      if (seen?.page case final page?) _Page(page: page, color: color),
      if (seen?.level case final level?) _Focus(level: level, color: color),
    ];
    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: children,
      ),
    );
  }
}

class _Code extends StatelessWidget {
  const _Code({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Glass(
    border: color.withValues(alpha: 0.33),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: Row(
      children: [
        Icon(Icons.qr_code_2, color: color, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Look.text,
            ),
          ),
        ),
      ],
    ),
  );
}

/// The straightened page, as a picture.
class _Page extends StatefulWidget {
  const _Page({required this.page, required this.color});

  final Gray page;
  final Color color;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  ui.Image? _image;
  Gray? _making;

  @override
  void initState() {
    super.initState();
    _make();
  }

  @override
  void didUpdateWidget(_Page old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page) _make();
  }

  /// One picture at a time: a page that comes meanwhile waits for the next.
  void _make() {
    if (_making != null) return;
    final page = _making = widget.page;
    final rgba = Uint8List(page.width * page.height * 4);
    for (var i = 0; i < page.pixels.length; i++) {
      final v = page.pixels[i];
      rgba[i * 4] = v;
      rgba[i * 4 + 1] = v;
      rgba[i * 4 + 2] = v;
      rgba[i * 4 + 3] = 255;
    }
    ui.decodeImageFromPixels(
      rgba,
      page.width,
      page.height,
      ui.PixelFormat.rgba8888,
      (image) {
        _making = null;
        if (!mounted) {
          image.dispose();
          return;
        }
        setState(() {
          _image?.dispose();
          _image = image;
        });
        if (widget.page != page) scheduleMicrotask(_make);
      },
    );
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: Glass(
      border: widget.color.withValues(alpha: 0.33),
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          SizedBox(
            width: widget.page.width.toDouble(),
            height: widget.page.height.toDouble(),
            child: _image == null
                ? const ColoredBox(color: Look.raised)
                : RawImage(image: _image, fit: BoxFit.fill),
          ),
          const Text('Straightened', style: Txt.small),
        ],
      ),
    ),
  );
}

class _Focus extends StatelessWidget {
  const _Focus({required this.level, required this.color});

  final double level;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // A scale to three times the level of a sharp picture.
    const top = Sharpness.sharp * 3;
    final sharp = level >= Sharpness.sharp;
    return Semantics(
      label: '${sharp ? 'In focus' : 'Blurred'}, ${level.round()}',
      excludeSemantics: true,
      child: Glass(
        border: color.withValues(alpha: 0.33),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              children: [
                Text(
                  sharp ? 'In focus' : 'Blurred',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Look.text,
                  ),
                ),
                const Spacer(),
                Text('${level.round()}', style: Txt.number(15, color: color)),
              ],
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                return SizedBox(
                  height: 10,
                  child: Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Look.track,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      Container(
                        width: w * (level / top).clamp(0, 1),
                        decoration: BoxDecoration(
                          color: sharp ? color : Look.faint,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      Positioned(
                        left: w * Sharpness.sharp / top - 1,
                        top: 0,
                        bottom: 0,
                        child: Container(width: 2, color: Look.text),
                      ),
                    ],
                  ),
                );
              },
            ),
            Text(
              'blurred · sharp from ${Sharpness.sharp.round()}',
              style: Txt.small,
            ),
          ],
        ),
      ),
    );
  }
}

class _Hues extends StatelessWidget {
  const _Hues({required this.hue, required this.color, required this.onHue});

  final Hue hue;
  final Color color;
  final ValueChanged<Hue> onHue;

  static const _shades = {
    Hue.red: Color(0xFFD23B33),
    Hue.green: Color(0xFF3FA35B),
    Hue.blue: Color(0xFF2F6FB5),
    Hue.yellow: Color(0xFFE2B93B),
  };

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Glass(
      radius: 22,
      padding: const EdgeInsets.all(6),
      child: Semantics(
        label: 'Color to find',
        container: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            for (final h in Hue.values)
              Semantics(
                label: h.label,
                button: true,
                inMutuallyExclusiveGroup: true,
                checked: h == hue,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => onHue(h),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _shades[h],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: h == hue ? color : const Color(0x33FFFFFF),
                        width: h == hue ? 3 : 2,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
