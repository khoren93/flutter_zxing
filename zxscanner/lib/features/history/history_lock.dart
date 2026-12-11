import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIconData;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../platform/device_lock.dart';
import '../../ui/buttons.dart';
import '../../ui/icons.dart';
import '../../ui/mark.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../settings/lock.dart';

/// Shows [child], a page of History, only while History is unlocked; the
/// lock screen (board ZxsHistoryLock) in its place otherwise. Pages opened
/// from History pass `fromHistory` on ([HistoryLockGate.covers]), so they
/// lock with it.
class HistoryLockGate extends ConsumerWidget {
  const HistoryLockGate({required this.child, this.page = false, super.key});

  final Widget child;

  /// A page of its own over the sections: the lock screen has a back
  /// button.
  final bool page;

  /// Whether [context] is in a page of History.
  static bool covers(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_InHistory>() != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _InHistory(
    child: ref.watch(historyLockedProvider) ? LockScreen(page: page) : child,
  );
}

class _InHistory extends InheritedWidget {
  const _InHistory({required super.child});

  @override
  bool updateShouldNotify(_InHistory oldWidget) => false;
}

/// History is locked: the app's mark, why, and the button that asks for
/// Face ID, Touch ID, a fingerprint, Windows Hello or the passcode. The
/// system's prompt opens by itself each time the screen comes into view.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({this.page = false, super.key});

  /// A page of its own: a back button at the top.
  final bool page;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // In view: the open section, not under another page.
    final bool shown = TickerMode.valuesOf(context).enabled;
    if (shown && !_shown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final AppLifecycleState? app = WidgetsBinding.instance.lifecycleState;
        if (mounted &&
            (app == null || app == AppLifecycleState.resumed) &&
            TickerMode.valuesOf(context).enabled) {
          unawaited(_unlock());
        }
      });
    }
    _shown = shown;
  }

  Future<void> _unlock() =>
      ref.read(lockSessionProvider.notifier).unlock(unlockTexts(context.l10n));

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final LockMethod? method = ref.watch(lockMethodProvider).value;
    final LockSessionState session = ref.watch(lockSessionProvider);
    final String? problem = switch (session.last) {
      UnlockResult.failed => l10n.lockFailed,
      UnlockResult.lockedOut => l10n.lockLockedOut,
      _ => null,
    };
    final bool biometric = switch (method) {
      LockMethod.faceId ||
      LockMethod.touchId ||
      LockMethod.fingerprint ||
      LockMethod.face ||
      LockMethod.biometrics => true,
      _ => false,
    };
    final Widget body = Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          32,
          space5,
          32,
          MediaQuery.paddingOf(context).bottom + space5,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const ZxMark(size: 72),
              const SizedBox(height: space5),
              Semantics(
                header: true,
                child: Text(
                  l10n.lockTitle,
                  textAlign: TextAlign.center,
                  style: zx.text.title.copyWith(color: c.ink),
                ),
              ),
              const SizedBox(height: space2),
              Text(
                l10n.lockBody,
                textAlign: TextAlign.center,
                style: zx.text.body.copyWith(color: c.inkMuted),
              ),
              if (problem != null) ...<Widget>[
                const SizedBox(height: space3),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    problem,
                    textAlign: TextAlign.center,
                    style: zx.text.bodyStrong.copyWith(color: c.danger),
                  ),
                ),
              ],
              const SizedBox(height: space5),
              ZxButton(
                label: unlockLabel(l10n, method),
                icon: lockIcon(method),
                kind: ZxButtonKind.primary,
                large: true,
                expand: true,
                onPressed: session.unlocking
                    ? null
                    : () => unawaited(_unlock()),
              ),
              if (biometric) ...<Widget>[
                const SizedBox(height: space2),
                ZxButton(
                  label: defaultTargetPlatform == TargetPlatform.macOS
                      ? l10n.lockUsePassword
                      : l10n.lockUsePasscode,
                  kind: ZxButtonKind.text,
                  expand: true,
                  onPressed: session.unlocking
                      ? null
                      : () => unawaited(_unlock()),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: c.surface,
      body: SafeArea(
        bottom: false,
        child: widget.page && GoRouter.of(context).canPop()
            ? Stack(
                children: <Widget>[
                  Positioned.fill(child: body),
                  Positioned(
                    left: 20,
                    top: 14,
                    child: ZxIconButton(
                      icon: ZxIcons.back,
                      tooltip: l10n.back,
                      onPressed: () => context.pop(),
                    ),
                  ),
                ],
              )
            : body,
      ),
    );
  }
}

/// The texts of the system's prompt.
UnlockTexts unlockTexts(AppLocalizations l10n) =>
    UnlockTexts(reason: l10n.lockReason, title: l10n.lockPromptTitle);

/// The unlock button's label for [method].
String unlockLabel(AppLocalizations l10n, LockMethod? method) =>
    switch (method) {
      LockMethod.faceId => l10n.lockWithFaceId,
      LockMethod.touchId => l10n.lockWithTouchId,
      LockMethod.fingerprint => l10n.lockWithFingerprint,
      LockMethod.face => l10n.lockWithFace,
      LockMethod.windowsHello => l10n.lockWithHello,
      LockMethod.biometrics || LockMethod.passcode || null => l10n.lockUnlock,
    };

/// The icon of [method].
ScannerIconData lockIcon(LockMethod? method) => switch (method) {
  LockMethod.faceId || LockMethod.face => ZxIcons.faceid,
  LockMethod.touchId ||
  LockMethod.fingerprint ||
  LockMethod.biometrics => ZxIcons.fingerprint,
  LockMethod.windowsHello || LockMethod.passcode || null => ZxIcons.lock,
};
