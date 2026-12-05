// The Results tab: a button for diagnostics until there is a report, then
// what it found.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'diagnostics_page.dart';
import 'hub.dart';
import 'lanes.dart';
import 'look.dart';
import 'report.dart';
import 'time_page.dart';
import 'works.dart';

/// The Results tab.
class ResultsPage extends StatelessWidget {
  /// Creates the tab.
  const ResultsPage({super.key});

  /// Runs diagnostics, and keeps their report.
  static Future<void> diagnose(BuildContext context) async {
    final hub = HubScope.read(context);
    final report = await Navigator.of(context).push<Report>(
      MaterialPageRoute(
        builder: (_) => const DiagnosticsPage(),
        fullscreenDialog: true,
      ),
    );
    if (report != null) hub.keep(report);
  }

  @override
  Widget build(BuildContext context) {
    final report = HubScope.of(context).report;
    return SafeArea(
      bottom: false,
      child: report == null ? const _Empty() : _Found(report),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Results', style: Txt.title),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _Bars(),
                  const SizedBox(height: 22),
                  const Text(
                    'No results yet',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(
                      style: const TextStyle(
                        fontSize: 14,
                        color: Look.soft,
                        height: 1.5,
                      ),
                      children: [
                        const TextSpan(
                          text: 'Diagnostics runs the same tests on ',
                        ),
                        TextSpan(
                          text: Side.zx.label,
                          style: const TextStyle(color: Look.zx),
                        ),
                        if (Side.available.length > 1) ...[
                          const TextSpan(text: ' and on '),
                          TextSpan(
                            text: Side.plugin.label,
                            style: const TextStyle(color: Look.plugin),
                          ),
                        ],
                        const TextSpan(
                          text: ', and shows how much CPU, memory and time each one takes.',
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '· ${Work.values.length} tests on each plugin, 30 s each',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Look.soft,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '· about ${(Work.values.length * Side.available.length * 32 / 60).ceil()} minutes',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Look.soft,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '· keep the phone still, the screen stays on',
                          style: TextStyle(fontSize: 13, color: Look.soft),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Look.zx,
            foregroundColor: Look.ground,
            minimumSize: const Size.fromHeight(56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: () => ResultsPage.diagnose(context),
          icon: const Icon(Icons.monitor_heart_outlined),
          label: const Text('Run diagnostics'),
        ),
      ],
    ),
  );
}

/// A picture of what is to come: pairs of bars.
class _Bars extends StatelessWidget {
  const _Bars();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: 110,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, h) in [34.0, 104.0, 0.0, 46.0, 96.0].indexed)
            Container(
              width: h == 0 ? 14 : 28,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: i.isEven ? Look.zx : Look.plugin,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
        ],
      ),
    ),
  );
}

/// What a measure shows of a run.
enum Measure {
  cpu('CPU'),
  energy('Energy'),
  memory('Memory'),
  frames('Frames done');

  const Measure(this.label);

  final String label;

  double? of(Run? run) => run == null
      ? null
      : switch (this) {
          cpu => run.cpu,
          energy => run.energy,
          memory => run.memoryAdded,
          frames => run.work.takesFrames ? run.rate : null,
        };

  String format(double value) => switch (this) {
    cpu => '${value.round()}%',
    energy => '${value.round()} mW',
    memory => '${value.round()} MB',
    frames => '${value.round()}/s',
  };
}

/// The name of a test in the results.
String testName(Work work) => switch (work) {
  Work.none => 'Only preview',
  Work.frames => 'Only get the frames',
  Work.edges => 'Edges (Sobel)',
  Work.opencv => 'OpenCV, Canny',
  _ => work.label,
};

class _Found extends StatefulWidget {
  const _Found(this.report);

  final Report report;

  @override
  State<_Found> createState() => _FoundState();
}

class _FoundState extends State<_Found> {
  Measure _measure = Measure.cpu;

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
      children: [
        Row(
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 2),
              child: Text('Results', style: Txt.title),
            ),
            const Spacer(),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Look.text,
                side: const BorderSide(color: Look.edge),
                shape: const StadiumBorder(),
              ),
              onPressed: () => ResultsPage.diagnose(context),
              child: const Text('Run again'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _Summary(report),
        const SizedBox(height: 12),
        Segments<Measure>(
          label: 'Measure shown',
          values: [
            for (final m in Measure.values)
              if (m != Measure.energy || report.hasEnergy) m,
          ],
          selected: _measure,
          text: (m) => m.label,
          mono: false,
          height: 36,
          onChanged: (m) => setState(() => _measure = m),
        ),
        const SizedBox(height: 12),
        _Tests(report, _measure),
        const SizedBox(height: 10),
        Text(switch (_measure) {
          Measure.cpu =>
            'CPU of the app, where 100 % is one core busy all the time.',
          Measure.energy => 'Power of the app, as the system estimates it: it counts which cores the work ran on and at what clock, which CPU time does not.',
          Measure.memory => 'Memory the plugin and the work add to the app: the median of a run beyond what the app had before the camera opened.',
          Measure.frames =>
            'Frames the work finished a second; the camera gives 30.',
        }, style: Txt.note),
        Text('Each test 25 s, after 5 s to settle.', style: Txt.note),
        const SizedBox(height: 14),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Look.text,
            backgroundColor: Look.card,
            side: const BorderSide(color: Look.edge),
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => TimePage(report))),
          child: const Text('Where time goes'),
        ),
      ],
    );
  }
}

