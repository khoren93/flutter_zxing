import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIconData;
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../platform/link_online.dart';
import '../../ui/buttons.dart';
import '../../ui/icons.dart';
import '../settings/online.dart';
import 'link_check.dart';
import 'online_facts_panel.dart' show OnlineAskDialog;
import 'result_card.dart';
import 'result_view.dart' show ResultCheckRowView;

/// Where a short link leads, asked only while the feature is on.
final FutureProviderFamily<LinkTarget, Uri> unshortenProvider = FutureProvider
    .autoDispose
    .family<LinkTarget, Uri>(
      (Ref ref, Uri url) => ref.watch(linkOnlineProvider).resolve(url),
      retry: (int count, Object error) => null,
    );

/// What Safe Browsing says about an address, asked only while it is on.
final FutureProviderFamily<SafeBrowsingVerdict, Uri> safeBrowsingProvider =
    FutureProvider.autoDispose.family<SafeBrowsingVerdict, Uri>(
      (Ref ref, Uri url) => ref.watch(linkOnlineProvider).safeBrowsing(url),
      retry: (int count, Object error) => null,
    );

/// An online check of a link in the link's check panel: off, it shows
/// what it would send and a Check button that asks once; on, its answer.
class LiveLinkRow extends ConsumerWidget {
  const LiveLinkRow(this.off, this.check, this.url, {super.key});

  /// The row as shown while the check is off.
  final ResultCheckRow off;
  final LiveLinkCheck check;
  final Uri url;

  OnlineFeature get _feature => switch (check) {
    LiveLinkCheck.unshorten => OnlineFeature.shortLinks,
    LiveLinkCheck.safeBrowsing => OnlineFeature.safeBrowsing,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final LinkOnline online = ref.watch(linkOnlineProvider);
    if (check == LiveLinkCheck.safeBrowsing && !online.canCheckSafeBrowsing) {
      return ResultCheckRowView(_row(detail: l10n.linkOnlineSafeNoKey));
    }
    if (!ref.watch(onlineFeaturesProvider).allows(_feature)) {
      return ResultCheckRowView(
        off,
        action: ZxButton(
          label: l10n.linkOnlineCheck,
          onPressed: () => unawaited(_turnOn(context, ref)),
        ),
      );
    }
    final AsyncValue<Object> answer = switch (check) {
      LiveLinkCheck.unshorten => ref.watch(unshortenProvider(url)),
      LiveLinkCheck.safeBrowsing => ref.watch(safeBrowsingProvider(url)),
    };
    return switch (answer) {
      AsyncData<Object>(:final Object value) => ResultCheckRowView(
        _answered(l10n, value),
      ),
      AsyncError<Object>() => ResultCheckRowView(
        _row(detail: l10n.linkOnlineUnreachable),
        action: ZxButton(
          label: l10n.factsRetry,
          onPressed: () => ref.invalidate(
            check == LiveLinkCheck.unshorten
                ? unshortenProvider(url)
                : safeBrowsingProvider(url),
          ),
        ),
      ),
      _ => ResultCheckRowView(_row(detail: l10n.linkOnlineAsking)),
    };
  }

  ResultCheckRow _row({
    String? title,
    String? detail,
    ResultTone tone = ResultTone.off,
    ScannerIconData icon = ZxIcons.globe,
  }) => ResultCheckRow(
    tone: tone,
    icon: icon,
    title: title ?? off.title,
    detail: detail,
    online: true,
  );

  ResultCheckRow _answered(AppLocalizations l10n, Object value) {
    if (value case (url: final Uri to, hops: final int hops)) {
      if (hops == 0) {
        return _row(
          tone: ResultTone.ok,
          icon: ZxIcons.check,
          detail: l10n.linkOnlineNotShort,
        );
      }
      final LinkCheck target = LinkCheck.of(to);
      final bool bad = target.verdict == LinkVerdict.deceptive;
      return _row(
        tone: bad
            ? ResultTone.bad
            : target.secure
            ? ResultTone.ok
            : ResultTone.warn,
        icon: bad ? ZxIcons.xcircle : ZxIcons.link,
        title: l10n.linkOnlineLeadsTo(target.host),
        detail: to.toString(),
      );
    }
    if (value case (threats: final List<String> threats)) {
      if (threats.isEmpty) {
        return _row(
          tone: ResultTone.ok,
          icon: ZxIcons.shield,
          detail: l10n.linkOnlineSafeClean,
        );
      }
      return _row(
        tone: ResultTone.bad,
        icon: ZxIcons.xcircle,
        title: l10n.linkOnlineSafeListed,
        detail: <String>{
          for (final String t in threats)
            switch (t) {
              'MALWARE' => l10n.linkOnlineMalware,
              'SOCIAL_ENGINEERING' => l10n.linkOnlinePhishing,
              'UNWANTED_SOFTWARE' => l10n.linkOnlineUnwanted,
              _ => l10n.linkOnlineHarmful,
            },
        }.join(', '),
      );
    }
    return off;
  }

  /// Asks once what the check sends; Turn on turns it on for every link.
  Future<void> _turnOn(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = context.l10n;
    final String host = LinkCheck.of(url).asciiHost;
    // Read now: the row may be built again while the dialog is open.
    final OnlineFeaturesNotifier features = ref.read(
      onlineFeaturesProvider.notifier,
    );
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => switch (check) {
        LiveLinkCheck.unshorten => OnlineAskDialog(
          title: l10n.linkOnlineAskUnshortenTitle,
          body: l10n.linkOnlineAskUnshortenBody(host),
        ),
        LiveLinkCheck.safeBrowsing => OnlineAskDialog(
          title: l10n.linkOnlineAskSafeTitle,
          body: l10n.linkOnlineAskSafeBody,
        ),
      },
    );
    if (yes ?? false) {
      features.set(_feature, on: true);
    }
  }
}
