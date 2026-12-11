import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerLocalizations;
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../platform/location.dart';
import '../import/import_start.dart' show showNotice;
import '../result/online_facts_panel.dart' show OnlineAskDialog;
import 'privacy.dart';

/// Turns Save the place on or off. On asks for the location while the app
/// is in use first, and stays off when it is refused, saying why.
Future<void> turnPlace(BuildContext context, WidgetRef ref, bool on) async {
  final PrivacyNotifier privacy = ref.read(privacyProvider.notifier);
  if (!on) {
    privacy.setPlace(false);
    return;
  }
  final LocationAccess access = await ref.read(locationProvider).ask();
  if (access == LocationAccess.allowed) {
    privacy.setPlace(true);
    return;
  }
  if (context.mounted) {
    await explainNoPlace(context, ref, access);
  }
}

/// Says why the place cannot be known, with the way to the system's
/// settings where they can put it right.
Future<void> explainNoPlace(
  BuildContext context,
  WidgetRef ref,
  LocationAccess access,
) async {
  final AppLocalizations l10n = context.l10n;
  final Location location = ref.read(locationProvider);
  if (access == LocationAccess.unavailable) {
    showNotice(context, l10n.placeUnavailable);
    return;
  }
  final bool serviceOff = access == LocationAccess.serviceOff;
  final String title = serviceOff
      ? l10n.placeServiceOffTitle
      : l10n.placeDeniedTitle;
  final String body = serviceOff
      ? l10n.placeServiceOffBody
      : l10n.placeDeniedBody;
  if (!location.canOpenSettings) {
    showNotice(context, body);
    return;
  }
  final bool? open = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => OnlineAskDialog(
      title: title,
      body: body,
      confirm: ScannerLocalizations.of(context).openSettings,
    ),
  );
  if (open ?? false) {
    await location.openSettings(access);
  }
}

/// Says that Save the place went off after a scan because the location is
/// no longer allowed, with a button to the system's settings.
void showPlaceTurnedOff(
  BuildContext context,
  WidgetRef ref,
  LocationAccess access,
) {
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  final Location location = ref.read(locationProvider);
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(context.l10n.placeTurnedOff),
        behavior: SnackBarBehavior.floating,
        action: location.canOpenSettings
            ? SnackBarAction(
                label: ScannerLocalizations.of(context).openSettings,
                onPressed: () => unawaited(location.openSettings(access)),
              )
            : null,
      ),
    );
}
