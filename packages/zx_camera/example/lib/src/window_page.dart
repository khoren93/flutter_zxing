// The reading window: a part of the picture, set on the screen, that the
// processors read. It stays on the same place when the phone turns or the
// camera changes, because it is kept in fractions of the picture.
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:zx_camera/zx_camera.dart';

import 'look.dart';
import 'showcase.dart';

/// The page.
class WindowPage extends StatefulWidget {
  /// Shows the window on [camera].
  const WindowPage({super.key, required this.camera});

  /// The showcase camera.
  final ZxCamera camera;

  @override
  State<WindowPage> createState() => _WindowPageState();
}

class _WindowPageState extends State<WindowPage> {
  static const _start = Rect.fromLTRB(0.12, 0.3, 0.88, 0.52);

  Rect _window = _start;
  bool _onlyWindow = true;
  bool _sensor = false;
  ZxPreviewLayout? _layout;
  late final ZxFrameTask<double> _brightness = widget.camera.addProcessor(
    WindowBrightness.new,
    maxRate: 10,
  );
  double? _value;
  StreamSubscription<ZxImage>? _images;
  ui.Image? _copy;

  @override
  void initState() {
    super.initState();
    _brightness.send(_window);
    _brightness.results.listen((v) => setState(() => _value = v));
    _listen();
  }

  void _listen() {
    unawaited(_images?.cancel());
    _images = widget.camera
        .images(crop: _window, width: 120, upright: !_sensor, maxRate: 5)
        .listen((image) => _show(image.width, image.height, image.bytes));
  }

  void _show(int width, int height, Uint8List rgba) {
    ui.decodeImageFromPixels(rgba, width, height, ui.PixelFormat.rgba8888, (
      image,
    ) {
      if (!mounted) return image.dispose();
      setState(() {
        _copy?.dispose();
        _copy = image;
      });
    });
  }

  void _set(Rect window) {
    final r = Rect.fromLTRB(
      window.left.clamp(0, 0.95),
      window.top.clamp(0, 0.95),
      window.right.clamp(0.05, 1),
      window.bottom.clamp(0.05, 1),
    );
    if (r.width < 0.05 || r.height < 0.05) return;
    setState(() => _window = r);
    _brightness.send(_onlyWindow ? r : null);
  }

