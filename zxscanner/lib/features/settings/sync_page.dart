import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../data/sync/sync_engine.dart';
import '../../data/sync/sync_format.dart';
import '../../platform/sync/sync_services.dart';
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../result/result_view.dart';
import 'settings_scaffold.dart';
import 'sync.dart';

/// Settings › Sync (board ZxsHistorySync): while off, what goes where and
/// the choice of place; while on, the last sync, the account, the devices.
class SyncPage extends ConsumerWidget {
  const SyncPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SyncSettings sync = ref.watch(syncProvider);
    return SettingsScaffold(
      title: context.l10n.settingsSync,
      children: sync.on ? _on(context, ref, sync) : _off(context, ref, sync),
    );
  }

  List<Widget> _off(BuildContext context, WidgetRef ref, SyncSettings sync) {
    final AppLocalizations l10n = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final SyncServices services = ref.watch(syncServicesProvider);
    final SyncNotifier notifier = ref.read(syncProvider.notifier);
    final SyncPlace place = ref.watch(syncPlaceProvider);
    final bool choice = services.places.length > 1;
    final bool ready = services.isSetUp(place);
    return <Widget>[
      ZxCard(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: zx.colors.lockSoft,
                borderRadius: BorderRadius.circular(18),
              ),
              child: ScannerIcon(
                ZxIcons.cloud,
                size: 28,
                color: zx.colors.lockInk,
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              header: true,
              child: Text(
                l10n.syncHeadline,
                textAlign: TextAlign.center,
                style: zx.text.heading.copyWith(color: zx.colors.ink),
              ),
            ),
            const SizedBox(height: space2),
            Text(
              l10n.syncIntro,
              textAlign: TextAlign.center,
              style: zx.text.body.copyWith(color: zx.colors.inkMuted),
            ),
          ],
        ),
      ),
      ZxSectionLabel(l10n.syncWhere),
      ZxGroup(
        children: <Widget>[
          for (final SyncPlace p in services.places)
            ZxRow(
              leading: choice
                  ? ZxRadio(value: p == place)
                  : const ZxIconTile(ZxIcons.cloud),
              title: placeName(l10n, p),
              detail: services.isSetUp(p)
                  ? placeDetail(l10n, p)
                  : l10n.syncNotSetUp,
              onTap: choice ? () => notifier.choose(p) : null,
            ),
        ],
      ),
      SettingsNote(
        icon: ZxIcons.shield,
        child: Text(
          place == SyncPlace.iCloud ? l10n.syncWhatICloud : l10n.syncWhatDrive,
        ),
      ),
      if (sync.problem case final SyncProblem problem)
        _ProblemLine(problemText(l10n, problem, placeName(l10n, place))),
      const SizedBox(height: space1),
      ZxButton(
        label: l10n.syncTurnOn,
        icon: ZxIcons.cloud,
        kind: ZxButtonKind.primary,
        large: true,
        expand: true,
        onPressed: ready && !sync.running
            ? () => unawaited(notifier.turnOn())
            : null,
      ),
    ];
  }

  List<Widget> _on(BuildContext context, WidgetRef ref, SyncSettings sync) {
    final AppLocalizations l10n = context.l10n;
    final SyncNotifier notifier = ref.read(syncProvider.notifier);
    final SyncPlace place = ref.watch(syncPlaceProvider);
    return <Widget>[
      _StatusCard(sync: sync, place: placeName(l10n, place)),
      if (place == SyncPlace.drive) ...<Widget>[
        ZxSectionLabel(l10n.syncAccount),
        ZxGroup(
          children: <Widget>[
            ZxRow(
              leading: const ZxIconTile(ZxIcons.user),
              title: sync.account ?? l10n.syncGoogleAccount,
              detail: l10n.syncDrive,
              trailing: ZxButton(
                label: l10n.syncSignOut,
                kind: ZxButtonKind.text,
                onPressed: () => unawaited(notifier.signOut()),
              ),
            ),
          ],
        ),
      ],
      if (sync.peers.isNotEmpty) ...<Widget>[
        ZxSectionLabel(l10n.syncDevices),
        ZxGroup(
          children: <Widget>[
            for (final SyncPeer peer in sync.peers)
              ZxRow(
                leading: ZxIconTile(_deviceIcon(peer.platform)),
                title: peer.self
                    ? l10n.syncThisDevice(deviceName(l10n, peer.platform))
                    : deviceName(l10n, peer.platform),
                detail: switch (peer.at) {
                  final DateTime at => syncWhen(context, at),
                  null => null,
                },
              ),
          ],
        ),
      ],
      const SizedBox(height: space1),
      ZxButton(
        label: l10n.syncTurnOff,
        kind: ZxButtonKind.danger,
        large: true,
        expand: true,
        onPressed: notifier.turnOff,
      ),
      SettingsNote(
        icon: ZxIcons.shield,
        child: Text(
          place == SyncPlace.iCloud ? l10n.syncWhatICloud : l10n.syncWhatDrive,
        ),
      ),
    ];
  }
}

