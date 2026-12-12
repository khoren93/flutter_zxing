import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../data/history.dart';
import '../../data/online_facts.dart';
import '../../data/providers.dart';
import '../../platform/device_lock.dart';
import '../../platform/switcher_cover.dart';
import '../../ui/buttons.dart';
import '../../ui/dropdown.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../history/history_lock.dart';
import '../import/import_start.dart';
import 'access.dart';
import 'lock.dart';
import 'place.dart';
import 'privacy.dart';
import 'settings_page.dart';
import 'settings_scaffold.dart';
import 'sync.dart';

/// Settings › Privacy and lock (board ZxsSettingsPrivacy): the History
/// lock, the app's access to the camera, photos and location, what History
/// keeps, and Clear History.
class PrivacyPage extends ConsumerWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final PrivacySettings privacy = ref.watch(privacyProvider);
    final bool synced = ref.watch(
      syncProvider.select((SyncSettings s) => s.on),
    );
    return SettingsScaffold(
      title: l10n.settingsPrivacy,
      children: <Widget>[
        ZxSectionLabel(l10n.lockSection),
        const LockGroup(),
        const AccessSection(),
        ZxSectionLabel(l10n.settingsPrivacyKeeps),
        ZxGroup(
          children: <Widget>[
            ZxRow(
              leading: const ZxIconTile(ZxIcons.history),
              title: l10n.settingsKeep,
              detail: synced
                  ? l10n.settingsKeepSynced
                  : l10n.settingsKeepDetail,
              trailing: ZxDropdown<Retention>(
                inline: true,
                semanticLabel: l10n.settingsKeep,
                value: privacy.keep,
                items: <ZxDropdownItem<Retention>>[
                  for (final Retention r in Retention.values)
                    ZxDropdownItem<Retention>(r, retentionLabel(l10n, r)),
                ],
                onChanged: synced
                    ? null
                    : (Retention r) =>
                          unawaited(_keep(context, ref, privacy.keep, r)),
              ),
            ),
            SettingsSwitchRow(
              icon: ZxIcons.image,
              title: l10n.settingsImages,
              detail: l10n.settingsImagesDetail,
              value: privacy.images,
              onChanged: (bool on) => unawaited(_images(context, ref, on)),
            ),
            SettingsSwitchRow(
              icon: ZxIcons.pin,
              title: l10n.settingsPlace,
              detail: l10n.settingsPlaceDetail,
              value: privacy.place,
              onChanged: (bool on) => unawaited(turnPlace(context, ref, on)),
            ),
          ],
        ),
        const SizedBox(height: space1),
        ZxButton(
          label: l10n.settingsClear,
          icon: ZxIcons.trash,
          kind: ZxButtonKind.danger,
          large: true,
          expand: true,
          onPressed: () => unawaited(_clear(context, ref)),
        ),
        SettingsNote(
          icon: ZxIcons.shield,
          child: Text(l10n.settingsPrivacyNote),
        ),
      ],
    );
  }

  /// Asks first, then clears History.
  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => const ClearHistoryDialog(),
    );
    if (sure != true || !context.mounted) {
      return;
    }
    // Read now: the page may be gone once the owner is recognised.
    final HistoryRepository history = ref.read(historyProvider);
    final OnlineFactsRepository facts = ref.read(onlineFactsProvider);
    // A locked History is not emptied by whoever holds the phone.
    if (!await unlockedByOwner(context, ref)) {
      return;
    }
    await history.clear();
    // The answers kept by number tell what was scanned too.
    await facts.clear();
    if (context.mounted) {
      showNotice(context, context.l10n.settingsCleared);
    }
  }
}

/// Keeps History for [to]; a shorter time deletes codes, so a locked
/// History asks its owner first.
Future<void> _keep(
  BuildContext context,
  WidgetRef ref,
  Retention from,
  Retention to,
) async {
  final Duration? was = from.age;
  final Duration? next = to.age;
  final bool shorter = next != null && (was == null || next < was);
  final PrivacyNotifier privacy = ref.read(privacyProvider.notifier);
  if (shorter && !await unlockedByOwner(context, ref)) {
    return;
  }
  await privacy.setKeep(to);
}

/// Keeps pictures of the codes or not. Off deletes the pictures kept, so a
/// locked History asks its owner first.
Future<void> _images(BuildContext context, WidgetRef ref, bool on) async {
  final PrivacyNotifier privacy = ref.read(privacyProvider.notifier);
  if (!on && !await unlockedByOwner(context, ref)) {
    return;
  }
  await privacy.setImages(on);
}

