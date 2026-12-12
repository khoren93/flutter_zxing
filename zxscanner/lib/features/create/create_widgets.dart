import 'package:flutter_zxing/scanner.dart' show ScannerIcon, ScannerIconData;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../ui/buttons.dart';
import '../../ui/icons.dart';
import '../../ui/large_content.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'create_draft.dart';

/// The top of a Create page: back, a title and actions.
class CreateHeader extends StatelessWidget {
  const CreateHeader({
    required this.title,
    this.actions = const <Widget>[],
    this.onBack,
    super.key,
  });

  final String title;
  final List<Widget> actions;

  /// Default pops the page.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    // A phone in landscape keeps the phone's small header.
    final bool wide = isWideLayout(context) && !isShortLayout(context);
    final bool canPop = onBack != null || GoRouter.of(context).canPop();
    return Padding(
      padding: wide
          ? const EdgeInsets.fromLTRB(40, 28, 40, 12)
          : const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: <Widget>[
          if (canPop) ...<Widget>[
            ZxIconButton(
              icon: ZxIcons.back,
              tooltip: context.l10n.back,
              onPressed: onBack ?? () => context.pop(),
            ),
            const SizedBox(width: space3),
          ],
          Expanded(
            child: Semantics(
              container: true,
              header: true,
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: (wide ? zx.text.largeTitle : zx.text.title).copyWith(
                  color: zx.colors.ink,
                ),
              ),
            ),
          ),
          for (final Widget action in actions) ...<Widget>[
            const SizedBox(width: space2),
            action,
          ],
        ],
      ),
    );
  }
}

/// A section label with an optional link on the right: "New code · All
/// kinds".
class CreateSection extends StatelessWidget {
  const CreateSection(this.title, {this.link, this.onLink, super.key});

  final String title;
  final String? link;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: space1, top: space2),
      // The link goes under the title when large text leaves no room.
      child: OverflowBar(
        alignment: MainAxisAlignment.spaceBetween,
        overflowAlignment: OverflowBarAlignment.end,
        children: <Widget>[
          Semantics(
            container: true,
            header: true,
            child: Text(
              title.toUpperCase(),
              style: zx.text.caption.copyWith(color: zx.colors.inkMuted),
            ),
          ),
          if (link != null)
            ZxButton(label: link!, onPressed: onLink, kind: ZxButtonKind.text),
        ],
      ),
    );
  }
}

/// A square tile of a kind: its icon over its name.
class KindTile extends StatelessWidget {
  const KindTile({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
  });

