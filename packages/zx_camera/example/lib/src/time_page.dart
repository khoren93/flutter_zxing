// Where the time of a frame goes: getting it, copying it for C, and the work.
// The work is the same code on both sides; the difference is how the frame
// gets to it.
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'lanes.dart';
import 'look.dart';
import 'report.dart';
import 'results_page.dart';
import 'works.dart';

/// The parts of a frame's time, in CPU milliseconds.
class _Parts {
  _Parts(Report report, Work work, Side side)
    : total = report.frameCost(work, side),
      delivery = report.delivery(side) ?? 0,
      copy = side == Side.plugin ? report.run(work, side)?.copyTime ?? 0 : 0;

  final double? total;
  final double delivery;
  final double copy;

  double get work => math.max(0, (total ?? 0) - delivery - copy);
}

/// The page.
class TimePage extends StatefulWidget {
  /// Shows [report].
  const TimePage(this.report, {super.key});

  /// What diagnostics found.
  final Report report;

  @override
  State<TimePage> createState() => _TimePageState();
}

class _TimePageState extends State<TimePage> {
  late Work _work = _works.contains(Work.edges) ? Work.edges : _works.first;

  late final _works = [
    for (final w in widget.report.works)
      if (w.takesFrames) w,
  ];

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final sides = [
      for (final side in Side.values)
        if (report.run(_work, side) != null) side,
    ];
    final parts = {for (final side in sides) side: _Parts(report, _work, side)};
    final widest = parts.values
        .map((p) => p.total ?? 0)
        .fold<double>(0.001, math.max);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Look.ground,
        title: const Text('Where time goes', style: Txt.title),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'One frame of ${testName(_work).toLowerCase()}, in CPU time beyond the preview. '
                  'The work is the same code on both sides; the difference is how the frame gets to it.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Look.soft,
                    height: 1.4,
                  ),
                ),
                for (final side in sides) ...[
                  const SizedBox(height: 14),
                  _Stack(side: side, parts: parts[side]!, widest: widest),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _line(
                  const Text(
                    'One frame, ms · tap a test',
                    style: TextStyle(fontSize: 11, color: Look.muted),
                  ),
                  [
                    for (final side in Side.values)
                      Text(
                        side.label,
                        style: TextStyle(fontSize: 11, color: side.color),
                      ),
                    const Text(
                      'faster',
                      style: TextStyle(fontSize: 11, color: Look.muted),
                    ),
                  ],
                ),
                for (final work in _works) _test(report, work),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _test(Report report, Work work) {
    final ours = report.frameCost(work, Side.zx);
    final theirs = report.frameCost(work, Side.plugin);
    String ms(double? v) =>
        v == null ? '—' : v.toStringAsFixed(v >= 10 ? 1 : 2);
    final times = ours == null || theirs == null || ours <= 0
        ? null
        : theirs / ours;
    return Semantics(
      selected: work == _work,
      button: true,
      child: InkWell(
        onTap: () => setState(() => _work = work),
        child: Container(
          color: work == _work ? Look.zx.withValues(alpha: 0.06) : null,
          child: _line(
            Text(testName(work), style: const TextStyle(fontSize: 13)),
            [
              Text(ms(ours), style: Txt.number(12, weight: FontWeight.w500)),
              Text(ms(theirs), style: Txt.number(12, weight: FontWeight.w500)),
              Text(
                times == null
                    ? '—'
                    : '${times.toStringAsFixed(times >= 10 ? 0 : 1)}×',
                style: Txt.number(
                  12,
                  color: times != null && times < 1 ? Look.worse : Look.zx,
                  weight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(Widget name, List<Widget> values) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Look.line)),
    ),
    child: Row(
      children: [
        Expanded(child: name),
        for (final value in values)
          SizedBox(
            width: 68,
            child: Align(alignment: Alignment.centerRight, child: value),
          ),
      ],
    ),
  );
}

class _Stack extends StatelessWidget {
  const _Stack({required this.side, required this.parts, required this.widest});

  final Side side;
  final _Parts parts;
  final double widest;

  int _flex(double value) => (value / widest * 1000).round();

  int _rest(List<(String, double, Color)> pieces) =>
      math.max(0, 1000 - pieces.fold<int>(0, (a, p) => a + _flex(p.$2)));

  @override
  Widget build(BuildContext context) {
    final pieces = <(String, double, Color)>[
      ('frame to the code', parts.delivery, side.color.withValues(alpha: 0.45)),
      if (side == Side.plugin)
        (
          kIsWeb ? 'gray of the RGBA' : 'copy to native memory',
          parts.copy,
          side.color.withValues(alpha: 0.7),
        ),
      ('the work', parts.work, side.color),
    ];
    String ms(double v) => '${v.toStringAsFixed(v >= 10 ? 1 : 2)} ms';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              side.label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: side.color,
              ),
            ),
            const Spacer(),
            Text(
              parts.total == null ? '—' : ms(parts.total!),
              style: Txt.number(13),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            height: 22,
            color: Look.track,
            child: Row(
              children: [
                for (final (_, value, color) in pieces)
                  if (_flex(value) > 0)
                    Expanded(
                      flex: _flex(value),
                      child: ColoredBox(color: color),
                    ),
                if (_rest(pieces) > 0)
                  Expanded(flex: _rest(pieces), child: const SizedBox()),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          [for (final (name, value, _) in pieces) '$name ${ms(value)}']
              .join(' · '),
          style: const TextStyle(fontSize: 11, color: Look.muted, height: 1.4),
        ),
      ],
    );
  }
}
