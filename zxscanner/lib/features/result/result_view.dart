import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/routes.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/qr_format.dart';
import '../../platform/capabilities.dart';
import '../../platform/code_maker.dart' show CodeSpec;
import '../../platform/system_actions.dart';
import '../../ui/buttons.dart';
import '../../ui/icons.dart';
import '../../ui/large_content.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../create/code_design.dart';
import '../create/create_data.dart' show specOfRow;
import '../create/create_page.dart' show CodeThumb;
import '../history/history_lock.dart';
import '../history/history_sheets.dart';
import '../history/history_state.dart';
import '../history/kept_thumbnail.dart';
import '../history/note_sheet.dart';
import '../import/import_start.dart' show showNotice;
import 'link_check.dart';
import 'link_online_row.dart';
import 'online_facts_panel.dart';
import 'result_card.dart';
import 'result_code.dart';
import 'result_kinds.dart';

/// From this width of its own the page puts what was read and its history
/// beside the check and the actions (board ZxsResultDesktop).
const double resultTwoColumnsMinWidth = 760;

/// The result page of one code (boards ZxsResult…): what it is, the check
/// of a link or a payment, one main action, the fields, how it was read and
/// its History entry. [embedded] leaves out the back button, for a pane
/// beside the History list.
class ResultView extends ConsumerStatefulWidget {
  const ResultView({required this.code, this.embedded = false, super.key});

  final ResultCode code;
  final bool embedded;

  @override
  ConsumerState<ResultView> createState() => _ResultViewState();
}

class _ResultViewState extends ConsumerState<ResultView> {
  bool _joined = false;
  bool _saved = false;
  bool _revealed = false;

  @override
  void didUpdateWidget(ResultView old) {
    super.didUpdateWidget(old);
    if (old.code.barcode.text != widget.code.barcode.text) {
      _joined = false;
      _saved = false;
      _revealed = false;
    }
  }

  ResultCards _cards(BuildContext context) {
    final SystemActions system = ref.read(systemActionsProvider);
    return ResultCards(
      l10n: context.l10n,
      texts: ScannerLocalizations.of(context),
      where: ResultPlatform(
        platform: defaultTargetPlatform,
        isWeb: kIsWeb,
        canShare: ref.watch(capabilitiesProvider).canShare,
        canJoinWifi: system.canJoinWifi,
        canAddEsim: system.canAddEsim,
      ),
      now: DateTime.now(),
    );
  }