  final ScannerIconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Tappable(
      onTap: onTap,
      semanticLabel: label,
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusLg),
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: Container(
          constraints: const BoxConstraints(minHeight: 84),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          decoration: ShapeDecoration(
            color: state.hovered
                ? Color.alphaBlend(c.ink.withValues(alpha: 0.04), c.raised)
                : c.raised,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusLg),
              side: BorderSide(color: c.line, width: zx.edgeWidth),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              ScannerIcon(icon, size: 22, color: c.lockInk),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: zx.text.label.copyWith(letterSpacing: 0, color: c.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tiles in rows of [columns].
class TileGrid extends StatelessWidget {
  const TileGrid({required this.children, this.columns = 4, super.key});

  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints box) {
      // More columns on wide windows, never tiles narrower than 76; with
      // large text, wider tiles keep their words whole.
      final double grow = isLargeText(context)
          ? MediaQuery.textScalerOf(context).scale(1)
          : 1;
      final int n = (box.maxWidth / (96 * grow)).floor().clamp(2, columns * 2);
      final int cols = box.maxWidth >= 600
          ? n
          : grow > 1
          ? (box.maxWidth / (76 * grow)).floor().clamp(2, columns)
          : columns;
      final double w = (box.maxWidth - (cols - 1) * space2) / cols;
      return Wrap(
        spacing: space2,
        runSpacing: space2,
        children: <Widget>[
          for (final Widget child in children) SizedBox(width: w, child: child),
        ],
      );
    },
  );
}

/// What a field's problem says, in the app's language. The library's own
/// English words are kept for English, where they say exactly what is
/// wrong.
String problemText(BuildContext context, FieldProblem problem) {
  final AppLocalizations l = context.l10n;
  final bool english = Localizations.localeOf(context).languageCode == 'en';
  return switch (problem.kind) {
    ProblemKind.empty => l.createProblemEmpty,
    ProblemKind.tooLong when problem.limit != null => l.createProblemTooLong(
      problem.limit!,
    ),
    ProblemKind.checksum => l.createProblemChecksum,
    ProblemKind.number => l.createProblemNumber,
    ProblemKind.date => l.createProblemDate,
    ProblemKind.outOfRange when !english || problem.message.isEmpty =>
      l.createProblemOutOfRange,
    _ when english && problem.message.isNotEmpty => problem.message,
    ProblemKind.format when problem.message.isNotEmpty => problem.message,
    ProblemKind.conflict => l.createProblemConflict,
    ProblemKind.unsupported => l.createProblemUnsupported,
    _ => l.createProblemInvalid,
  };
}

/// A rounded note with an icon: information, a warning or a problem.
class CreateNote extends StatelessWidget {
  const CreateNote({
    required this.text,
    this.icon = ZxIcons.info,
    this.tone = CreateNoteTone.info,
    super.key,
  });

  final String text;
  final ScannerIconData icon;
  final CreateNoteTone tone;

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
      padding: const EdgeInsets.all(space3),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radiusMd),
        border: Border.all(
          color: zx.highContrast ? ink : c.line,
          width: zx.edgeWidth,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ScannerIcon(icon, size: 18, color: ink),
          const SizedBox(width: space2),
          Expanded(
            child: Text(
              text,
              style: zx.text.rowDetail.copyWith(
                color: tone == CreateNoteTone.info ? c.ink : ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum CreateNoteTone { info, ok, warn, bad }

/// A small label over a control.
class CreateLabelled extends StatelessWidget {
  const CreateLabelled({required this.label, required this.child, super.key});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(label, style: zx.text.label.copyWith(color: zx.colors.inkMuted)),
        const SizedBox(height: space2),
        child,
      ],
    );
  }
}

/// A sheet from the bottom: a handle, a title and its content.
class CreateSheet extends StatelessWidget {
  const CreateSheet({
    required this.title,
    required this.children,
    this.action,
    super.key,
  });

  final String title;
  final List<Widget> children;

  /// Beside the title, such as Close.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final MediaQueryData media = MediaQuery.of(context);
    return Padding(
      // The keyboard pushes the sheet up.
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(radiusSheet),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              20 + media.viewPadding.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: ShapeDecoration(
                        color: c.line,
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(height: space4),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Semantics(
                          container: true,
                          header: true,
                          child: Text(
                            title,
                            style: zx.text.title.copyWith(color: c.ink),
                          ),
                        ),
                      ),
                      ?action,
                    ],
                  ),
                  for (final Widget child in children) ...<Widget>[
                    const SizedBox(height: space4),
                    child,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks before something is removed; pops `true` on [action].
class CreateConfirm extends StatelessWidget {
  const CreateConfirm({required this.title, required this.action, super.key});

  final String title;
  final String action;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Dialog(
      backgroundColor: c.raised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusLg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(space5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                container: true,
                header: true,
                child: Text(
                  title,
                  style: zx.text.heading.copyWith(color: c.ink),
                ),
              ),
              const SizedBox(height: space5),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: space2,
                runSpacing: space2,
                children: <Widget>[
                  ZxButton(
                    label: context.l10n.createCancel,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  ZxButton(
                    label: action,
                    kind: ZxButtonKind.danger,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A short message at the bottom of the window.
void showCreateNotice(BuildContext context, String text) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
}
