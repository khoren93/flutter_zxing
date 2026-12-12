import 'dart:async';

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../data/code_picture.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/scanned.dart' show rowTitle;
import '../../platform/code_maker.dart';
import '../../ui/controls.dart';
import '../../ui/icons.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../create/code_design.dart';
import '../create/create_data.dart' show specOfRow;
import 'history_state.dart';
import 'kept_thumbnail.dart';

/// The picture of [code]. A created code is drawn again from its text in
/// the style Create gave it (without its frame, too small to read here); a
/// scanned one by the picture History kept of it, exactly as scanned
/// (`code_picture.dart`); without one, as the library pictures a code whose
/// symbol is not kept: drawn again only where that gives the same bars, a
/// format icon otherwise.
class CodeThumbnail extends StatelessWidget {
  const CodeThumbnail(this.code, {this.size = 48, super.key});

  final CodeRow code;
  final double size;

  static const BarcodePosition _nowhere = BarcodePosition(
    topLeft: Offset.zero,
    topRight: Offset.zero,
    bottomRight: Offset.zero,
    bottomLeft: Offset.zero,
  );

  @override
  Widget build(BuildContext context) {
    final BarcodeFormat format = formatOf(code.format) ?? BarcodeFormat.unknown;
    final Widget picture;
    if (code.origin == CodeOrigin.created &&
        format.canWrite &&
        code.payload.isNotEmpty) {
      final double radius = size * 0.21;
      final CodeDesign design = CodeDesign.decode(code.design)
          .copyWith(frame: () => null, quietZone: () => 0);
      // As My codes draws it: the standard's level, else the design's.
      final ErrorCorrection? level = switch (specOfRow(code)) {
        final CodeSpec spec => spec.errorCorrection,
        null => null,
      };
      picture = SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: ScannerTheme.of(context).lineColor),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: ColoredBox(
              color: design.background.a > 0
                  ? design.background
                  : const Color(0xFFFFFFFF),
              child: Padding(
                padding: EdgeInsets.all(size * 0.11),
                child: BarcodeView(
                  code.payload,
                  writer: BarcodeWriter(
                    format,
                    errorCorrection: format.hasErrorCorrection ? level : null,
                  ),
                  style: design.toStyle(),
                  semanticLabel: '',
                  errorBuilder: (BuildContext context, Object _) =>
                      const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      );
    } else {
      picture = KeptThumbnail(
        Barcode(
          format: format,
          text: code.payload,
          bytes: code.bytes ?? Uint8List(0),
          position: _nowhere,
          symbol: keptSymbol(code.picture, format),
        ),
        picture: code.picture,
        size: size,
      );
    }
    // Drawing a code is the costliest part of a row: keep it in its own
    // layer so scrolling only moves it.
    return RepaintBoundary(child: ExcludeSemantics(child: picture));
  }
}

/// The picture of a saved batch in History: a stack on the brand's mint
/// (boards ZxsHistoryList, ZxsHistoryDesktop).
class BatchThumbnail extends StatelessWidget {
  const BatchThumbnail({this.size = 48, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final ZxColors c = ZxTheme.of(context).colors;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.lockSoft,
          borderRadius: BorderRadius.circular(size * 0.21),
        ),
        child: ScannerIcon(ZxIcons.stack, size: size / 2, color: c.lockInk),
      ),
    );
  }
}

/// What a saved batch holds in words: "Batch · 9 codes · 14 scans".
String batchLine(BuildContext context, BatchSummary batch) {
  final AppLocalizations l10n = context.l10n;
  return '${l10n.scanModeBatch} · ${l10n.resultCodes(batch.codes)} · '
      '${l10n.resultScans(batch.scans)}';
}

