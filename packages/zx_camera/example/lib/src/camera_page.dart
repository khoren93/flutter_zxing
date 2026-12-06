// The first tab: one camera plugin, its live numbers, and the work on every
// frame. Switch the plugin and watch the numbers change.
import 'package:material_ui/material_ui.dart';
import 'package:zx_camera/zx_camera.dart';

import 'hub.dart';
import 'lanes.dart';
import 'look.dart';
import 'meter.dart';
import 'vision/overlay.dart';
import 'vision/seen.dart';
import 'works_sheet.dart';
import 'works.dart';

/// The Camera tab.
class CameraPage extends StatelessWidget {
  /// Creates the tab.
  const CameraPage({super.key});

  /// The works offered here; Frames is a test of diagnostics only.
  static final works = [
    for (final w in Work.values)
      if (w != Work.frames) w,
  ];

  /// The works with a button of their own: the first real tasks.
  static final shortcuts = WorkGroup.real.works.take(5).toList();

  @override
  Widget build(BuildContext context) {
    final hub = HubScope.of(context);
    final lane = hub.lane;
    final sides = Side.available;
    return ColoredBox(
      color: const Color(0xFF20262C),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (lane != null) lane.preview(context),
          _Problem(hub: hub),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Glass(
                    radius: 16,
                    padding: const EdgeInsets.all(0),
                    child: sides.length > 1
                        ? Segments<Side>(
                            label: 'Camera plugin',
                            values: sides,
                            selected: hub.side,
                            height: 44,
                            color: (side) => side.color,
                            text: (side) => side.label,
                            onChanged: (side) => hub.choose(side: side),
                          )
                        : const _OnlyOne(),
                  ),
                  const SizedBox(height: 8),
                  _Numbers(hub: hub),
                ],
              ),
            ),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: _Works(hub: hub)),
        ],
      ),
    );
  }
}

class _OnlyOne extends StatelessWidget {
  const _OnlyOne();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Text(
      'zx_camera · the camera plugin gives no frames here',
      style: TextStyle(fontSize: 13, color: Look.soft),
    ),
  );
}

/// The live numbers of the open plugin.
/// What the work found in the last frame: proof that it runs, and that both
/// plugins get the same from the same picture.
class _Result extends StatelessWidget {
  const _Result({required this.work, required this.value, required this.color});

  final Work work;
  final double? value;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Result: ${value == null ? 'none yet' : work.describe(value!)}',
    excludeSemantics: true,
    child: Row(
      children: [
        const Text('Result', style: Txt.small),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value == null ? '—' : work.describe(value!),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: Txt.number(12, color: color, weight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );
}

/// What a real task found in the last frame, in words.
class _Found extends StatelessWidget {
  const _Found({required this.text, required this.color});

  final String? text;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: false,
    label: 'Found: ${text ?? 'nothing yet'}',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0x0AFFFFFF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text ?? '—',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Look.text),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Numbers extends StatelessWidget {
  const _Numbers({required this.hub});

  final Hub hub;

  @override
  Widget build(BuildContext context) => Glass(
    radius: 16,
    padding: const EdgeInsets.all(10),
    border: hub.side.color.withValues(alpha: 0.33),
    child: ValueListenableBuilder<Reading?>(
      valueListenable: hub.meter,
      builder: (context, reading, _) {
        final color = hub.side.color;
        final frames = hub.work.takesFrames;
        String? number(double? value, int digits) =>
            value?.toStringAsFixed(digits);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text('Live', style: Txt.small),
                const Spacer(),
                Flexible(
                  child: Text(
                    hub.work.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Txt.small,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _Tile('CPU', number(reading?.cpu, 0), '%', color),
                const SizedBox(width: 6),
                _Tile('Memory', number(reading?.memory, 0), 'MB', color),
                const SizedBox(width: 6),
                _Tile(
                  'One frame',
                  frames
                      ? number(
                          reading?.frameCost,
                          reading?.frameCost != null &&
                                  reading!.frameCost! >= 10
                              ? 1
                              : 2,
                        )
                      : null,
                  'ms',
                  color,
                ),
                const SizedBox(width: 6),
                _Tile(
                  'Frames',
                  frames ? number(reading?.rate, 0) : null,
                  '/s',
                  color,
                ),
                if (energyCounted) ...[
                  const SizedBox(width: 6),
                  _Tile('Energy', number(reading?.energy, 0), 'mW', color),
                ],
              ],
            ),
            if (hub.work.isReal && hub.lane != null) ...[
              const SizedBox(height: 8),
              ValueListenableBuilder<Seen?>(
                valueListenable: hub.lane!.seen,
                builder: (context, seen, _) =>
                    _Found(text: seen?.summary, color: color),
              ),
            ] else if (hub.work.hasResult) ...[
              const SizedBox(height: 8),
              _Result(work: hub.work, value: hub.lane?.result, color: color),
            ],
          ],
        );
      },
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value, this.unit, this.color);

  final String label;
  final String? value;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      label: '$label ${value ?? 'none'} ${value == null ? '' : unit}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0x0AFFFFFF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: Look.muted),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: value ?? '—',
                      style: Txt.number(
                        17,
                        color: value == null ? Look.faint : color,
                      ),
                    ),
                    if (value != null)
                      TextSpan(
                        text: ' $unit',
                        style: const TextStyle(fontSize: 11, color: Look.soft),
                      ),
                  ],
                ),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The work on every frame.