/// The four numbers of the test that shows the most: edges.
class _Summary extends StatelessWidget {
  const _Summary(this.report);

  final Report report;

  @override
  Widget build(BuildContext context) {
    const work = Work.edges;
    final zx = report.run(work, Side.zx);
    final plugin = report.run(work, Side.plugin);
    final zxCost = report.frameCost(work, Side.zx);
    final pluginCost = report.frameCost(work, Side.plugin);
    Widget ratio(double? ours, double? theirs, String less, String more) {
      if (ours == null || theirs == null || ours <= 0 || theirs <= 0) {
        return _Big(value: '—', label: less);
      }
      final better = theirs >= ours;
      final times = better ? theirs / ours : ours / theirs;
      return _Big(
        value: '${times.toStringAsFixed(1)}×',
        label: better ? less : more,
        color: better ? Look.zx : Look.worse,
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Look.zx.withValues(alpha: 0.35)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Look.zx.withValues(alpha: 0.16),
            Look.zx.withValues(alpha: 0.04),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ratio(zx?.cpu, plugin?.cpu, 'less CPU', 'more CPU'),
              ),
              Expanded(child: _memory(zx, plugin)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ratio(
                  zxCost,
                  pluginCost,
                  'faster per frame',
                  'slower per frame',
                ),
              ),
              Expanded(
                child: report.hasEnergy
                    ? ratio(
                        zx?.energy,
                        plugin?.energy,
                        'less energy',
                        'more energy',
                      )
                    : _Big(
                        value: zx == null ? '—' : '${zx.rate.round()}/s',
                        label: plugin == null
                            ? 'frames done'
                            : 'frames done, camera ${plugin.rate.round()}',
                      ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${testName(work)} · ${report.device} · ${report.system} · ${report.build}',
            style: const TextStyle(fontSize: 11, color: Look.muted),
          ),
        ],
      ),
    );
  }
}

/// The memory zx_camera saves: a difference, as what it adds may be nothing.
Widget _memory(Run? zx, Run? plugin) {
  if (zx == null || plugin == null) {
    return const _Big(value: '—', label: 'less memory');
  }
  final saved = plugin.memoryAdded - zx.memoryAdded;
  return _Big(
    value: '${saved.abs().round()} MB',
    label: saved >= 0 ? 'less memory' : 'more memory',
    color: saved >= 0 ? Look.zx : Look.worse,
  );
}

class _Big extends StatelessWidget {
  const _Big({required this.value, required this.label, this.color = Look.zx});

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$value $label',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Txt.number(28, color: color, weight: FontWeight.w700),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Look.soft)),
      ],
    ),
  );
}

/// Every test, both plugins, as bars.
class _Tests extends StatelessWidget {
  const _Tests(this.report, this.measure);

  final Report report;
  final Measure measure;

  @override
  Widget build(BuildContext context) {
    final works = [
      for (final work in Work.values)
        if (measure != Measure.frames || work.takesFrames) work,
    ];
    final top = [
      for (final work in works)
        for (final side in Side.values) measure.of(report.run(work, side)) ?? 0,
    ].fold<double>(1, math.max);
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          for (final (i, work) in works.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                border: i == works.length - 1
                    ? null
                    : const Border(bottom: BorderSide(color: Look.line)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          testName(work),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      for (final (j, side) in Side.values.indexed) ...[
                        if (j > 0)
                          Text(
                            ' · ',
                            style: Txt.number(
                              12,
                              color: Look.faint,
                              weight: FontWeight.w500,
                            ),
                          ),
                        Text(
                          switch (measure.of(report.run(work, side))) {
                            null => '—',
                            final v => measure.format(v),
                          },
                          style: Txt.number(
                            12,
                            color: side.color,
                            weight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  for (final side in Side.values)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor:
                              ((measure.of(report.run(work, side)) ?? 0) / top)
                                  .clamp(0.005, 1),
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: side.color,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