  Future<void> _run(ResultIntent? intent) async {
    if (intent == null) {
      return;
    }
    final SystemActions system = ref.read(systemActionsProvider);
    final AppLocalizations l10n = context.l10n;
    final String copied = ScannerLocalizations.of(context).copied;
    void notice(String text) {
      if (mounted) {
        showNotice(context, text);
      }
    }

    switch (intent) {
      case CopyIntent(:final String text):
        await system.copy(text);
        notice(copied);
      case OpenIntent(
        :final Uri uri,
        :final String? orCopy,
        :final String? copiedNote,
      ):
        bool opened;
        try {
          opened = await system.openLink(uri);
        } on Object {
          opened = false;
        }
        if (opened) {
          return;
        }
        // No app here takes it: what it holds goes on the clipboard.
        if (orCopy == null) {
          notice(l10n.resultOpenFailed);
        } else {
          await system.copy(orCopy);
          notice(copiedNote ?? l10n.actionNoAppCopied);
        }
      case ShareIntent(:final String text):
        await system.share(text);
      case AddContactIntent(:final ContactContent contact, :final String vCard):
        if (await system.addContact(contact, vCard) == SystemOutcome.failed) {
          await system.copy(vCard);
          notice(l10n.actionNoAppCopied);
        }
      case AddEventIntent(:final EventContent event, :final String iCalendar):
        if (await system.addEvent(event, iCalendar) == SystemOutcome.failed) {
          await system.copy(iCalendar);
          notice(l10n.actionNoAppCopied);
        }
      case AddEsimIntent(:final String activationCode):
        switch (await system.addEsim(activationCode)) {
          case EsimAdd.opened:
            break;
          case EsimAdd.pasteCode:
            notice(l10n.actionEsimPaste);
          case EsimAdd.failed:
            await system.copy(activationCode);
            notice(l10n.actionNoAppCopied);
        }
      case SaveFileIntent(:final Uint8List bytes, :final String name):
        await system.shareFile(
          bytes,
          name: name,
          mimeType: 'application/octet-stream',
        );
      case JoinWifiIntent(:final WifiContent wifi):
        final WifiJoin join = await system.joinWifi(wifi);
        if (!mounted) {
          return;
        }
        switch (join) {
          case WifiJoin.joined:
            setState(() => _joined = true);
          case WifiJoin.saved:
            setState(() => _saved = true);
          case WifiJoin.cancelled:
            break;
          case WifiJoin.failed:
            notice(l10n.resultWifiJoinFailed);
        }
      case ShowCodeIntent():
        await showResultCode(context, widget.code);
      case RevealIntent():
        setState(() => _revealed = true);
      case EditCopyIntent(:final String kind, :final String rowId):
        // A new code: saving it leaves this one as it is. Over this page,
        // so Back comes back to it.
        unawaited(context.push(createCopyPath(kind, rowId)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ResultCards cards = _cards(context);
    final ResultCard card = cards.of(
      widget.code,
      joined: _joined,
      saved: _saved,
      revealed: _revealed,
    );
    final bool apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final List<Widget> main = <Widget>[
      _Hero(code: widget.code, card: card),
      if (card.link case final LinkCheck link) _Address(link),
      if (card.check case final ResultCheck check) _CheckPanel(check),
      if (card.primary != null || card.secondary != null)
        _Actions(card: card, onRun: _run, apple: apple),
      if (card.quick.isNotEmpty) _Quick(card.quick, onRun: _run),
      if (card.chips.isNotEmpty) _Chips(card.chips, onRun: _run),
      if (card.online case final ResultOnline online)
        OnlineFactsPanel(online, online.query),
    ];
    final List<Widget> fields = <Widget>[
      if (card.fields.isNotEmpty) _Fields(card.fields, onRun: _run),
      for (final ResultNote note in card.notes) _Note(note),
    ];
    final List<Widget> side = <Widget>[
      if (card.asRead case final String text)
        _AsRead(text, label: card.asReadLabel),
      _HistoryPart(widget.code, where: cards.where, onRun: _run),
    ];
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        // Return does the main action, ⌘C (Ctrl+C) copies (board
        // ZxsResultDesktop).
        const SingleActivator(LogicalKeyboardKey.enter): pressFocusedOr(
          () => unawaited(_run(card.primary?.intent)),
        ),
        if (card.copyText case final String text)
          SingleActivator(
            LogicalKeyboardKey.keyC,
            meta: apple,
            control: !apple,
          ): () =>
              unawaited(_run(CopyIntent(text))),
      },
      child: Focus(
        autofocus: true,
        // For the shortcuts only: not a Tab stop.
        skipTraversal: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _TopBar(code: widget.code, card: card, embedded: widget.embedded),
            Expanded(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  final bool two = box.maxWidth >= resultTwoColumnsMinWidth;
                  // One column stays a readable width: a phone in
                  // landscape has it in the middle.
                  final double edge = two
                      ? 32
                      : readableSide(box.maxWidth, space4);
                  final EdgeInsets padding = EdgeInsets.fromLTRB(
                    edge,
                    space2,
                    edge,
                    space5 + MediaQuery.paddingOf(context).bottom,
                  );
                  if (!two) {
                    return ListView(
                      padding: padding,
                      children: _spaced(<Widget>[...main, ...fields, ...side]),
                    );
                  }
                  return SingleChildScrollView(
                    padding: padding,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _spaced(<Widget>[...main, ...fields]),
                          ),
                        ),
                        const SizedBox(width: space5),
                        SizedBox(
                          width: 300,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _spaced(side),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [children] with the page's gap between them.
List<Widget> _spaced(List<Widget> children) => <Widget>[
  for (int i = 0; i < children.length; i++) ...<Widget>[
    if (i > 0) const SizedBox(height: space4),
    children[i],
  ],
];

// ---------------------------------------------------------------------------
// The top: back, favourite, share.

class _TopBar extends ConsumerWidget {
  const _TopBar({
    required this.code,
    required this.card,
    required this.embedded,
  });

  final ResultCode code;
  final ResultCard card;
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final CodeRow? row = code.row;
    // The navigator, not GoRouter: a code just read opens in a plain route.
    final bool canPop = !embedded && Navigator.canPop(context);
    final String? share = card.copyText;
    final bool canShare = ref.watch(capabilitiesProvider).canShare;
    return Padding(
      padding: const EdgeInsets.fromLTRB(space4, space3, space4, space2),
      child: Row(
        children: <Widget>[
          if (canPop)
            ZxIconButton(
              icon: ZxIcons.back,
              tooltip: l10n.back,
              onPressed: () => unawaited(Navigator.maybePop(context)),
            ),
          const Spacer(),
          if (row != null) ...<Widget>[
            ZxIconButton(
              icon: ZxIcons.star,
              tooltip: row.favourite
                  ? l10n.resultFavouriteRemove
                  : l10n.resultFavouriteAdd,
              selected: row.favourite,
              onPressed: () => unawaited(
                ref
                    .read(historyProvider)
                    .edit(row.id, favourite: !row.favourite),
              ),
            ),
            const SizedBox(width: space2),
          ],
          if (share != null && canShare)
            ZxIconButton(
              icon: ZxIcons.share,
              tooltip: l10n.resultShare,
              onPressed: () =>
                  unawaited(ref.read(systemActionsProvider).share(share)),
            ),
          if (row != null) ...<Widget>[
            const SizedBox(width: space2),
            ZxIconButton(
              icon: ZxIcons.more,
              tooltip: l10n.resultMore,
              onPressed: () => unawaited(_more(context, ref, row)),
            ),
          ],
        ],
      ),
    );
  }

  /// Note, folder and tags, moving, tagging and deleting, as History's
  /// menu does; deleting goes back and offers Undo.
  Future<void> _more(BuildContext context, WidgetRef ref, CodeRow row) {
    final AppLocalizations l10n = context.l10n;
    final String title = row.title.isEmpty ? row.payload : row.title;
    return showMenuSheet(
      context,
      title: title,
      actions: <MenuAction>[
        MenuAction(
          ZxIcons.note,
          l10n.historyNoteTitle,
          () => unawaited(showCodeNoteSheet(context, row.id)),
        ),
        MenuAction(
          ZxIcons.folder,
          l10n.historyMove,
          () => unawaited(moveCodes(context, ref, <String>[row.id])),
        ),
        MenuAction(
          ZxIcons.tag,
          l10n.historyTag,
          () => unawaited(tagCodes(context, ref, <String>[row.id])),
        ),
        MenuAction(ZxIcons.trash, l10n.historyDelete, () {
          // Deleted while the page still shows, so the snack has a place;
          // then the page goes.
          final NavigatorState navigator = Navigator.of(context);
          final bool back = !embedded && navigator.canPop();
          unawaited(
            deleteWithUndo(context, ref, <String>[row.id], title: title).then((
              _,
            ) {
              if (back && navigator.mounted) {
                navigator.pop();
              }
            }),
          );
        }, danger: true),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// What it is.

class _Hero extends StatelessWidget {
  const _Hero({required this.code, required this.card});

  final ResultCode code;
  final ResultCard card;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final BarcodeFormat format = code.barcode.format;
    final bool created = code.row?.origin == CodeOrigin.created;
    final Widget text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Read with the title as one heading: "Wi‑Fi, Studio 5G" (board
        // ZxsA11yVoice); the capitals would be spelt out.
        ExcludeSemantics(
          child: Row(
            children: <Widget>[
              ScannerIcon(card.icon, size: 16, color: c.inkMuted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  card.kind.toUpperCase(),
                  style: zx.text.caption.copyWith(color: c.inkMuted),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          container: true,
          header: true,
          label: '${card.kind}, ${card.title}',
          excludeSemantics: true,
          child: Text(
            card.title,
            style: card.titleMono
                ? zx.text.payload.copyWith(
                    color: c.ink,
                    fontSize: 22,
                    height: 28 / 22,
                    fontWeight: FontWeight.w600,
                  )
                : zx.text.largeTitle.copyWith(
                    color: c.ink,
                    fontSize: 28,
                    height: 34 / 28,
                  ),
          ),
        ),
        if (card.subtitle case final String subtitle) ...<Widget>[
          const SizedBox(height: 2),
          Text(subtitle, style: zx.text.hint.copyWith(color: c.inkMuted)),
        ],
        const SizedBox(height: space2),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            if (format != BarcodeFormat.unknown)
              _FormatChip(
                code.barcode.symbologyIdentifier.isEmpty
                    ? format.displayName
                    : '${format.displayName} · '
                          '${code.barcode.symbologyIdentifier}',
              ),
            if (code.row != null)
              ZxTag(
                created ? l10n.resultCreated : l10n.resultScanned,
                tone: created ? ZxTagTone.made : ZxTagTone.neutral,
              ),
          ],
        ),
      ],
    );
    // From 150 % text the picture goes above the title (board ZxsA11yText).
    final bool large = isLargeText(context);
    final Widget picture = codePicture(code.barcode, code.row, size: 96);
    if (large) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[picture, const SizedBox(height: 14), text],
      );
    }
    return Row(
      children: <Widget>[
        picture,
        const SizedBox(width: space4),
        Expanded(child: text),
      ],
    );
  }
}

/// The picture of [barcode] on the result page: a code made in Create
/// drawn as it was designed, its colours and logo, like Create's lists
/// show it; any other code as History kept it ([KeptThumbnail]).
Widget codePicture(Barcode barcode, CodeRow? row, {required double size}) {
  if (row != null &&
      row.origin == CodeOrigin.created &&
      specOfRow(row) != null) {
    return CodeThumb(row: row, size: size);
  }
  return KeptThumbnail(barcode, picture: row?.picture, size: size);
}

/// The format and its AIM identifier, in mono on mint.
class _FormatChip extends StatelessWidget {
  const _FormatChip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: space2, vertical: 3),
      decoration: BoxDecoration(
        color: zx.colors.lockSoft,
        borderRadius: BorderRadius.circular(8),
        border: zx.highContrast ? Border.all(color: zx.colors.lockInk) : null,
      ),
      child: Text(text, style: zx.text.mono.copyWith(color: zx.colors.lockInk)),
    );
  }
}

/// The full address: the host bold, the rest muted (board ZxsResultLink).
class _Address extends StatelessWidget {
  const _Address(this.link);

  final LinkCheck link;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final (String before, String host, String after) = link.address;
    final TextStyle style = zx.text.payload.copyWith(color: zx.colors.inkMuted);
    return SelectableText.rich(
      TextSpan(
        style: style,
        children: <InlineSpan>[
          TextSpan(text: before),
          TextSpan(
            text: host,
            style: TextStyle(color: zx.colors.ink, fontWeight: FontWeight.w700),
          ),
          TextSpan(text: after),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// The check.

(Color fill, Color ink) _toneColors(ZxColors c, ResultTone tone) =>
    switch (tone) {
      ResultTone.ok => (c.lockSoft, c.lockInk),
      ResultTone.warn => (c.warnSoft, c.signalInk),
      ResultTone.bad => (c.dangerSoft, c.danger),
      ResultTone.neutral || ResultTone.off => (c.raised, c.inkMuted),
    };

class _CheckPanel extends StatelessWidget {
  const _CheckPanel(this.check);

  final ResultCheck check;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final (Color fill, Color ink) = _toneColors(c, check.tone);
    final bool neutral = check.tone == ResultTone.neutral;
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(space4),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(radiusLg),
          border: neutral || zx.highContrast
              ? Border.all(
                  color: neutral ? c.line : ink,
                  width: zx.highContrast ? 2 : zx.edgeWidth,
                )
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                ScannerIcon(check.icon, size: 22, color: neutral ? c.ink : ink),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    container: true,
                    header: true,
                    child: Text(
                      check.title,
                      style: zx.text.bodyStrong.copyWith(
                        fontSize: 17,
                        height: 22 / 17,
                        color: neutral ? c.ink : ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            for (final ResultCheckRow row in check.rows) ...<Widget>[
              const SizedBox(height: space3),
              if (row.live case final (LiveLinkCheck, Uri) live)
                LiveLinkRow(row, live.$1, live.$2)
              else
                ResultCheckRowView(row),
            ],
          ],
        ),
      ),
    );
  }
}

/// One finding of a check: its mark, text and detail, and an [action]
/// under them, such as Check for an online check that is off.
class ResultCheckRowView extends StatelessWidget {
  const ResultCheckRowView(this.row, {this.action, super.key});

  final ResultCheckRow row;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final (_, Color ink) = _toneColors(c, row.tone);
    final Widget finding = MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ScannerIcon(row.icon, size: 20, color: ink),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      row.title,
                      style: zx.text.rowDetail.copyWith(
                        fontSize: 14,
                        height: 20 / 14,
                        color: c.ink,
                      ),
                    ),
                    if (row.online) const OnlineBadge(),
                  ],
                ),
                if (row.detail case final String detail)
                  Text(
                    detail,
                    style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (action case final Widget action) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          finding,
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 30, top: space2),
            child: action,
          ),
        ],
      );
    }
    return finding;
  }
}

