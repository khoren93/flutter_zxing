// Diagnostics on screen: the camera of the run going on above, the tests
// below, in equal halves.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'diagnostics.dart';
import 'hub.dart';
import 'lanes.dart';
import 'look.dart';
import 'results_page.dart';
import 'works.dart';

/// Runs diagnostics and returns their report.
class DiagnosticsPage extends StatefulWidget {
  /// Creates the page.
  const DiagnosticsPage({super.key, this.set = TestSet.all});

  /// The tests to run.
  final TestSet set;

  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage>
    with WidgetsBindingObserver {
  late final Diagnostics _run = Diagnostics(widget.set);
  String? _stopped;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_start());
  }

  Future<void> _start() async {
    final hub = HubScope.read(context);
    final before = hub.area;
    hub.area = Area.none;
    await hub.settled;
    await screen.invokeMethod<void>('keepOn', true).catchError((_) {});
    final report = await _run.start();
    await screen.invokeMethod<void>('keepOn', false).catchError((_) {});
    hub.area = before;
    if (!mounted) return;
    if (report != null) Navigator.of(context).pop(report);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (!_run.cancelled) {
        _run.cancel();
        setState(
          () => _stopped = 'Diagnostics stopped: the app left the screen.',
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _run.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: _run,
      builder: (context, _) => Column(
        children: [
          Expanded(
            child: _Camera(run: _run, stopped: _stopped),
          ),
          Expanded(
            child: SafeArea(top: false, child: _Table(run: _run)),
          ),
        ],
      ),
    ),
  );
}

class _Camera extends StatelessWidget {
  const _Camera({required this.run, required this.stopped});

  final Diagnostics run;
  final String? stopped;

  @override
  Widget build(BuildContext context) {
    final lane = run.lane;
    final index = run.index.clamp(0, run.plan.length - 1);
    final (work, side) = run.plan[index];
    final left = run.left;
    final done = run.cancelled ? run.runs.length : index + _fraction(run);
    return ColoredBox(
      color: const Color(0xFF20262C),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (lane != null) lane.preview(context),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Glass(
                        radius: 12,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: const Text(
                          'Diagnostics',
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
                          style: TextButton.styleFrom(
                            foregroundColor: Look.text,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(stopped == null ? 'Cancel' : 'Close'),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Glass(
                    padding: const EdgeInsets.all(12),
                    child: stopped != null
                        ? Text(stopped!, style: Txt.body)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: side.color,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${side.label} · ${testName(work)}',
                                    style: Txt.number(
                                      12,
                                      color: Look.ground,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Text(
                                    'Test ${index + 1} of ${run.plan.length} · ${switch (run.phase) {
                                      Phase.cooling => 'cooling down',
                                      Phase.freeing => 'freeing memory',
                                      Phase.opening => 'opening',
                                      Phase.settling => 'settling',
                                      Phase.measuring => 'measuring',
                                    }}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')} left',
                                    style: Txt.number(
                                      12,
                                      color: Look.muted,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: done / run.plan.length,
                                  minHeight: 8,
                                  color: side.color,
                                  backgroundColor: Look.track,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Keep the phone still; the screen stays on.',
                                style: Txt.note,
                              ),
                            ],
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

  static double _fraction(Diagnostics run) => switch (run.phase) {
    Phase.cooling || Phase.freeing || Phase.opening => 0,
    Phase.settling => 0.1,
    Phase.measuring =>
      0.17 + 0.83 * run.measured / Diagnostics.measure.inSeconds,
  };
}

class _Table extends StatelessWidget {
  const _Table({required this.run});

  final Diagnostics run;

  @override
  Widget build(BuildContext context) {
    final sides = Diagnostics.sides;
    final works = run.works;
    final current = run.cancelled || run.index >= run.plan.length
        ? null
        : run.plan[run.index];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Panel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            _row(
              const SizedBox(width: 18),
              const Text(
                'CPU, 25 s each',
                style: TextStyle(fontSize: 11, color: Look.muted),
              ),
              [
                for (final side in sides)
                  Text(
                    side.label,
                    style: TextStyle(fontSize: 11, color: side.color),
                  ),
              ],
              last: false,
            ),
            if (works.length <= _fitting)
              for (final (i, work) in works.indexed)
                Expanded(child: _test(i, work, works, sides, current))
            else
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final (i, work) in works.indexed)
                      SizedBox(
                        height: 36,
                        child: _test(i, work, works, sides, current),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Rows that share the height; more scroll.
  static const _fitting = 9;

  Widget _test(
    int i,
    Work work,
    List<Work> works,
    List<Side> sides,
    (Work, Side)? current,
  ) => _row(
    _mark(work, current),
    Text(
      testName(work),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 13),
    ),
    [for (final side in sides) _value(work, side, current)],
    last: i == works.length - 1,
    lit: current?.$1 == work,
  );

  Widget _row(
    Widget mark,
    Widget name,
    List<Widget> values, {
    required bool last,
    bool lit = false,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: lit ? Look.text.withValues(alpha: 0.04) : null,
      border: last ? null : const Border(bottom: BorderSide(color: Look.line)),
    ),
    child: Row(
      children: [
        SizedBox(width: 18, child: mark),
        const SizedBox(width: 8),
        Expanded(child: name),
        for (final value in values)
          SizedBox(
            width: 72,
            child: Align(alignment: Alignment.centerRight, child: value),
          ),
      ],
    ),
  );

  Widget _mark(Work work, (Work, Side)? current) {
    final finished = Diagnostics.sides.every(
      (side) => run.run(work, side) != null,
    );
    if (finished) return const Icon(Icons.check, size: 16, color: Look.zx);
    if (current?.$1 == work) {
      return const SizedBox(
        width: 12,
        height: 12,
        child: CircularProgressIndicator(strokeWidth: 2, color: Look.text),
      );
    }
    return Center(
      child: Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: Look.track,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _value(Work work, Side side, (Work, Side)? current) {
    final style = Txt.number(12, color: side.color, weight: FontWeight.w500);
    final done = run.run(work, side);
    if (done != null) {
      return Text(
        done.ok ? '${done.cpu.round()} %' : 'failed',
        style: done.ok ? style : style.copyWith(color: Look.worse),
      );
    }
    if (current == (work, side)) {
      final seconds = run.phase == Phase.measuring ? run.measured : 0;
      return Text('0:${seconds.toString().padLeft(2, '0')}', style: style);
    }
    return Text('—', style: style.copyWith(color: Look.faint));
  }
}
