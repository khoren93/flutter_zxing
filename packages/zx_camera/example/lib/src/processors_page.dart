// The Processors tab: what zx_camera can do with frames, each kind once.
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:zx_camera/zx_camera.dart';

import 'brightness.dart';
import 'camera_problem.dart';
import 'hub.dart';
import 'look.dart';
import 'showcase.dart';
import 'window_page.dart';

/// The Processors tab.
class ProcessorsPage extends StatefulWidget {
  /// Creates the tab.
  const ProcessorsPage({super.key});

  @override
  State<ProcessorsPage> createState() => _ProcessorsPageState();
}

class _ProcessorsPageState extends State<ProcessorsPage> {
  late final ZxCamera _camera = HubScope.read(context).showcase;
  late final ZxFrameTask<double> _brightness = addBrightness(_camera);
  late final ZxFrameTask<GrayPicture> _edges = _camera.process(
    edgeMap,
    maxRate: 15,
  );
  late final ZxFrameTask<double> _motion = _camera.addProcessor(
    MotionProcessor.new,
    maxRate: 10,
  )..enabled = false;
  StreamSubscription<ZxImage>? _images;
  final _Rates _rates = _Rates();
  double? _brightnessValue;
  double? _motionValue;
  ui.Image? _edgeImage;
  ui.Image? _copy;
  int _copies = 0;
  bool _copying = true;
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _brightness.results.listen((v) => _brightnessValue = v);
    _motion.results.listen((v) => _motionValue = v);
    _edges.results.listen((edges) async {
      final image = await _picture(
        edges.width,
        edges.height,
        _tint(edges.bytes),
      );
      if (!mounted) return image.dispose();
      setState(() {
        _edgeImage?.dispose();
        _edgeImage = image;
      });
    });
    _listenImages();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _rates.tick({'b': _brightness, 'e': _edges, 'm': _motion}, _copies);
      });
    });
  }

  void _listenImages() {
    _images = _camera.images(width: 64, upright: true, maxRate: 10).listen((
      image,
    ) async {
      _copies++;
      final picture = await _picture(image.width, image.height, image.bytes);
      if (!mounted) return picture.dispose();
      setState(() {
        _copy?.dispose();
        _copy = picture;
      });
    });
  }

  @override
  void dispose() {
    _tick.cancel();
    unawaited(_images?.cancel());
    unawaited(_brightness.cancel());
    unawaited(_edges.cancel());
    unawaited(_motion.cancel());
    _edgeImage?.dispose();
    _copy?.dispose();
    super.dispose();
  }

  static Uint8List _tint(Uint8List gray) {
    final rgba = Uint8List(gray.length * 4);
    for (var i = 0; i < gray.length; i++) {
      final v = gray[i];
      rgba[i * 4] = v * 92 ~/ 255;
      rgba[i * 4 + 1] = v * 225 ~/ 255;
      rgba[i * 4 + 2] = v * 230 ~/ 255;
      rgba[i * 4 + 3] = 255;
    }
    return rgba;
  }

  static Future<ui.Image> _picture(int width, int height, Uint8List rgba) {
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba,
      width,
      height,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 150 + MediaQuery.paddingOf(context).top,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: const Color(0xFF20262C),
              child: ZxCameraPreview(_camera),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Row(
                    children: [
                      Glass(
                        radius: 12,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: const Text(
                          'Processors',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Glass(
                        radius: 8,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: 'frames ',
                                style: TextStyle(color: Look.muted),
                              ),
                              TextSpan(
                                text:
                                    '${_camera.stats.frameRate.toStringAsFixed(1)}/s',
                              ),
                            ],
                          ),
                          style: Txt.number(12, weight: FontWeight.w400),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
          children: [
            const ShowcaseProblem(gap: 10),
            _Card(
              title: 'Brightness',
              detail: brightnessDetail,
              task: _brightness,
              onToggle: () =>
                  setState(() => _brightness.enabled = !_brightness.enabled),
              numbers: [
                ('result', _brightnessValue?.toStringAsFixed(2) ?? '—'),
                ('rate', '${_rates['b']}/s'),
                ('time', _ms(_brightness.stats.processingTime)),
                ('skipped', '${_brightness.stats.skipped}'),
              ],
            ),
            const SizedBox(height: 10),
            _Card(
              title: 'Edges',
              detail: 'Dart isolate · Sobel on a 128 px copy · at most 15/s',
              task: _edges,
              onToggle: () => setState(() => _edges.enabled = !_edges.enabled),
              picture: _edgeImage,
              numbers: [
                ('rate', '${_rates['e']}/s'),
                ('time', _ms(_edges.stats.processingTime)),
                ('latency', _ms(_edges.stats.latency)),
              ],
            ),
            const SizedBox(height: 10),
            _Card(
              title: 'Motion',
              detail: 'Dart isolate, state of its own · at most 10/s',
              task: _motion,
              onToggle: () =>
                  setState(() => _motion.enabled = !_motion.enabled),
              numbers: [
                (
                  'moved',
                  _motionValue == null
                      ? '—'
                      : '${(_motionValue! * 100).round()}%',
                ),
                ('rate', '${_rates['m']}/s'),
                ('time', _ms(_motion.stats.processingTime)),
              ],
            ),
            const SizedBox(height: 10),
            _ImagesCard(
              picture: _copy,
              rate: _rates.copies,
              on: _copying,
              onToggle: () => setState(() {
                _copying = !_copying;
                if (_copying) {
                  _listenImages();
                } else {
                  unawaited(_images?.cancel());
                  _images = null;
                }
              }),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Look.text,
                side: const BorderSide(color: Look.edge),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => WindowPage(camera: _camera)),
              ),
              icon: const Icon(Icons.crop_free, size: 18),
              label: const Text('Reading window'),
            ),
          ],
        ),
      ),
    ],
  );

  static String _ms(Duration time) {
    final ms = time.inMicroseconds / 1000;
    return '${ms.toStringAsFixed(ms >= 10 ? 0 : 1)}ms';
  }
}