/// The "online" mark of something that would send data away.
class OnlineBadge extends StatelessWidget {
  const OnlineBadge({this.label, super.key});

  /// Words other than "Online": the service.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final Color ink = zx.colors.focus;
    // Grows and wraps with large text; always in a Wrap, so its width is
    // bounded.
    return Container(
      constraints: const BoxConstraints(minHeight: 20),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: zx.highContrast ? Border.all(color: ink) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ScannerIcon(ZxIcons.globe, size: 11, color: ink),
          const SizedBox(width: space1),
          Flexible(
            child: Text(
              (label ?? context.l10n.resultOnline).toUpperCase(),
              style: zx.text.caption.copyWith(
                color: ink,
                fontSize: 10,
                height: 14 / 10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Actions.

class _Actions extends StatelessWidget {
  const _Actions({
    required this.card,
    required this.onRun,
    required this.apple,
  });

  final ResultCard card;
  final ValueChanged<ResultIntent?> onRun;
  final bool apple;

  @override
  Widget build(BuildContext context) {
    final bool desktop =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.macOS ||
            defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.linux);
    final ResultAction? primary = card.primary;
    final ResultAction? secondary = card.secondary;
    final List<Widget> buttons = <Widget>[
      if (primary != null)
        ZxButton(
          label: primary.label,
          icon: primary.icon,
          kind: card.primaryInk ? ZxButtonKind.ink : ZxButtonKind.primary,
          large: true,
          expand: true,
          onPressed: primary.intent == null
              ? null
              : () => onRun(primary.intent),
        ),
      if (secondary != null)
        ZxButton(
          label: secondary.label,
          large: true,
          expand: true,
          shortcut:
              desktop &&
                  secondary.intent is CopyIntent &&
                  primary?.intent is! CopyIntent
              ? (apple ? '⌘C' : 'Ctrl+C')
              : null,
          onPressed: secondary.intent == null
              ? null
              : () => onRun(secondary.intent),
        ),
    ];
    // Side by side; under each other with large text (board ZxsA11yText).
    if (isLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < buttons.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 10),
            buttons[i],
          ],
        ],
      );
    }
    return Row(
      children: <Widget>[
        for (int i = 0; i < buttons.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: space3),
          Expanded(child: buttons[i]),
        ],
      ],
    );
  }
}