class _Works extends StatelessWidget {
  const _Works({required this.hub});

  final Hub hub;

  @override
  Widget build(BuildContext context) {
    final lane = hub.lane;
    final shown = [
      if (!CameraPage.shortcuts.contains(hub.work)) hub.work,
      ...CameraPage.shortcuts,
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (lane != null && hub.work.isReal)
            _TaskPanel(key: ValueKey(lane), lane: lane),
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Text(
              'Work on every frame, the same code for both',
              style: TextStyle(
                fontSize: 11,
                color: Look.soft,
                shadows: [Shadow(blurRadius: 6)],
              ),
            ),
          ),
          Semantics(
            label: 'Work on every frame',
            container: true,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _AllWorks(hub: hub),
                  ),
                  for (final work in shown)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _Chip(
                        text: work.label,
                        selected: work == hub.work,
                        onTap: () => hub.choose(work: work),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the sheet of every work.
class _AllWorks extends StatelessWidget {
  const _AllWorks({required this.hub});

  final Hub hub;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'All works',
    excludeSemantics: true,
    child: Material(
      color: Look.glass,
      shape: const StadiumBorder(side: BorderSide(color: Look.edge)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () async {
          final work = await showWorks(
            context,
            works: CameraPage.works,
            selected: hub.work,
          );
          if (work != null) hub.choose(work: work);
        },
        child: const SizedBox(
          width: 48,
          height: 36,
          child: Icon(Icons.grid_view_rounded, size: 18, color: Look.text),
        ),
      ),
    ),
  );
}

/// What the real task found besides the picture, and its color to find.
class _TaskPanel extends StatefulWidget {
  const _TaskPanel({super.key, required this.lane});

  final Lane lane;

  @override
  State<_TaskPanel> createState() => _TaskPanelState();
}

class _TaskPanelState extends State<_TaskPanel> {
  @override
  Widget build(BuildContext context) {
    final lane = widget.lane;
    return ValueListenableBuilder<Seen?>(
      valueListenable: lane.seen,
      builder: (context, seen, _) => SeenPanel(
        seen: seen,
        color: lane.side.color,
        hue: lane.work == Work.color ? lane.hue : null,
        onHue: lane.work == Work.color
            ? (hue) => setState(() => lane.chooseHue(hue))
            : null,
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    button: true,
    child: Material(
      color: selected ? Look.text : Look.glass,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? Look.text : Look.edge),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? Look.ground : Look.text,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Why there is no picture: opening, or what went wrong.
class _Problem extends StatelessWidget {
  const _Problem({required this.hub});

  final Hub hub;

  @override
  Widget build(BuildContext context) {
    final lane = hub.lane;
    return ValueListenableBuilder<Object?>(
      valueListenable: lane?.error ?? ValueNotifier(null),
      builder: (context, error, _) {
        final problem = error ?? hub.laneError;
        if (problem == null) return const SizedBox.shrink();
        final denied =
            problem is ZxCameraException &&
                problem.code == ZxCameraErrorCode.permissionDenied ||
            problem.toString().contains('AccessDenied');
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Glass(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    denied ? 'The app may not use the camera.' : '$problem',
                    textAlign: TextAlign.center,
                    style: Txt.body,
                  ),
                  if (denied) ...[
                    const SizedBox(height: 10),
                    const TextButton(
                      onPressed: ZxCamera.openSettings,
                      child: Text('Open the settings'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
