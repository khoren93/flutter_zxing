// The Devices tab: the cameras of the phone, the resolution and frame rate
// asked for, and what the camera runs as. Sets the showcase camera.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zx_camera/zx_camera.dart';

import 'camera_problem.dart';
import 'dropdown.dart';
import 'hub.dart';
import 'look.dart';
import 'runner.dart';
import 'vision/models.dart';
import 'works.dart';

/// The Devices tab.
class DevicesPage extends StatefulWidget {
  /// Creates the tab.
  const DevicesPage({super.key});

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  late final ZxCamera _camera = HubScope.read(context).showcase;
  List<ZxCameraDevice> _devices = const [];
  StreamSubscription<List<ZxCameraDevice>>? _changes;
  late final Timer _tick;

  /// The camera makes frames only for tasks: one that does nothing with them,
  /// for the frame rate.
  late final ZxFrameTask<Object> _frames;

  static const _resolutions = [
    ZxCameraResolution.vga,
    ZxCameraResolution.hd,
    ZxCameraResolution.fullHd,
    ZxCameraResolution.uhd,
  ];
  static const _rates = [
    ZxFrameRate(30),
    ZxFrameRate(60),
    ZxFrameRate.range(15, 30),
  ];

  @override
  void initState() {
    super.initState();
    unawaited(
      ZxCamera.devices().then(
        (d) => mounted ? setState(() => _devices = d) : null,
      ),
    );
    _changes = ZxCamera.deviceChanges.listen(
      (d) => setState(() => _devices = d),
    );
    _camera.addListener(_changed);
    _frames = addWork(_camera, Work.frames, Models.none);
    // The frame rate.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _changed());
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    unawaited(_frames.cancel());
    _tick.cancel();
    _camera.removeListener(_changed);
    unawaited(_changes?.cancel());
    super.dispose();
  }

  void _configure(ZxCameraConfig config) =>
      unawaited(_camera.configure(config).catchError((_) {}));

  static String _resolution(ZxCameraResolution r) => switch (r.height) {
    480 => '640',
    720 => '720p',
    1080 => '1080p',
    _ => '4K',
  };

  static String _rate(ZxFrameRate r) =>
      r.min == r.max ? '${r.max.round()}' : '${r.min.round()}–${r.max.round()}';

  static String _detail(ZxCameraDevice d) => [
    d.facing.name,
    'zoom ${_n(d.minZoom)}–${_n(d.maxZoom)}',
    if (d.lensZooms.length > 1) 'lenses ${d.lensZooms.map(_n).join(' · ')}',
    if (d.hasTorch) 'torch',
    if (d.canFocus) 'focus' else 'fixed focus',
  ].join(' · ');

  static String _n(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final state = _camera.value;
    final config = _camera.config;
    final device = state.device;
    final geometry = state.geometry;
    final modes = device?.modes ?? const <ZxCameraMode>[];
    final biggest = modes.isEmpty
        ? null
        : modes.reduce(
            (a, b) => a.width * a.height >= b.width * b.height ? a : b,
          );
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(2, 0, 2, 14),
            child: Text('Devices and modes', style: Txt.title),
          ),
          const ShowcaseProblem(gap: 16),
          Dropdown<String>(
            label: 'Camera',
            value: device?.id,
            items: [
              for (final d in _devices)
                DropdownItem(d.id, d.name, detail: _detail(d)),
            ],
            onChanged: (id) => _configure(
              config.copyWith(selector: ZxCameraSelector.device(id)),
            ),
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.only(left: 2, bottom: 6),
            child: Text(
              'Resolution, the closest the camera has',
              style: TextStyle(fontSize: 12, color: Look.muted),
            ),
          ),
          Segments<ZxCameraResolution>(
            label: 'Resolution',
            values: _resolutions,
            selected: config.resolution,
            text: _resolution,
            onChanged: (r) => _configure(config.copyWith(resolution: r)),
          ),
          const SizedBox(height: 14),
          const Padding(
            padding: EdgeInsets.only(left: 2, bottom: 6),
            child: Text(
              'Frame rate',
              style: TextStyle(fontSize: 12, color: Look.muted),
            ),
          ),
          Segments<ZxFrameRate>(
            label: 'Frame rate',
            values: _rates,
            selected: config.frameRate,
            text: _rate,
            onChanged: (r) => _configure(config.copyWith(frameRate: r)),
          ),
          const SizedBox(height: 16),
          DecoratedBox(
            decoration: BoxDecoration(
              color: Look.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Look.line),
            ),
            child: Column(
              children: [
                InfoRow(
                  'State',
                  state.error?.message ??
                      state.interruption?.name ??
                      state.status.name,
                ),
                InfoRow(
                  'Running as',
                  geometry == null
                      ? '—'
                      : '${geometry.width}×${geometry.height} · ${_camera.stats.frameRate.toStringAsFixed(1)} fps · turned ${geometry.rotation}°',
                ),
                InfoRow(
                  'Modes',
                  biggest == null
                      ? '—'
                      : '${modes.length} · up to ${biggest.width}×${biggest.height}',
                ),
                InfoRow(
                  'Zoom',
                  device == null
                      ? '—'
                      : '${_n(device.minZoom)}–${_n(device.maxZoom)} · now ${_n(state.zoom)}',
                ),
                InfoRow(
                  'Exposure',
                  device == null
                      ? '—'
                      : '${_n(device.minExposureOffset)} … +${_n(device.maxExposureOffset)} EV',
                  last: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
