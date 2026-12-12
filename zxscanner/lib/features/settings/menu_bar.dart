import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../data/settings.dart';
import '../../platform/login_item.dart';
import '../../ui/controls.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import 'settings_scaffold.dart' show ExternalMark;

/// Icon in the menu bar (the tray on Windows and Linux): on until the user
/// turns it off. On, closing the window keeps the app running there with
/// its keys; off, the icon goes and closing the window quits.
final NotifierProvider<MenuBarIconNotifier, bool> menuBarIconProvider =
    NotifierProvider<MenuBarIconNotifier, bool>(MenuBarIconNotifier.new);

/// Holds whether the menu bar or tray icon is on.
class MenuBarIconNotifier extends StoredNotifier<bool> {
  MenuBarIconNotifier() : super('menuBarIcon', true);

  @override
  bool decode(Object json) => json as bool;

  @override
  Object encode(bool value) => value;

  void setOn({required bool on}) => save(on);
}

/// Open at login, as the system has it: `null` where it cannot start the
/// app at login. The system keeps it, not the app's settings, so that a
/// change in System Settings shows here.
final AsyncNotifierProvider<OpenAtLoginNotifier, LoginItemState?>
openAtLoginProvider =
    AsyncNotifierProvider<OpenAtLoginNotifier, LoginItemState?>(
      OpenAtLoginNotifier.new,
    );

/// Reads and changes Open at login.
class OpenAtLoginNotifier extends AsyncNotifier<LoginItemState?> {
  @override
  Future<LoginItemState?> build() => ref.read(loginItemProvider).state();

  /// Turns it on or off and shows where it stands then.
  Future<void> setOn({required bool on}) async {
    state = AsyncData<LoginItemState?>(
      on ? LoginItemState.on : LoginItemState.off,
    );
    try {
      final LoginItemState now = await ref.read(loginItemProvider).set(on: on);
      state = AsyncData<LoginItemState?>(now);
    } on Object {
      // Not changed: read again what the system has.
      ref.invalidateSelf();
    }
  }
}

/// The menu bar section of desktop Settings (board ZxsSettingsDesktop):
/// the icon and Open at login. Only where the app has a menu bar item or
/// a tray icon: macOS, Windows, Linux.
class MenuBarGroup extends ConsumerWidget {
  const MenuBarGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final bool mac = defaultTargetPlatform == TargetPlatform.macOS;
    final bool icon = ref.watch(menuBarIconProvider);
    final LoginItemState? login = ref.watch(openAtLoginProvider).value;
    final String iconTitle = mac
        ? l10n.settingsMenuBarIcon
        : l10n.settingsTrayIcon;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ZxSectionLabel(mac ? l10n.settingsMenuBar : l10n.settingsTray),
        ZxGroup(
          children: <Widget>[
            ZxRow(
              leading: const ZxIconTile(ZxIcons.menubar),
              title: iconTitle,
              detail: l10n.settingsMenuBarIconDetail,
              trailing: ZxSwitch(
                value: icon,
                semanticLabel: iconTitle,
                onChanged: (bool on) =>
                    ref.read(menuBarIconProvider.notifier).setOn(on: on),
              ),
            ),
            if (login != null) _LoginRow(state: login, icon: icon, mac: mac),
          ],
        ),
      ],
    );
  }
}

class _LoginRow extends ConsumerWidget {
  const _LoginRow({required this.state, required this.icon, required this.mac});

  final LoginItemState state;
  final bool icon;
  final bool mac;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final String title = l10n.settingsOpenAtLogin;
    void openSettings() =>
        unawaited(ref.read(loginItemProvider).openSystemSettings());
    if (state == LoginItemState.bySystem) {
      return ZxRow(
        leading: const ZxIconTile(ZxIcons.power),
        title: title,
        detail: l10n.settingsOpenAtLoginSystem,
        trailing: const ExternalMark(),
        onTap: openSettings,
      );
    }
    return ZxRow(
      leading: const ZxIconTile(ZxIcons.power),
      title: title,
      detail: switch (state) {
        LoginItemState.needsApproval => l10n.settingsOpenAtLoginApproval,
        _ when !icon => l10n.settingsOpenAtLoginWindow,
        _ when mac => l10n.settingsOpenAtLoginMenuBar,
        _ => l10n.settingsOpenAtLoginTray,
      },
      onTap: state == LoginItemState.needsApproval ? openSettings : null,
      trailing: ZxSwitch(
        value: state != LoginItemState.off,
        semanticLabel: title,
        onChanged: (bool on) =>
            unawaited(ref.read(openAtLoginProvider.notifier).setOn(on: on)),
      ),
    );
  }
}
