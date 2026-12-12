import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../data/check_ins.dart';
import '../../data/db/database.dart';
import '../../ui/buttons.dart';
import '../../ui/glass.dart';
import '../../ui/icons.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';

/// What the check-in sheet shows: the list's answer, how far the list is
/// and its name.
typedef CheckInShown = ({
  CheckInVerdict verdict,
  CheckInProgress progress,
  String list,
  String device,
});

/// The verdict at the door over the camera (board ZxsScanCheckin): a mark
/// in the verdict's colour, who it is, how far the list is, Next, and Undo
/// for a guest let in or "Admit anyway" for one checked in before.
class CheckInSheet extends StatelessWidget {
  const CheckInSheet({
    required this.shown,
    required this.onNext,
    required this.onUndo,
    required this.onAnyway,
    super.key,
  });

  final CheckInShown shown;
  final VoidCallback onNext;
  final VoidCallback onUndo;
  final VoidCallback onAnyway;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ZxTypography type = ZxTheme.of(context).text;
    const ZxColors c = ZxColors.dark;
    final CheckInVerdict verdict = shown.verdict;
    final bool ok = verdict.kind == CheckInKind.admitted;
    // A verdict, not a choice: admitted stays green whatever the accent, so
    // a coral or pink accent is never mistaken for "not on the list".
    final Color fill = ok ? lockColor : signalColor;
    final Color onFill = ok ? onLockColor : onSignalColor;
    final String sub = switch (verdict.earlier) {
      final CheckInRow earlier when !ok => _when(
        context,
        earlier,
        shown.device,
      ),
      _ => l10n.checkInAdmittedSub,
    };
    final String name = switch (verdict.entry) {
      final CodeRow e when e.title.isNotEmpty => e.title,
      _ => verdict.payload,
    };
    final String? meta = switch (verdict.entry) {
      final CodeRow e when e.note?.trim().isNotEmpty ?? false => e.note!.trim(),
      final CodeRow e when e.title.isNotEmpty && e.title != e.payload =>
        e.payload,
      _ => null,
    };
    final CheckInProgress progress = shown.progress;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.all(space3),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: ZxGlass(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            child: Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: fill,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: ScannerIcon(
                            ok ? ZxIcons.check : ZxIcons.warn,
                            size: 30,
                            color: onFill,
                          ),
                        ),
                        const SizedBox(width: space4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                ok ? l10n.checkInAdmitted : l10n.checkInAlready,
                                style: type.title.copyWith(color: c.ink),
                              ),
                              Text(
                                sub,
                                style: type.rowDetail.copyWith(
                                  color: c.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: space4),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.raised,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: c.line),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: space4,
                          vertical: 14,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: type.bodyStrong.copyWith(color: c.ink),
                            ),
                            if (meta != null)
                              Text(
                                meta,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: type.mono.copyWith(color: c.inkMuted),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: space4),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            l10n.checkInProgress(progress.done, progress.total),
                            style: type.label.copyWith(color: c.ink),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            shown.list,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type.label.copyWith(color: c.inkMuted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: space2),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress.total == 0
                            ? 0
                            : progress.done / progress.total,
                        minHeight: 8,
                        backgroundColor: c.line,
                        color: fill,
                      ),
                    ),
                    const SizedBox(height: space4),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: ZxButton(
                            label: l10n.checkInNext,
                            kind: ok ? ZxButtonKind.primary : ZxButtonKind.ink,
                            large: true,
                            expand: true,
                            onPressed: onNext,
                          ),
                        ),
                        const SizedBox(width: space2),
                        Expanded(
                          child: ZxButton(
                            label: ok ? l10n.checkInUndo : l10n.checkInAnyway,
                            large: true,
                            expand: true,
                            onPressed: ok ? onUndo : onAnyway,
                          ),
                        ),
                      ],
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

  /// "Today at 09:41, on this device".
  static String _when(BuildContext context, CheckInRow row, String device) {
    final AppLocalizations l10n = context.l10n;
    final MaterialLocalizations dates = MaterialLocalizations.of(context);
    final DateTime at = row.createdAt.toLocal();
    final DateTime now = DateTime.now();
    final String time = dates.formatTimeOfDay(
      TimeOfDay.fromDateTime(at),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final bool today =
        at.year == now.year && at.month == now.month && at.day == now.day;
    final String when = today ? time : '${dates.formatMediumDate(at)}, $time';
    return row.device == device
        ? l10n.checkInAlreadyHere(when)
        : l10n.checkInAlreadyElsewhere(when);
  }
}
