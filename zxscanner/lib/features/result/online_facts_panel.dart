import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../data/online_facts.dart';
import '../../platform/online_facts.dart';
import '../../platform/system_actions.dart';
import '../../ui/buttons.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../settings/online.dart';
import 'result_card.dart';
import 'result_view.dart' show OnlineBadge;

/// Facts about a product, book or vehicle from a service on the internet
/// (board ZxsResultProduct). Off, it says so and offers Look up, which asks
/// once before turning the feature on; on, it shows what the service knows.
class OnlineFactsPanel extends ConsumerWidget {
  const OnlineFactsPanel(this.online, this.query, {super.key});

  final ResultOnline online;
  final FactsQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final bool on = ref
        .watch(onlineFeaturesProvider)
        .allows(featureOf(query.kind));
    final String asked = FactsService.sourceOf(query.kind);
    final AsyncValue<Facts?> facts = on
        ? ref.watch(factsProvider(query))
        : const AsyncValue<Facts?>.data(null);
    final Facts? found = facts.value;
    final TextStyle muted = zx.text.rowDetail.copyWith(
      fontSize: 14,
      height: 20 / 14,
      color: c.inkMuted,
    );
    final TextStyle strong = zx.text.bodyStrong.copyWith(
      height: 22 / 16,
      color: c.ink,
    );
    final List<Widget> body = switch ((on, facts)) {
      (false, _) => <Widget>[
        Text(online.title, style: strong),
        const SizedBox(height: space1),
        Text(online.detail, style: muted),
        const SizedBox(height: space3),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ZxButton(
            label: l10n.factsLookUp,
            onPressed: () => unawaited(_turnOn(context, ref)),
          ),
        ),
      ],
      (true, AsyncLoading<Facts?>()) => <Widget>[
        Text(l10n.factsAsking(asked), style: muted),
        const SizedBox(height: space2),
        const LinearProgressIndicator(minHeight: 2),
      ],
      (true, AsyncError<Facts?>()) => <Widget>[
        Text(l10n.factsUnreachable(asked), style: strong),
        const SizedBox(height: space3),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ZxButton(
            label: l10n.factsRetry,
            onPressed: () => ref.invalidate(factsProvider(query)),
          ),
        ),
      ],
      _ when found == null => <Widget>[
        Text(l10n.factsNothing(asked), style: muted),
      ],
      _ => <Widget>[
        Text(found.title, style: strong),
        if (found.subtitle case final String sub) ...<Widget>[
          const SizedBox(height: space1),
          Text(sub, style: zx.text.body.copyWith(color: c.ink)),
        ],
        for (final String d in found.details) ...<Widget>[
          const SizedBox(height: space1),
          Text(d, style: muted),
        ],
        if (found.link case final Uri link) ...<Widget>[
          const SizedBox(height: space3),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ZxButton(
              label: l10n.factsOpen(found.source),
              kind: ZxButtonKind.text,
              onPressed: () =>
                  unawaited(ref.read(systemActionsProvider).openLink(link)),
            ),
          ),
        ],
      ],
    };
    return Semantics(
      container: true,
      liveRegion: on,
      child: Container(
        padding: const EdgeInsets.all(space4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radiusLg),
          border: Border.all(color: c.line, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // The badge goes under the label when large text leaves no
            // room beside it.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: space2,
              runSpacing: space1,
              children: <Widget>[
                Text(
                  online.label.toUpperCase(),
                  style: zx.text.caption.copyWith(color: c.inkMuted),
                ),
                OnlineBadge(label: found?.source ?? online.service),
              ],
            ),
            const SizedBox(height: 10),
            ...body,
          ],
        ),
      ),
    );
  }

  /// Asks once what Look up sends; Turn on turns the feature on for every
  /// code of its kind.
  Future<void> _turnOn(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = context.l10n;
    // Read now: the panel may be built again while the dialog is open.
    final OnlineFeaturesNotifier features = ref.read(
      onlineFeaturesProvider.notifier,
    );
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => OnlineAskDialog(
        title: l10n.factsAskTitle(switch (query.kind) {
          FactsKind.product => l10n.factsProducts,
          FactsKind.book => l10n.factsBooks,
          FactsKind.vehicle => l10n.factsVehicles,
        }),
        body: l10n.factsAskBody(online.service),
      ),
    );
    if (yes ?? false) {
      features.set(featureOf(query.kind), on: true);
    }
  }
}

/// Asks once before an online feature is turned on: Turn on (or
/// [confirm]) pops `true`.
class OnlineAskDialog extends StatelessWidget {
  const OnlineAskDialog({
    required this.title,
    required this.body,
    this.confirm,
    super.key,
  });

  final String title;
  final String body;

  /// The label of the button that agrees; Turn on by default.
  final String? confirm;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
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
              const SizedBox(height: space2),
              Text(body, style: zx.text.body.copyWith(color: c.inkMuted)),
              const SizedBox(height: space5),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: space2,
                runSpacing: space2,
                children: <Widget>[
                  ZxButton(
                    label: l10n.factsNotNow,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  ZxButton(
                    label: confirm ?? l10n.factsTurnOn,
                    kind: ZxButtonKind.primary,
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
