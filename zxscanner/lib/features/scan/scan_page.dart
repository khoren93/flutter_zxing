import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/shell.dart';
import '../../platform/capabilities.dart';
import '../../ui/page.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';

/// The camera on phones and tablets (the library's scanner as it is,
/// ZS-Р12); drop, paste, files, screen area and the webcam on desktops and
/// the web. Built in C1.
class ScanPage extends ConsumerWidget {
  const ScanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Capabilities capabilities = ref.watch(capabilitiesProvider);
    final ZxTheme zx = ZxTheme.of(context);
    if (capabilities.startsOnCamera) {
      return ColoredBox(
        color: cameraColor,
        child: SafeArea(
          child: Stack(
            children: <Widget>[
              Positioned(
                top: 8,
                right: 16,
                child: Row(children: sectionActions(context, overCamera: true)),
              ),
              Center(
                child: Text(
                  context.l10n.scanCamera,
                  style: zx.text.hint.copyWith(color: const Color(0xE0FFFFFF)),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return ZxPage(
      title: context.l10n.sectionScan,
      actions: sectionActions(context),
      child: Center(
        child: Text(
          capabilities.canScanScreenArea
              ? context.l10n.scanDesktopHint
              : context.l10n.scanDesktopHintNoScreen,
          style: zx.text.body.copyWith(color: zx.colors.inkMuted),
        ),
      ),
    );
  }
}