/// Frames a second of each task, from one tick to the next.
class _Rates {
  final Map<String, int> _last = {};
  final Map<String, int> _rates = {};
  int _lastCopies = 0;
  int copies = 0;

  void tick(Map<String, ZxFrameTask<Object>> tasks, int copiesNow) {
    for (final MapEntry(:key, :value) in tasks.entries) {
      final processed = value.stats.processed;
      _rates[key] = processed - (_last[key] ?? processed);
      _last[key] = processed;
    }
    copies = copiesNow - _lastCopies;
    _lastCopies = copiesNow;
  }

  int operator [](String key) => _rates[key] ?? 0;
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.detail,
    required this.task,
    required this.onToggle,
    required this.numbers,
    this.picture,
  });

  final String title;
  final String detail;
  final ZxFrameTask<Object> task;
  final VoidCallback onToggle;
  final List<(String, String)> numbers;
  final ui.Image? picture;

  @override
  Widget build(BuildContext context) => Panel(
    border: task.enabled ? Look.zx.withValues(alpha: 0.35) : Look.line,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Head(
          title: title,
          detail: detail,
          on: task.enabled,
          onToggle: onToggle,
        ),
        if (task.enabled) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              if (picture != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 96,
                    height: 54,
                    child: RawImage(image: picture, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              for (final (name, value) in numbers)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(fontSize: 10, color: Look.muted),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        value,
                        style: Txt.number(15, weight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    ),
  );
}

class _Head extends StatelessWidget {
  const _Head({
    required this.title,
    required this.detail,
    required this.on,
    required this.onToggle,
  });

  final String title;
  final String detail;
  final bool on;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              detail,
              style: const TextStyle(fontSize: 12, color: Look.muted),
            ),
          ],
        ),
      ),
      Switch(value: on, onChanged: (_) => onToggle()),
    ],
  );
}

class _ImagesCard extends StatelessWidget {
  const _ImagesCard({
    required this.picture,
    required this.rate,
    required this.on,
    required this.onToggle,
  });

  final ui.Image? picture;
  final int rate;
  final bool on;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Panel(
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            width: 40,
            height: 72,
            color: const Color(0xFF20262C),
            child: on && picture != null
                ? RawImage(image: picture, fit: BoxFit.cover)
                : null,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _Head(
            title: 'Images',
            detail:
                'Copies: RGBA, 64 px wide, upright · ${on ? '$rate/s' : 'off'}',
            on: on,
            onToggle: onToggle,
          ),
        ),
      ],
    ),
  );
}