  @override
  void dispose() {
    unawaited(_brightness.cancel());
    unawaited(_images?.cancel());
    _copy?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = _layout;
    final geometry = widget.camera.value.geometry;
    final view = layout == null
        ? null
        : Rect.fromPoints(
            layout.toView(_window.topLeft),
            layout.toView(_window.bottomRight),
          );
    final pixels = geometry?.rectFromPicture(_window);
    String f(double v) => v.toStringAsFixed(2);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: const Color(0xFF20262C),
            child: ZxCameraPreview(
              widget.camera,
              overlayBuilder: (context, layout) {
                if (_layout != layout) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _layout = layout);
                  });
                }
                return _Window(
                  layout: layout,
                  window: _window,
                  onChanged: _set,
                  onEnd: _listen,
                  label:
                      '${f(_window.left)}, ${f(_window.top)} → ${f(_window.right)}, ${f(_window.bottom)}',
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: Align(
                alignment: Alignment.topCenter,
                child: Row(
                  children: [
                    Glass(
                      radius: 20,
                      child: IconButton(
                        tooltip: 'Back',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back, color: Look.text),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Glass(
                      radius: 12,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: const Text(
                        'Reading window',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Glass(
                      radius: 20,
                      child: TextButton(
                        style: TextButton.styleFrom(foregroundColor: Look.text),
                        onPressed: () {
                          _set(_start);
                          _listen();
                        },
                        child: const Text('Reset'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              child: Container(
                color: const Color(0xDB0B0D10),
                padding: EdgeInsets.fromLTRB(
                  12,
                  16,
                  12,
                  16 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(
                          child: Text(
                            'Drag the window or its corners. It is set in the picture, as the screen shows it, and stays on the same place when the phone turns or the camera changes.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Look.soft,
                              height: 1.45,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            width: 72,
                            height: 72,
                            color: const Color(0xFF20262C),
                            child: _copy == null
                                ? null
                                : RawImage(image: _copy, fit: BoxFit.contain),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Look.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Look.line),
                      ),
                      child: Column(
                        children: [
                          InfoRow(
                            'picture',
                            '${f(_window.left)}, ${f(_window.top)} · ${f(_window.width)} × ${f(_window.height)}',
                          ),
                          InfoRow(
                            'frame, pixels',
                            pixels == null
                                ? '—'
                                : 'x ${pixels.left.round()} y ${pixels.top.round()} · ${pixels.width.round()} × ${pixels.height.round()}',
                          ),
                          InfoRow(
                            'widget',
                            view == null
                                ? '—'
                                : '${view.left.round()}, ${view.top.round()} · ${view.width.round()} × ${view.height.round()}',
                          ),
                          InfoRow(
                            'brightness',
                            _value == null
                                ? '—'
                                : '${(_value! * 100).round()} % of ${_onlyWindow ? 'the window' : 'the picture'}',
                            last: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 2),
                      title: const Text(
                        'Processors read only the window',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: const Text(
                        'Cropped without a copy, by the row stride',
                        style: Txt.note,
                      ),
                      value: _onlyWindow,
                      onChanged: (on) {
                        setState(() => _onlyWindow = on);
                        _brightness.send(on ? _window : null);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 2),
                      title: const Text(
                        'Show the copy as the sensor gives it',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        geometry == null
                            ? 'Not turned, not mirrored'
                            : 'Not turned by ${geometry.rotation}°, not mirrored',
                        style: Txt.note,
                      ),
                      value: _sensor,
                      onChanged: (on) {
                        setState(() => _sensor = on);
                        _listen();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The window over the picture, with corners to drag.
class _Window extends StatelessWidget {
  const _Window({
    required this.layout,
    required this.window,
    required this.onChanged,
    required this.onEnd,
    required this.label,
  });

  final ZxPreviewLayout layout;
  final Rect window;
  final ValueChanged<Rect> onChanged;

  /// The copies follow the window when a drag ends.
  final VoidCallback onEnd;
  final String label;

  @override
  Widget build(BuildContext context) {
    final box = Rect.fromPoints(
      layout.toView(window.topLeft),
      layout.toView(window.bottomRight),
    );
    Offset delta(DragUpdateDetails d) => Offset(
      d.delta.dx / layout.pictureRect.width,
      d.delta.dy / layout.pictureRect.height,
    );
    Widget corner(Alignment at, Rect Function(Offset d) move) => Positioned(
      left: (at.x < 0 ? box.left : box.right) - 22,
      top: (at.y < 0 ? box.top : box.bottom) - 22,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: (d) => onChanged(move(delta(d))),
        onPanEnd: (_) => onEnd(),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Container(
              width: 14,
              height: 14,
              decoration: const BoxDecoration(
                color: Look.zx,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
    return Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _Shade(box))),
        Positioned.fromRect(
          rect: box,
          child: Semantics(
            label: 'Reading window, drag it or its corners',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (d) {
                final m = delta(d);
                final moved = window.shift(m);
                final dx = moved.left < 0
                    ? -moved.left
                    : moved.right > 1
                    ? 1 - moved.right
                    : 0.0;
                final dy = moved.top < 0
                    ? -moved.top
                    : moved.bottom > 1
                    ? 1 - moved.bottom
                    : 0.0;
                onChanged(moved.shift(Offset(dx, dy)));
              },
              onPanEnd: (_) => onEnd(),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Look.zx, width: 1.5),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: box.left,
          top: box.top - 30,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Look.zx,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(label, style: Txt.number(11, color: Look.ground)),
          ),
        ),
        corner(
          Alignment.topLeft,
          (d) => Rect.fromLTRB(
            window.left + d.dx,
            window.top + d.dy,
            window.right,
            window.bottom,
          ),
        ),
        corner(
          Alignment.topRight,
          (d) => Rect.fromLTRB(
            window.left,
            window.top + d.dy,
            window.right + d.dx,
            window.bottom,
          ),
        ),
        corner(
          Alignment.bottomLeft,
          (d) => Rect.fromLTRB(
            window.left + d.dx,
            window.top,
            window.right,
            window.bottom + d.dy,
          ),
        ),
        corner(
          Alignment.bottomRight,
          (d) => Rect.fromLTRB(
            window.left,
            window.top,
            window.right + d.dx,
            window.bottom + d.dy,
          ),
        ),
      ],
    );
  }
}

/// Darkens the picture outside the window.
class _Shade extends CustomPainter {
  _Shade(this.window);

  final Rect window;

  @override
  void paint(Canvas canvas, Size size) {
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(window, const Radius.circular(6)));
    canvas.drawPath(outside, Paint()..color = const Color(0x8C0B0D10));
  }

  @override
  bool shouldRepaint(_Shade old) => old.window != window;
}