/// Whether History may be changed now: it is not locked, or its owner has
/// just unlocked it. Says why when the device refused.
Future<bool> unlockedByOwner(
  BuildContext context,
  WidgetRef ref, {
  bool always = false,
}) async {
  if (!always && !ref.read(historyLockedProvider)) {
    return true;
  }
  final UnlockResult result = await ref
      .read(lockSessionProvider.notifier)
      .unlock(unlockTexts(context.l10n));
  if (result == UnlockResult.unlocked) {
    return true;
  }
  if (context.mounted &&
      (result == UnlockResult.failed || result == UnlockResult.lockedOut)) {
    showNotice(
      context,
      result == UnlockResult.failed
          ? context.l10n.lockFailed
          : context.l10n.lockLockedOut,
    );
  }
  return false;
}

/// Asks before History is cleared; pops `true` to clear.
class ClearHistoryDialog extends StatelessWidget {
  const ClearHistoryDialog({super.key});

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
                  l10n.settingsClearTitle,
                  style: zx.text.heading.copyWith(color: c.ink),
                ),
              ),
              const SizedBox(height: space2),
              Text(
                l10n.settingsClearBody,
                style: zx.text.body.copyWith(color: c.inkMuted),
              ),
              const SizedBox(height: space5),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: space2,
                runSpacing: space2,
                children: <Widget>[
                  ZxButton(
                    label: l10n.settingsCancel,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  ZxButton(
                    label: l10n.settingsClearConfirm,
                    icon: ZxIcons.trash,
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

/// The History lock: on or off, and how long the app may be away before it
/// locks again. Where the device cannot check its owner, the switch is off
/// and says why.
class LockGroup extends ConsumerWidget {
  const LockGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final LockSettings lock = ref.watch(lockSettingsProvider);
    final AsyncValue<LockMethod?> asked = ref.watch(lockMethodProvider);
    final LockMethod? method = asked.value;
    final bool available = method != null;
    final String detail = switch (method) {
      null when !ref.watch(deviceLockProvider).supported =>
        l10n.lockUnavailableSystem,
      null when asked.hasValue => l10n.lockUnavailableDevice,
      null => l10n.lockDetailPasscode,
      LockMethod.faceId => l10n.lockDetailFaceId,
      LockMethod.touchId => l10n.lockDetailTouchId,
      LockMethod.fingerprint => l10n.lockDetailFingerprint,
      LockMethod.face => l10n.lockDetailFace,
      LockMethod.biometrics => l10n.lockDetailBiometrics,
      LockMethod.windowsHello => l10n.lockDetailHello,
      LockMethod.passcode => l10n.lockDetailPasscode,
    };
    return ZxGroup(
      children: <Widget>[
        SettingsSwitchRow(
          icon: lockIcon(method),
          title: l10n.lockHistory,
          detail: detail,
          value: available && lock.on,
          onChanged: available
              ? (bool on) => unawaited(_turn(context, ref, on))
              : null,
        ),
        if (available && lock.on)
          ZxRow(
            leading: const ZxIconTile(ZxIcons.history),
            title: l10n.lockAfter,
            trailing: ZxDropdown<LockAfter>(
              inline: true,
              semanticLabel: l10n.lockAfter,
              value: lock.after,
              items: <ZxDropdownItem<LockAfter>>[
                for (final LockAfter a in LockAfter.values)
                  ZxDropdownItem<LockAfter>(a, lockAfterLabel(l10n, a)),
              ],
              onChanged: ref.read(lockSettingsProvider.notifier).setAfter,
            ),
          ),
        if (available && lock.on && ref.watch(switcherCoverProvider).supported)
          SettingsSwitchRow(
            icon: ZxIcons.eyeOff,
            title: l10n.lockHideInSwitcher,
            detail: l10n.lockHideInSwitcherDetail,
            value: lock.hideInSwitcher,
            onChanged: ref
                .read(lockSettingsProvider.notifier)
                .setHideInSwitcher,
          ),
      ],
    );
  }

  /// Turns the lock on or off once the owner is recognised: turning it on
  /// shows the lock works; turning it off while History is locked would
  /// open History without it.
  Future<void> _turn(BuildContext context, WidgetRef ref, bool on) async {
    // Turning it on shows the lock works; turning it off needs the owner.
    final LockSettingsNotifier lock = ref.read(lockSettingsProvider.notifier);
    if (!await unlockedByOwner(context, ref, always: on)) {
      return;
    }
    lock.setOn(on);
  }
}

/// How long the app may be away, in words.
String lockAfterLabel(AppLocalizations l10n, LockAfter after) =>
    switch (after) {
      LockAfter.immediately => l10n.lockAfterImmediately,
      LockAfter.hour => l10n.lockAfterHour,
      _ => l10n.lockAfterMinutes(after.away.inMinutes),
    };