/// The last sync, or why it failed, with Sync now.
class _StatusCard extends ConsumerWidget {
  const _StatusCard({required this.sync, required this.place});

  final SyncSettings sync;
  final String place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final SyncProblem? problem = sync.problem;
    final bool bad = problem != null && !sync.running;
    final Color fill = bad ? c.dangerSoft : c.lockSoft;
    final Color ink = bad ? c.danger : c.lockInk;
    final String last = switch (sync.lastSync) {
      final DateTime at => l10n.syncLast(syncWhen(context, at)),
      null => l10n.syncNever,
    };
    final String title = sync.running
        ? l10n.syncRunning
        : bad
        ? problemText(l10n, problem, place)
        : last;
    final String detail = bad ? last : l10n.syncCodesIn(sync.codes ?? 0, place);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(space4),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(radiusLg),
          border: zx.highContrast ? Border.all(color: ink, width: 2) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                ScannerIcon(
                  bad ? ZxIcons.warn : ZxIcons.okcircle,
                  size: 22,
                  color: ink,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: zx.text.bodyStrong.copyWith(
                        fontSize: 17,
                        height: 22 / 17,
                        color: ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: space3),
            Row(
              children: <Widget>[
                ScannerIcon(ZxIcons.cloud, size: 20, color: ink),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    detail,
                    style: zx.text.rowDetail.copyWith(
                      fontSize: 14,
                      height: 20 / 14,
                      color: c.ink,
                    ),
                  ),
                ),
                const SizedBox(width: space2),
                ZxButton(
                  label: switch (problem) {
                    _ when !bad => l10n.syncNow,
                    SyncProblem.signedOut ||
                    SyncProblem.secretStore => l10n.syncSignIn,
                    _ => l10n.syncTryAgain,
                  },
                  kind: ZxButtonKind.text,
                  onPressed: sync.running
                      ? null
                      : problem == SyncProblem.signedOut ||
                            problem == SyncProblem.secretStore
                      ? () =>
                            unawaited(ref.read(syncProvider.notifier).turnOn())
                      : () => unawaited(
                          ref.read(syncProvider.notifier).syncNow(),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A problem under the button that turns sync on.
class _ProblemLine extends StatelessWidget {
  const _ProblemLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(
            child: ScannerIcon(ZxIcons.warn, size: 18, color: zx.colors.danger),
          ),
          const SizedBox(width: space2),
          Expanded(
            child: Text(
              text,
              style: zx.text.rowDetail.copyWith(color: zx.colors.danger),
            ),
          ),
        ],
      ),
    );
  }
}

/// The name of [place].
String placeName(AppLocalizations l10n, SyncPlace place) => switch (place) {
  SyncPlace.iCloud => l10n.syncICloud,
  SyncPlace.drive => l10n.syncDrive,
};

/// Which devices [place] reaches.
String placeDetail(AppLocalizations l10n, SyncPlace place) => switch (place) {
  SyncPlace.iCloud => l10n.syncICloudDetail,
  SyncPlace.drive => l10n.syncDriveDetail,
};

/// Why a sync stopped, in words.
String problemText(AppLocalizations l10n, SyncProblem problem, String place) =>
    switch (problem) {
      SyncProblem.notSetUp => l10n.syncNotSetUp,
      SyncProblem.signedOut => l10n.syncProblemSignedOut,
      SyncProblem.secretStore => l10n.syncProblemSecretStore,
      SyncProblem.offline => l10n.syncProblemOffline(place),
      SyncProblem.full => l10n.syncProblemFull(place),
      SyncProblem.tooNew => l10n.syncProblemTooNew,
      SyncProblem.incomplete => l10n.syncProblemIncomplete,
      SyncProblem.failed => l10n.syncProblemFailed,
    };

/// A device by its kind of system; the names are the systems' own.
String deviceName(AppLocalizations l10n, String platform) => switch (platform) {
  'android' => 'Android',
  'ios' => 'iOS',
  'macos' => 'macOS',
  'windows' => 'Windows',
  'linux' => 'Linux',
  'web' => l10n.syncDeviceWeb,
  _ => platform,
};

ScannerIconData _deviceIcon(String platform) => switch (platform) {
  'android' || 'ios' => ZxIcons.phone,
  'web' => ZxIcons.globe,
  _ => ZxIcons.laptop,
};

/// "just now", "5 minutes ago", then "Today, 14:22" and on.
String syncWhen(BuildContext context, DateTime at, {DateTime? now}) {
  final DateTime today = now ?? DateTime.now();
  final Duration ago = today.difference(at);
  if (ago.inMinutes < 1) {
    return context.l10n.syncJustNow;
  }
  if (ago.inMinutes < 60) {
    return context.l10n.syncMinutesAgo(ago.inMinutes);
  }
  return resultWhen(context, at, now: today);
}