/// [text] with every part that matches a word of [words] marked, ignoring
/// case: the matches of a search.
TextSpan highlighted(
  String text,
  List<String> words,
  TextStyle style,
  Color mark,
) {
  if (words.isEmpty || text.isEmpty) {
    return TextSpan(text: text, style: style);
  }
  final String lower = text.toLowerCase();
  final List<bool> hit = List<bool>.filled(text.length, false);
  for (final String word in words) {
    final String w = word.toLowerCase();
    if (w.isEmpty || w.length != word.length) {
      continue;
    }
    for (int at = lower.indexOf(w); at >= 0; at = lower.indexOf(w, at + 1)) {
      for (int i = at; i < at + w.length && i < hit.length; i++) {
        hit[i] = true;
      }
    }
  }
  final List<TextSpan> parts = <TextSpan>[];
  int start = 0;
  for (int i = 1; i <= text.length; i++) {
    if (i == text.length || hit[i] != hit[start]) {
      parts.add(
        TextSpan(
          text: text.substring(start, i),
          style: hit[start] ? style.copyWith(backgroundColor: mark) : null,
        ),
      );
      start = i;
    }
  }
  return TextSpan(style: style, children: parts);
}

/// Whether any word of [words] is in [text], ignoring case.
bool matchesAny(String text, List<String> words) {
  final String lower = text.toLowerCase();
  return words.any((String w) => lower.contains(w.toLowerCase()));
}

/// The behind of a search match: the accent, light.
Color searchMark(ZxTheme zx) => zx.accent.fill.withValues(alpha: 0.32);

/// The kind and format line of [entry]: "Link · QR Code".
String kindAndFormat(BuildContext context, HistoryEntry entry) =>
    '${kindLabel(context, entry.code.kind)} · ${formatLabel(entry.code.format)}';

/// One entry of the phone list (board ZxsHistoryList): the picture, the
/// title with ×N and the Created mark, the kind and format, the note, the
/// time and the star; a check mark while selecting. A saved batch shows
/// its name and what it holds.
class HistoryRow extends StatelessWidget {
  const HistoryRow({
    required this.entry,
    required this.when,
    required this.onTap,
    this.onLongPress,
    this.words = const <String>[],
    this.selected,
    this.customActions = const <CustomSemanticsAction, VoidCallback>{},
    super.key,
  });

  final HistoryEntry entry;

  /// The time or day at the end.
  final String when;

  /// The words of a search, marked where they are found.
  final List<String> words;

