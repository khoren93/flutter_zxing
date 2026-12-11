import 'dart:math' as math;

import 'package:flutter_zxing/rendering.dart' show PaperSize;
import 'package:flutter_zxing/scanner.dart' show ScannerIcon, ScannerIconData;
import 'package:material_ui/material_ui.dart';

import '../../../app/l10n.dart';
import '../../../ui/buttons.dart';
import '../../../ui/icons.dart';
import '../../../ui/theme.dart';
import '../../../ui/tokens.dart';
import '../create_widgets.dart';
import 'label_papers.dart';

/// A page of the batch pages: the header, the content in a column no wider
/// than a form, and a footer with the actions.
class LabelsScaffold extends StatelessWidget {
  const LabelsScaffold({
    required this.title,
    required this.children,
    this.actions = const <Widget>[],
    this.footer,
    super.key,
  });

  final String title;
  final List<Widget> actions;
  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final double bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CreateHeader(title: title, actions: actions),
            Expanded(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  final double side = math.max(20, (box.maxWidth - 640) / 2);
                  return ListView(
                    padding: EdgeInsets.fromLTRB(
                      side,
                      4,
                      side,
                      footer == null ? 20 + bottom : 20,
                    ),
                    children: <Widget>[
                      for (int i = 0; i < children.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(height: space4),
                        children[i],
                      ],
                    ],
                  );
                },
              ),
            ),
            if (footer != null)
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  final double side = math.max(20, (box.maxWidth - 640) / 2);
                  return Padding(
                    padding: EdgeInsets.fromLTRB(
                      side,
                      8,
                      side,
                      math.max(bottom, 16),
                    ),
                    child: footer,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// A small drawing of a sheet of labels: the page and its grid.
class PaperGlyph extends StatelessWidget {
  const PaperGlyph(this.paper, {this.height = 28, super.key});

  final LabelPaper paper;
  final double height;

  @override
  Widget build(BuildContext context) {
    final ZxColors c = ZxTheme.of(context).colors;
    final double width = height * paper.paper.width / paper.paper.height;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(width, height),
        painter: _GlyphPainter(paper, c.line),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.paper, this.edge);

  final LabelPaper paper;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    final double k = size.width / paper.paper.width;
    final RRect page = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(2),
    );
    canvas
      ..drawRRect(page, Paint()..color = const Color(0xFFFFFFFF))
      ..drawRRect(
        page,
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke,
      );
    final Paint label = Paint()
      ..color = const Color(0xFF7B8594)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    // A gap too thin to see is drawn as one, so the labels stay apart.
    final double inset = math.min(0.3, paper.labelHeight * k / 4);
    for (int r = 0; r < paper.rows; r++) {
      for (int col = 0; col < paper.columns; col++) {
        final Rect rect = Rect.fromLTWH(
          (paper.left + col * (paper.labelWidth + paper.columnGap)) * k,
          (paper.top + r * (paper.labelHeight + paper.rowGap)) * k,
          paper.labelWidth * k,
          paper.labelHeight * k,
        ).deflate(inset);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(0.8)),
          label,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.paper != paper || old.edge != edge;
}

/// The glyph of [paper] in a rounded tile, at the start of a row.
class PaperTile extends StatelessWidget {
  const PaperTile(this.paper, {super.key});

  final LabelPaper paper;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: zx.colors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: zx.colors.line, width: zx.edgeWidth),
      ),
      child: PaperGlyph(paper),
    );
  }
}

/// − value +, for a number picked in steps.
class LabelStepper extends StatelessWidget {
  const LabelStepper({
    required this.label,
    required this.value,
    required this.onLess,
    required this.onMore,
    this.width = 64,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback? onLess;
  final VoidCallback? onMore;
  final double width;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final AppLocalizations l = context.l10n;
    return Semantics(
      label: label,
      value: value,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ZxIconButton(
            icon: ZxIcons.minus,
            tooltip: l.createLess,
            onPressed: onLess,
          ),
          SizedBox(
            width: width,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: zx.text.bodyStrong.copyWith(color: zx.colors.ink),
            ),
          ),
          ZxIconButton(
            icon: ZxIcons.plus,
            tooltip: l.createMore2,
            onPressed: onMore,
          ),
        ],
      ),
    );
  }
}