/// Call, message, email, website: large buttons in a row (board
/// ZxsResultContact).
class _Quick extends StatelessWidget {
  const _Quick(this.actions, {required this.onRun});

  final List<ResultAction> actions;
  final ValueChanged<ResultIntent?> onRun;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    // Two in a row with large text, so the names keep whole words.
    final int perRow = isLargeText(context) && actions.length > 2
        ? 2
        : actions.length;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) => Wrap(
        spacing: space2,
        runSpacing: space2,
        children: <Widget>[
          for (int i = 0; i < actions.length; i++)
            SizedBox(
              width: (box.maxWidth - (perRow - 1) * space2) / perRow,
              child: Tappable(
                onTap: () => onRun(actions[i].intent),
                semanticLabel: actions[i].label,
                excludeChildSemantics: true,
                focusRadius: BorderRadius.circular(18),
                builder: (BuildContext context, TapState state) => PressFade(
                  state: state,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 64),
                    padding: const EdgeInsets.symmetric(vertical: space2),
                    decoration: BoxDecoration(
                      color: state.hovered
                          ? Color.alphaBlend(
                              c.ink.withValues(alpha: 0.04),
                              c.raised,
                            )
                          : c.raised,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: c.line, width: zx.edgeWidth),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        if (actions[i].icon case final ScannerIconData icon)
                          ScannerIcon(icon, size: 22, color: c.lockInk),
                        const SizedBox(height: space1),
                        Text(
                          actions[i].label,
                          textAlign: TextAlign.center,
                          style: zx.text.tab.copyWith(color: c.lockInk),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips(this.actions, {required this.onRun});

  final List<ResultAction> actions;
  final ValueChanged<ResultIntent?> onRun;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: space2,
    runSpacing: space2,
    children: <Widget>[
      for (final ResultAction a in actions)
        ResultChip(
          label: a.label,
          icon: a.icon,
          onTap: a.intent == null ? null : () => onRun(a.intent),
        ),
    ],
  );
}

/// A small action with an icon, 38 high (`zr-chip` of the canvas).
class ResultChip extends StatelessWidget {
  const ResultChip({
    required this.label,
    required this.onTap,
    this.icon,
    super.key,
  });

  final String label;
  final ScannerIconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Tappable(
      onTap: onTap,
      semanticLabel: label,
      excludeChildSemantics: true,
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: space3),
          decoration: ShapeDecoration(
            color: state.hovered
                ? Color.alphaBlend(c.ink.withValues(alpha: 0.04), c.raised)
                : c.raised,
            shape: StadiumBorder(
              side: BorderSide(color: c.line, width: zx.edgeWidth),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon case final ScannerIconData icon) ...<Widget>[
                ScannerIcon(icon, size: 18, color: c.ink),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  style: zx.text.label.copyWith(letterSpacing: 0, color: c.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Fields and notes.

class _Fields extends StatelessWidget {
  const _Fields(this.fields, {required this.onRun});

  final List<ResultField> fields;
  final ValueChanged<ResultIntent?> onRun;

  @override
  Widget build(BuildContext context) => ZxGroup(
    children: <Widget>[
      for (final ResultField f in fields) _FieldRow(f, onRun: onRun),
    ],
  );
}

class _FieldRow extends StatefulWidget {
  const _FieldRow(this.field, {required this.onRun});

  final ResultField field;
  final ValueChanged<ResultIntent?> onRun;

  @override
  State<_FieldRow> createState() => _FieldRowState();
}

class _FieldRowState extends State<_FieldRow> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final ResultField f = widget.field;
    final ScannerLocalizations texts = ScannerLocalizations.of(context);
    final bool hidden = f.secret && !_shown;
    final Color ink = switch (f.tone) {
      ResultTone.bad => c.danger,
      ResultTone.warn => c.signalInk,
      _ => c.ink,
    };
    final TextStyle valueStyle = f.mono
        ? zx.text.payload.copyWith(fontSize: 14, height: 20 / 14, color: ink)
        : zx.text.row.copyWith(color: ink);
    final Widget label = Text(
      f.label,
      style: zx.text.rowDetail.copyWith(
        fontSize: 14,
        height: 20 / 14,
        color: c.inkMuted,
      ),
    );
    final Widget value = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          // A hidden password is read as hidden, not as its dots.
          label: hidden ? context.l10n.resultValueHidden : null,
          excludeSemantics: hidden,
          child: hidden
              ? Text('•' * 12, style: valueStyle)
              : SelectableText(f.value, style: valueStyle),
        ),
        if (f.detail case final String detail)
          Text(
            detail,
            style: zx.text.rowDetail.copyWith(
              fontSize: 12,
              height: 16 / 12,
              color: c.inkMuted,
            ),
          ),
      ],
    );
    final Widget? trailing = f.secret
        ? _SmallIconButton(
            icon: _shown ? ZxIcons.eyeOff : ZxIcons.eye,
            tooltip: _shown ? texts.hide : texts.show,
            onPressed: () => setState(() => _shown = !_shown),
          )
        : f.copy != null
        ? _SmallIconButton(
            icon: ZxIcons.copy,
            tooltip: '${context.l10n.resultCopy} · ${f.label}',
            onPressed: () => widget.onRun(CopyIntent(f.copy!)),
          )
        : null;
    // With large text the label goes above the value (board ZxsA11yText).
    final bool large = isLargeText(context);
    // Label and value are one item for screen readers: "Network, Studio
    // 5G"; the row's button stays an item of its own.
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.fromLTRB(space4, 0, space2, 0),
      child: Row(
        children: <Widget>[
          Expanded(
            child: MergeSemantics(
              // The padding is inside: the item is the row's full height.
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(vertical: 6),
                alignment: AlignmentDirectional.centerStart,
                child: large
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          label,
                          const SizedBox(height: 2),
                          value,
                        ],
                      )
                    : Row(
                        children: <Widget>[
                          SizedBox(width: 104, child: label),
                          const SizedBox(width: space3),
                          Expanded(child: value),
                        ],
                      ),
              ),
            ),
          ),
          if (trailing != null) trailing else const SizedBox(width: space2),
        ],
      ),
    );
  }
}