  /// While selecting: whether it is selected.
  final bool? selected;

  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// More actions for screen readers: delete, favourite.
  final Map<CustomSemanticsAction, VoidCallback> customActions;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final CodeRow code = entry.code;
    final BatchSummary? batch = entry.batch;
    final String title = batch != null
        ? batch.name
        : code.title.isEmpty
        ? formatLabel(code.format)
        : rowTitle(code);
    final String sub = batch != null
        ? batchLine(context, batch)
        : kindAndFormat(context, entry);
    final bool repeats = batch == null && entry.repeats > 1;
    final bool created = batch == null && code.origin == CodeOrigin.created;
    final bool favourite = batch == null && entry.favourite;
    final Color mark = searchMark(zx);
    // The note, or the tags when the search found the code by a tag.
    final String? note = batch != null
        ? null
        : switch (entry.note?.trim()) {
            final String n
                when n.isNotEmpty && (words.isEmpty || matchesAny(n, words)) =>
              n,
            _
                when words.isNotEmpty &&
                    entry.tags.any((String t) => matchesAny(t, words)) =>
              entry.tags.map((String t) => '#$t').join(' '),
            final String n when n.isNotEmpty => n,
            _ => null,
          };
    final bool? on = selected;
    final String label = <String>[
      title,
      if (repeats) l10n.historyRepeats(entry.repeats),
      if (created) l10n.historyCreated,
      sub,
      ?note,
      when,
      if (favourite) l10n.historyFavourite,
    ].join(', ');
    return Tappable(
      onTap: onTap,
      // On the row's own node: a Semantics above it gave them to the list.
      customActions: customActions,
      semanticLabel: label,
      selected: on,
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(18),
      builder: (BuildContext context, TapState state) => GestureDetector(
        onLongPress: onLongPress,
        onSecondaryTap: onLongPress,
        child: AnimatedContainer(
          duration: motion(context, motionFast),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: on ?? false
                ? c.lockSoft
                : (state.hovered || state.pressed
                      ? c.ink.withValues(alpha: state.pressed ? 0.06 : 0.03)
                      : c.surface),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: <Widget>[
              if (on != null) ...<Widget>[
                ZxCheck(value: on),
                const SizedBox(width: space3),
              ],
              if (batch != null)
                const BatchThumbnail()
              else
                CodeThumbnail(code),
              const SizedBox(width: space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text.rich(
                            highlighted(
                              title,
                              words,
                              zx.text.row.copyWith(color: c.ink),
                              mark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (repeats) ...<Widget>[
                          const SizedBox(width: 6),
                          RepeatsMark(entry.repeats),
                        ],
                        if (created) ...<Widget>[
                          const SizedBox(width: 6),
                          const CreatedMark(),
                        ],
                      ],
                    ),
                    Text.rich(
                      highlighted(
                        sub,
                        words,
                        zx.text.mono.copyWith(
                          letterSpacing: 0.24,
                          color: c.inkMuted,
                        ),
                        mark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (note != null)
                      Text.rich(
                        highlighted(
                          note,
                          words,
                          zx.text.rowDetail.copyWith(color: c.inkMuted),
                          mark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: space3),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    when,
                    style: zx.text.mono.copyWith(
                      letterSpacing: 0,
                      color: c.inkMuted,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  if (favourite) ...<Widget>[
                    const SizedBox(height: space1),
                    const FavouriteStar(),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ×3 after a code scanned three times.
class RepeatsMark extends StatelessWidget {
  const RepeatsMark(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: zx.colors.lockSoft,
        shape: StadiumBorder(
          side: zx.highContrast
              ? BorderSide(color: zx.colors.lockInk)
              : BorderSide.none,
        ),
      ),
      child: Text(
        '×$count',
        style: zx.text.mono.copyWith(
          fontSize: 11,
          height: 14 / 11,
          letterSpacing: 0,
          fontWeight: FontWeight.w600,
          color: zx.colors.lockInk,
        ),
      ),
    );
  }
}

/// The CREATED mark of a code made in Create.
class CreatedMark extends StatelessWidget {
  const CreatedMark({super.key});

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: zx.colors.made,
        borderRadius: BorderRadius.circular(6),
        border: zx.highContrast ? Border.all(color: zx.colors.madeInk) : null,
      ),
      child: Text(
        context.l10n.historyCreated.toUpperCase(),
        style: zx.text.caption.copyWith(
          fontSize: 10,
          height: 14 / 10,
          letterSpacing: 0.6,
          color: zx.colors.madeInk,
        ),
      ),
    );
  }
}

/// The small star of a favourite.
class FavouriteStar extends StatelessWidget {
  const FavouriteStar({this.size = 14, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => ScannerIcon(
    ZxIcons.starFilled,
    size: size,
    color: ZxTheme.of(context).highContrast
        ? ZxTheme.of(context).colors.signalInk
        : signalColor,
  );
}

/// The heading of a day in the list: TODAY.
class DayHeading extends StatelessWidget {
  const DayHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Semantics(
        container: true,
        header: true,
        child: Text(
          text.toUpperCase(),
          style: zx.text.caption.copyWith(color: zx.colors.inkMuted),
        ),
      ),
    );
  }
}

/// A row that slides: left past the edge deletes, right marks the
/// favourite (board ZxsHistorySwipe). Screen readers and keyboards get the
/// same as actions of the row.
class SwipeRow extends StatefulWidget {
  const SwipeRow({
    required this.child,
    required this.onDelete,
    required this.favourite,
    this.onFavourite,
    this.enabled = true,
    super.key,
  });

  final Widget child;

  /// Called once the row has slid out to the left.
  final VoidCallback onDelete;

  /// Called when the row is let go far enough to the right; without it
  /// the row slides left only (a saved batch).
  final VoidCallback? onFavourite;

  /// Whether the code is a favourite now: the right side says the opposite.
  final bool favourite;

  /// Off while selecting.
  final bool enabled;

  @override
  State<SwipeRow> createState() => _SwipeRowState();
}

class _SwipeRowState extends State<SwipeRow>
    with SingleTickerProviderStateMixin {
  /// The width of the delete button behind a row slid left.
  static const double _action = 72;

  late final AnimationController _slide = AnimationController.unbounded(
    vsync: this,
  );
  double _width = 1;
  bool _gone = false;

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails d) {
    if (_gone) {
      return;
    }
    _slide.value = (_slide.value + d.primaryDelta!).clamp(
      -_width,
      widget.onFavourite == null ? 0.0 : _width * 0.4,
    );
  }

  Future<void> _end(DragEndDetails d) async {
    if (_gone) {
      return;
    }
    final double x = _slide.value;
    final double v = d.primaryVelocity ?? 0;
    final Duration time = motion(context, motionBase);
    if (x < -_width * 0.45 || (x < -_action / 2 && v < -900)) {
      _gone = true;
      await HapticFeedback.mediumImpact();
      await _slide.animateTo(-_width, duration: time, curve: easeExit);
      widget.onDelete();
      return;
    }
    if (x > _width * 0.22 && widget.onFavourite != null) {
      unawaited(HapticFeedback.selectionClick());
      widget.onFavourite!();
    }
    // Let go between: rest open on the delete button, or close.
    await _slide.animateTo(
      x < -_action / 2 ? -_action : 0,
      duration: time,
      curve: easeStandard,
    );
  }

  Future<void> _deleteTapped() async {
    _gone = true;
    await _slide.animateTo(
      -_width,
      duration: motion(context, motionBase),
      curve: easeExit,
    );
    widget.onDelete();
  }

  @override
  void didUpdateWidget(SwipeRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A row reused for another entry, or brought back by Undo, starts
    // closed.
    if (oldWidget.key != widget.key || !widget.enabled) {
      _gone = false;
      _slide.value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        _width = box.maxWidth;
        return GestureDetector(
          onHorizontalDragUpdate: _drag,
          onHorizontalDragEnd: _end,
          child: AnimatedBuilder(
            animation: _slide,
            builder: (BuildContext context, Widget? child) {
              final double x = _slide.value;
              return ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: <Widget>[
                    if (x < 0)
                      Positioned.fill(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: SizedBox(
                            width: -x < _action ? _action : -x,
                            child: Tappable(
                              onTap: _deleteTapped,
                              semanticLabel: l10n.historyDelete,
                              excludeChildSemantics: true,
                              builder: (BuildContext context, TapState s) =>
                                  ColoredBox(
                                    color: c.danger,
                                    child: Center(
                                      child: _SwipeLabel(
                                        icon: ZxIcons.trash,
                                        label: l10n.historyDelete,
                                        color: c.surface,
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                        ),
                      ),
                    if (x > 0)
                      Positioned.fill(
                        child: ColoredBox(
                          color: c.warnSoft,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: x,
                              child: Center(
                                child: _SwipeLabel(
                                  icon: widget.favourite
                                      ? ZxIcons.star
                                      : ZxIcons.starFilled,
                                  label: widget.favourite
                                      ? l10n.historyRemoveFavourite
                                      : l10n.historyFavourite,
                                  color: c.signalInk,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Transform.translate(offset: Offset(x, 0), child: child),
                  ],
                ),
              );
            },
            child: widget.child,
          ),
        );
      },
    );
  }
}

class _SwipeLabel extends StatelessWidget {
  const _SwipeLabel({
    required this.icon,
    required this.label,
    required this.color,
  });

  final ScannerIconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ScannerIcon(icon, size: 20, color: color),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.clip,
          style: ZxTheme.of(context).text.tab
              .copyWith(fontSize: 11, height: 14 / 11, color: color),
        ),
      ],
    ),
  );
}
