import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/routes.dart';
import '../../app/shell.dart';
import '../../platform/capabilities.dart';
import '../../platform/scanners.dart';
import '../../ui/buttons.dart';
import '../../ui/icons.dart';
import '../../ui/page.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'scanner_look.dart';

/// The camera on phones and tablets (the library's scanner as it is,
/// ZS-Р12); drop, paste, files, screen area and the webcam on desktops and
/// the web.
class ScanPage extends ConsumerWidget {
  const ScanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Capabilities capabilities = ref.watch(capabilitiesProvider);
    if (capabilities.startsOnCamera) {
      return const CameraScan();
    }
    final ZxTheme zx = ZxTheme.of(context);
    return ZxPage(
      title: context.l10n.sectionScan,
      actions: sectionActions(context),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(space5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                capabilities.canScanScreenArea
                    ? context.l10n.scanDesktopHint
                    : context.l10n.scanDesktopHintNoScreen,
                textAlign: TextAlign.center,
                style: zx.text.body.copyWith(color: zx.colors.inkMuted),
              ),
              const SizedBox(height: space4),
              ZxButton(
                label: context.l10n.scanWithWebcam,
                icon: ZxIcons.webcam,
                kind: ZxButtonKind.primary,
                onPressed: () => context.push(webcamPath),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The library's scanner filling the Scan section: the torch at the top
/// right, photo, zoom and camera switch at the bottom, the app's Settings
/// at the top left where a pushed scanner has its close button.
///
/// The camera stops while another section or a page over this one shows
/// (the section is then hidden: `BarcodeScanner.pauseWhenHidden`).
class CameraScan extends ConsumerWidget {
  const CameraScan({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Capabilities capabilities = ref.watch(capabilitiesProvider);
    final bool settingsHere = !isWideLayout(context);
    return ColoredBox(
      color: cameraColor,
      child: ref
          .watch(scannersProvider)
          .scanner(
            template: ScannerTemplate.minimal(
              theme: appScannerTheme(context),
              closeButton: false,
              onOpenSettings: capabilities.canOpenCameraSettings
                  ? capabilities.openCameraSettings
                  : null,
            ),
            foregroundBuilder: settingsHere
                ? (BuildContext context, ScannerLayout layout) {
                    final EdgeInsets safe = MediaQuery.viewPaddingOf(context);
                    return Positioned(
                      left: safe.left + 20,
                      top: safe.top + 12,
                      child: const SettingsButton(overCamera: true),
                    );
                  }
                : null,
          ),
    );
  }
}
