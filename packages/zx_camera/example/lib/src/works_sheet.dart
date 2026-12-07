// Every work on the Camera tab, in two groups: the real tasks and the pixel
// work. The row of buttons holds only the first few.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'look.dart';
import 'works.dart';

/// Shows [works] in a sheet; the one picked, or null.
Future<Work?> showWorks(
  BuildContext context, {
  required List<Work> works,
  required Work selected,
}) => showModalBottomSheet<Work>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: const Color(0xFF0F1215),
  barrierColor: const Color(0x8C050608),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    side: BorderSide(color: Look.edge),
  ),
  builder: (context) => _Sheet(works: works, selected: selected),
);

class _Sheet extends StatelessWidget {
  const _Sheet({required this.works, required this.selected});

  final List<Work> works;
  final Work selected;

  static const _notes = {
    WorkGroup.real:
        'OpenCV in Dart: an isolate over the frame on zx_camera, the main '
        'isolate over a copy on camera',
    WorkGroup.pixel: kIsWeb
        ? 'Dart on every pixel, on the main thread for both'
        : 'C on every pixel, and Canny',
  };

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.86,
    minChildSize: 0.5,
    maxChildSize: 0.95,
    builder: (context, scroll) => Column(
      children: [
        Container(
          width: 40,
          height: 5,
          margin: const EdgeInsets.only(top: 8, bottom: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF3A4149),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Work on every frame',
                  style: Txt.title,
                  semanticsLabel: 'Work on every frame',
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Look.soft),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'The same code for both plugins: only how the frame reaches it '
              'differs.',
              style: TextStyle(fontSize: 13, color: Look.soft),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
            children: [
              for (final group in WorkGroup.here) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          group.label,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Look.text,
                          ),
                        ),
                      ),
                      Text(_notes[group]!, style: Txt.note),
                    ],
                  ),
                ),
                for (final work in works)
                  if (work.group == group)
                    _Row(
                      work: work,
                      selected: work == selected,
                      onTap: () => Navigator.pop(context, work),
                    ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.work, required this.selected, required this.onTap});

  final Work work;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: '${work.label}. ${work.description}',
      excludeSemantics: true,
      child: Material(
        color: selected ? Look.zx.withValues(alpha: 0.10) : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? Look.zx : Colors.transparent),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 1,
                      children: [
                        Text(
                          work.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: Look.text,
                          ),
                        ),
                        Text(
                          work.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Look.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (work.engine.isNotEmpty || work.inC)
                    Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: Text(
                        work.engine.isNotEmpty
                            ? work.engine
                            : work == Work.none
                            ? ''
                            : Work.language,
                        style: Txt.number(
                          11,
                          color: Look.muted,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