/// A rounded pill with an icon: "All 1 000 fit".
class LabelPill extends StatelessWidget {
  const LabelPill({
    required this.text,
    this.icon,
    this.tone = CreateNoteTone.info,
    super.key,
  });

  final String text;
  final ScannerIconData? icon;
  final CreateNoteTone tone;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final Color ink = switch (tone) {
      CreateNoteTone.info => c.ink,
      CreateNoteTone.ok => c.lockInk,
      CreateNoteTone.warn => c.signalInk,
      CreateNoteTone.bad => c.danger,
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: ShapeDecoration(
        color: c.surface,
        shape: StadiumBorder(
          side: BorderSide(color: c.line, width: zx.edgeWidth),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            ScannerIcon(icon!, size: 16, color: ink),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: zx.text.label.copyWith(color: ink, letterSpacing: 0),
            ),
          ),
        ],
      ),
    );
  }
}

/// A warning or a problem with the ways out of it as chips.
class IssueCard extends StatelessWidget {
  const IssueCard({
    required this.title,
    required this.tone,
    this.detail,
    this.actions = const <Widget>[],
    super.key,
  });

  final String title;
  final String? detail;
  final CreateNoteTone tone;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final (Color fill, Color ink) = switch (tone) {
      CreateNoteTone.info => (c.surface, c.inkMuted),
      CreateNoteTone.ok => (c.lockSoft, c.lockInk),
      CreateNoteTone.warn => (c.warnSoft, c.signalInk),
      CreateNoteTone.bad => (c.dangerSoft, c.danger),
    };
    return Container(
      padding: const EdgeInsets.all(space3 + 2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radiusMd),
        border: Border.all(
          color: zx.highContrast ? ink : c.line,
          width: zx.edgeWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ScannerIcon(
                  tone == CreateNoteTone.ok ? ZxIcons.okcircle : ZxIcons.warn,
                  size: 20,
                  color: ink,
                ),
                const SizedBox(width: space2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: zx.text.bodyStrong.copyWith(color: c.ink),
                      ),
                      if (detail != null)
                        Text(
                          detail!,
                          style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (actions.isNotEmpty) ...<Widget>[
            const SizedBox(height: space3),
            Wrap(spacing: space2, runSpacing: space2, children: actions),
          ],
        ],
      ),
    );
  }
}

/// A length in millimetres as the user's language writes it: at most one
/// decimal, none when it is whole.
String mmText(BuildContext context, double mm) {
  final double r = (mm * 10).roundToDouble() / 10;
  final String text = r == r.roundToDouble()
      ? r.round().toString()
      : r.toStringAsFixed(1);
  return Localizations.localeOf(context).languageCode == 'en'
      ? text
      : text.replaceAll('.', ',');
}

/// The name of a page size: A4, Letter, or its size.
String paperSizeName(BuildContext context, PaperSize size) {
  if (size == PaperSize.a4) {
    return 'A4';
  }
  if (size == PaperSize.a5) {
    return 'A5';
  }
  if (isLetter(size)) {
    return 'Letter';
  }
  return '${mmText(context, size.width)} × ${mmText(context, size.height)} '
      '${context.l10n.labelsMm}';
}

/// "21 labels · 63.5 × 38.1 mm": what a paper's row says of it.
String paperSummary(BuildContext context, LabelPaper paper) {
  final AppLocalizations l = context.l10n;
  return '${l.labelsPerSheet(paper.labelsPerSheet)} · '
      '${mmText(context, paper.labelWidth)} × '
      '${mmText(context, paper.labelHeight)} ${l.labelsMm}';
}