/// A flat icon button, 36 × 36 (`ibtn flat` of the canvas).
class _SmallIconButton extends StatelessWidget {
  const _SmallIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final ScannerIconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ZxColors c = ZxTheme.of(context).colors;
    return Tappable(
      onTap: onPressed,
      tooltip: tooltip,
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: state.hovered ? c.ink.withValues(alpha: 0.06) : null,
          ),
          child: ScannerIcon(icon, size: 20, color: c.ink),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.note);

  final ResultNote note;

  @override
  Widget build(BuildContext context) =>
      ResultNoteBox(note.text, icon: note.icon);
}

/// A quiet remark in a box (`zr-note` of the canvas).
class ResultNoteBox extends StatelessWidget {
  const ResultNoteBox(this.text, {this.icon = ZxIcons.info, super.key});

  final String text;
  final ScannerIconData icon;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: space3),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.line, width: zx.edgeWidth),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ScannerIcon(icon, size: 18, color: c.inkMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: zx.text.rowDetail.copyWith(color: c.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// The text as read, in mono (`payload card` of the canvas).
class _AsRead extends StatelessWidget {
  const _AsRead(this.text, {this.label});

  final String text;
  final String? label;

  @override
  Widget build(BuildContext context) =>
      ResultPayload(label: label ?? context.l10n.resultAsRead, text: text);
}

/// A labelled text in mono on a raised card.
class ResultPayload extends StatelessWidget {
  const ResultPayload({
    required this.label,
    required this.text,
    this.small = false,
    super.key,
  });

  final String label;
  final String text;

  /// Smaller and quieter, on the page's surface: bytes.
  final bool small;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ZxSectionLabel(label),
        Container(
          padding: small
              ? const EdgeInsets.symmetric(horizontal: space3, vertical: 10)
              : const EdgeInsets.symmetric(horizontal: space4, vertical: 14),
          decoration: BoxDecoration(
            color: small ? c.surface : c.raised,
            borderRadius: BorderRadius.circular(small ? 12 : radiusLg),
            border: small
                ? null
                : Border.all(color: c.line, width: zx.edgeWidth),
          ),
          child: SelectableText(
            text,
            style: small
                ? zx.text.mono.copyWith(
                    letterSpacing: 0,
                    height: 18 / 12,
                    color: c.inkMuted,
                  )
                : zx.text.payload.copyWith(color: c.ink),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// History: when and how it was read, its note, folder and tags, and the
// technical details. Editing them is History's (C3).

/// "Today, 14:22", "Yesterday, 18:30", or the date.
/// The time is written as the system writes it (14:22 or 2:22 PM), as
/// History does.
String resultWhen(BuildContext context, DateTime at, {DateTime? now}) {
  final String time = timeOfDay(context, at);
  return switch (dayOf(now ?? DateTime.now()).difference(dayOf(at)).inDays) {
    0 => context.l10n.resultToday(time),
    1 => context.l10n.resultYesterday(time),
    _ => '${ScannerLocalizations.of(context).fullDate(at.toLocal())}, $time',
  };
}

/// Where a code came from, in words.
String resultOrigin(AppLocalizations l10n, CodeRow row) {
  final String origin = switch (row.origin) {
    CodeOrigin.camera => l10n.resultFromCamera,
    CodeOrigin.image => l10n.resultFromImage,
    CodeOrigin.pdf => l10n.resultFromPdf,
    CodeOrigin.screen => l10n.resultFromScreen,
    CodeOrigin.shared => l10n.resultFromShared,
    CodeOrigin.created => l10n.resultFromCreated,
    CodeOrigin.imported => l10n.resultFromImported,
  };
  return row.sourceDetail == null ? origin : '$origin · ${row.sourceDetail}';
}

class _HistoryPart extends StatelessWidget {
  const _HistoryPart(this.code, {required this.where, required this.onRun});

  final ResultCode code;

  /// The system, for the map the place opens in.
  final ResultPlatform where;
  final ValueChanged<ResultIntent?> onRun;

  @override
  Widget build(BuildContext context) {
    final ZxColors c = ZxTheme.of(context).colors;
    final AppLocalizations l10n = context.l10n;
    final CodeRow? row = code.row;
    Widget icon(ScannerIconData i) =>
        ScannerIcon(i, size: 20, color: c.inkMuted);
    return ZxGroup(
      children: <Widget>[
        if (row != null) ...<Widget>[
          ZxRow(
            leading: icon(ZxIcons.history),
            title: resultWhen(context, row.createdAt),
            detail: resultOrigin(l10n, row),
          ),
          // Where it was scanned, when Save the place was on; a tap opens
          // the map of the system, as a geo: code does.
          if ((row.latitude, row.longitude) case (
            final double lat,
            final double lon,
          ))
            ZxRow(
              leading: icon(ZxIcons.pin),
              title: coordinates(lat, lon),
              detail: l10n.resultPlace,
              chevron: true,
              onTap: () => onRun(
                OpenIntent(
                  mapsUri(GeoContent(latitude: lat, longitude: lon), where),
                  orCopy: '$lat, $lon',
                ),
              ),
            ),
          if (row.note case final String note when note.trim().isNotEmpty)
            ZxRow(
              leading: icon(ZxIcons.note),
              title: note,
              detail: ScannerLocalizations.of(context).note,
            ),
          // The folder opens as a batch: its codes, export, check-in.
          if ((code.folder, row.folderId) case (
            final String folder,
            final String folderId,
          ))
            ZxRow(
              leading: icon(ZxIcons.folder),
              title: folder,
              detail: l10n.resultFolder,
              chevron: true,
              onTap: () => unawaited(
                context.push(
                  batchPath(
                    folderId,
                    fromHistory: HistoryLockGate.covers(context),
                  ),
                ),
              ),
            ),
          if (code.tags.isNotEmpty)
            ZxRow(
              leading: icon(ZxIcons.tag),
              title: code.tags.join(', '),
              detail: l10n.resultTags,
            ),
        ],
        ZxRow(
          leading: icon(ZxIcons.info),
          title: l10n.resultDetails,
          detail: l10n.resultDetailsHint,
          chevron: true,
          onTap: row == null
              ? () => unawaited(
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) => Scaffold(
                        body: SafeArea(child: ResultDetailsView(code: code)),
                      ),
                    ),
                  ),
                )
              : () => unawaited(
                  context.push(
                    resultDetailsPath(
                      row.id,
                      fromHistory: HistoryLockGate.covers(context),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Technical details (board ZxsResultDetails).

/// The technical details of [code]: format, content, what the engine told
/// (version, error correction, rotation, AIM identifier), how it was read,
/// the text and the bytes.
class ResultDetailsView extends ConsumerWidget {
  const ResultDetailsView({required this.code, super.key});

  final ResultCode code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final ScannerLocalizations texts = ScannerLocalizations.of(context);
    final Barcode b = code.barcode;
    final CodeRow? row = code.row;
    // Known of a code just read, and of one History kept them of.
    final bool told = row == null || row.details != null;
    final List<int> bytes = resultBytes(code);
    final bool secret = code.otpWithoutSecret || code.content is OtpContent;
    final SystemActions system = ref.read(systemActionsProvider);
    Future<void> copy(String text) async {
      await system.copy(text);
      if (context.mounted) {
        showNotice(context, texts.copied);
      }
    }

    final List<ResultField> fields = <ResultField>[
      ResultField(l10n.resultContent, texts.kindOf(code.content)),
      if (b.version case final String v) ResultField(l10n.resultVersion, v),
      if (b.ecLevel case final String ec) ResultField(l10n.resultEcLevel, ec),
      if (qrMaskOf(b, row?.picture) case final int mask)
        ResultField(l10n.resultMask, '$mask', detail: l10n.resultMaskDetail),
      if (told) ...<ResultField>[
        ResultField(l10n.resultTurned, '${b.rotation}°'),
        ResultField(
          l10n.resultMirrored,
          b.isMirrored ? l10n.resultYes : l10n.resultNo,
          detail: b.isInverted ? l10n.resultInverted : null,
        ),
      ],
      if (b.sequence case final BarcodeSequence s)
        ResultField(
          l10n.resultSequence,
          l10n.resultSequencePart(s.index + 1, s.size),
        ),
      if (b.symbologyIdentifier.isNotEmpty)
        ResultField(
          l10n.resultAimId,
          b.symbologyIdentifier,
          mono: true,
          detail: l10n.resultAimDetail,
        ),
      if (row != null)
        ResultField(
          l10n.resultRead,
          resultOrigin(l10n, row),
          detail: resultWhen(context, row.createdAt),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(space4, space3, space4, space2),
          child: Row(
            children: <Widget>[
              if (Navigator.canPop(context))
                ZxIconButton(
                  icon: ZxIcons.back,
                  tooltip: l10n.back,
                  onPressed: () => unawaited(Navigator.maybePop(context)),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(space4, space2, space4, space5),
            children: _spaced(<Widget>[
              Row(
                children: <Widget>[
                  codePicture(b, row, size: 120),
                  const SizedBox(width: space4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            ScannerIcon(
                              ZxIcons.info,
                              size: 16,
                              color: c.inkMuted,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                l10n.resultDetails.toUpperCase(),
                                style: zx.text.caption.copyWith(
                                  color: c.inkMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Semantics(
                          container: true,
                          header: true,
                          child: Text(
                            b.format == BarcodeFormat.unknown
                                ? texts.kindOf(code.content)
                                : b.format.displayName,
                            style: zx.text.largeTitle.copyWith(
                              color: c.ink,
                              fontSize: 24,
                              height: 30 / 24,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              _Fields(fields, onRun: (ResultIntent? _) {}),
              if (!told) ResultNoteBox(l10n.resultDetailsNotKept),
              if (!secret) ...<Widget>[
                ResultPayload(label: l10n.resultAsRead, text: b.text),
                ResultPayload(
                  label: l10n.resultBytes(bytes.length),
                  text: hexBytes(bytes),
                  small: true,
                ),
                Wrap(
                  spacing: space2,
                  runSpacing: space2,
                  children: <Widget>[
                    ResultChip(
                      label: l10n.resultCopyText,
                      icon: ZxIcons.copy,
                      onTap: () => unawaited(copy(b.text)),
                    ),
                    ResultChip(
                      label: l10n.resultCopyBytes,
                      icon: ZxIcons.copy,
                      onTap: () => unawaited(copy(hexBytes(bytes))),
                    ),
                  ],
                ),
              ],
            ]),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Show as code.

/// Shows [code] drawn large on white, to be scanned from the screen.
Future<void> showResultCode(BuildContext context, ResultCode code) {
  final Barcode b = code.barcode;
  final BarcodeFormat format = b.format.canWrite
      ? b.format
      : BarcodeFormat.qrCode;
  final String kind = ScannerLocalizations.of(context).kindOf(code.content);
  // A code made in Create is shown in its style, frame and all, with its
  // error correction.
  final CodeRow? row = code.row;
  final CodeSpec? made = row != null && row.origin == CodeOrigin.created
      ? specOfRow(row)
      : null;
  // A scanned matrix code is shown by the modules that were read (kept in
  // History with its picture), so it is the same picture, mask and all;
  // encoded again, one text can make another picture. Without them it is
  // encoded with the error correction and version that were read.
  final BarcodeSymbol? scanned =
      made == null && b.format != BarcodeFormat.maxiCode ? b.symbol : null;
  final bool sameFormat = format == b.format;
  final BarcodeWriter writer = BarcodeWriter(
    format,
    gs1: b.contentType == BarcodeContentType.gs1,
    errorCorrection: format.hasErrorCorrection
        ? made?.errorCorrection ??
              (sameFormat ? _qrErrorCorrection(b.ecLevel) : null)
        : null,
    version: made == null && sameFormat && format == BarcodeFormat.qrCode
        ? int.tryParse(b.version ?? '')
        : null,
  );
  final BarcodeStyle style = row != null && row.origin == CodeOrigin.created
      ? CodeDesign.decode(row.design).toStyle()
      : BarcodeStyle.classic;
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      final ZxTheme zx = ZxTheme.of(context);
      Widget failed(BuildContext context, BarcodeWriteException error) =>
          Center(
            child: Text(
              error.message,
              style: zx.text.rowDetail.copyWith(color: zx.colors.inkMuted),
            ),
          );
      return Dialog(
        child: Padding(
          padding: const EdgeInsets.all(space5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(kind, style: zx.text.title.copyWith(color: zx.colors.ink)),
              const SizedBox(height: space4),
              Container(
                constraints: const BoxConstraints(maxHeight: 320),
                padding: const EdgeInsets.all(space4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.circular(radiusLg),
                ),
                child: AspectRatio(
                  aspectRatio: format.isLinear ? 2 : 1,
                  child: scanned != null
                      ? BarcodeView.symbol(scanned, semanticLabel: kind)
                      : b.contentType == BarcodeContentType.binary
                      ? BarcodeView.bytes(
                          b.bytes,
                          writer: writer,
                          style: style,
                          semanticLabel: kind,
                          errorBuilder: failed,
                        )
                      : BarcodeView(
                          b.text,
                          writer: writer,
                          style: style,
                          semanticLabel: kind,
                          errorBuilder: failed,
                        ),
                ),
              ),
              const SizedBox(height: space4),
              ZxButton(
                label: context.l10n.resultClose,
                expand: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// The error correction a QR, Micro QR or rMQR code was read with (`L`,
/// `M`, `Q`, `H`); `null` for other levels.
ErrorCorrection? _qrErrorCorrection(String? level) => switch (level) {
  'L' => ErrorCorrection.low,
  'M' => ErrorCorrection.medium,
  'Q' => ErrorCorrection.quartile,
  'H' => ErrorCorrection.high,
  _ => null,
};

/// The code [id] of History on its page; says so once it is deleted.
class StoredResultView extends ConsumerWidget {
  const StoredResultView({required this.id, this.embedded = false, super.key});

  final String id;
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<ResultCode?> code = ref.watch(storedResultProvider(id));
    return switch (code) {
      AsyncData<ResultCode?>(value: final ResultCode code) => ResultView(
        code: code,
        embedded: embedded,
      ),
      AsyncData<ResultCode?>() ||
      AsyncError<ResultCode?>() => _Missing(embedded: embedded),
      _ => const SizedBox.shrink(),
    };
  }
}

class _Missing extends StatelessWidget {
  const _Missing({required this.embedded});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(space4, space3, space4, space2),
          child: Row(
            children: <Widget>[
              if (!embedded && Navigator.canPop(context))
                ZxIconButton(
                  icon: ZxIcons.back,
                  tooltip: context.l10n.back,
                  onPressed: () => unawaited(Navigator.maybePop(context)),
                ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(space5),
              child: Text(
                context.l10n.resultMissing,
                textAlign: TextAlign.center,
                style: zx.text.body.copyWith(color: zx.colors.inkMuted),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
