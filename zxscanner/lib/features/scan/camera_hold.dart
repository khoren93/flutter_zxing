import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/shell.dart';
import '../../data/settings.dart';
import '../../ui/buttons.dart';
import '../../ui/glass.dart';
import '../../ui/icons.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../import/import_start.dart';
import '../import/sources_sheet.dart';

/// Whether Scan keeps the camera closed until the user starts it: Not now
/// on onboarding's camera step. Kept between launches, so the system's
/// camera prompt never comes before the user asks for the camera.
final NotifierProvider<CameraHoldNotifier, bool> cameraHeldProvider =
    NotifierProvider<CameraHoldNotifier, bool>(CameraHoldNotifier.new);

/// Holds whether the camera waits for the user.
class CameraHoldNotifier extends StoredNotifier<bool> {
  CameraHoldNotifier() : super('cameraHeld', false);

  @override
  bool decode(Object json) => json as bool;

  @override
  Object encode(bool value) => value;

  /// The camera stays closed until [release].
  void hold() => save(true);

  /// The user asked for the camera: Scan opens it now and on every launch.
  void release() => save(false);
}

/// Scan before the camera is started (board ZxsScanAccess, "ask"): what the
/// camera is for, a button that opens it (the system then asks for access),
/// and photos, files and the clipboard meanwhile.
class CameraHeld extends ConsumerStatefulWidget {
  const CameraHeld({super.key});

  @override
  ConsumerState<CameraHeld> createState() => _CameraHeldState();
}

class _CameraHeldState extends ConsumerState<CameraHeld> {
  @override
  void initState() {
    super.initState();
    // Not now on onboarding's camera step: photos and files at once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(sourcesRequestedProvider.notifier).take()) {
        unawaited(showImportSources(context, ref));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ZxTheme outer = ZxTheme.of(context);
    return Theme(
      data: buildTheme(
        brightness: Brightness.dark,
        highContrast: outer.highContrast,
        accent: outer.accent,
        latin: usesLatinScript(Localizations.localeOf(context)),
      ),
      child: Builder(builder: _page),
    );
  }

  Widget _page(BuildContext context) {
    final EdgeInsets safe = MediaQuery.viewPaddingOf(context);
    return ColoredBox(
      color: cameraColor,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) =>
                  SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      20 + safe.left,
                      76 + safe.top,
                      20 + safe.right,
                      space5 + safe.bottom,
                    ),
                    child: ConstrainedBox(
                      // Centred in the space above the tab bar; scrolls
                      // with large text.
                      constraints: BoxConstraints(
                        minHeight: math.max(
                          0,
                          box.maxHeight - 76 - safe.top - space5 - safe.bottom,
                        ),
                      ),
                      child: Center(
                        child: BackdropGroup(child: _card(context)),
                      ),
                    ),
                  ),
            ),
          ),
          if (!isWideLayout(context))
            Positioned(
              left: safe.left + 20,
              top: safe.top + 12,
              child: const SettingsButton(overCamera: true),
            ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Semantics(
        container: true,
        label: l10n.scanCameraRegion,
        child: ZxGlass(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: c.lockSoft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: ScannerIcon(
                    ZxIcons.camera,
                    size: 32,
                    color: c.lockInk,
                  ),
                ),
                const SizedBox(height: space4),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.scanCameraAskTitle,
                    textAlign: TextAlign.center,
                    style: zx.text.title.copyWith(color: c.ink),
                  ),
                ),
                const SizedBox(height: space2),
                Text(
                  l10n.scanCameraAskBody,
                  textAlign: TextAlign.center,
                  style: zx.text.body.copyWith(color: c.inkMuted),
                ),
                const SizedBox(height: space4),
                ZxButton(
                  label: l10n.scanCameraAllow,
                  kind: ZxButtonKind.primary,
                  large: true,
                  expand: true,
                  onPressed: ref.read(cameraHeldProvider.notifier).release,
                ),
                const SizedBox(height: space4),
                Text(
                  l10n.scanOrReadFrom,
                  textAlign: TextAlign.center,
                  style: zx.text.caption.copyWith(color: c.inkMuted),
                ),
                const SizedBox(height: space2),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: space2,
                  runSpacing: space2,
                  children: <Widget>[
                    ZxButton(
                      label: l10n.scanPhotoOrFile,
                      icon: ZxIcons.photo,
                      onPressed: () =>
                          unawaited(showImportSources(context, ref)),
                    ),
                    ZxButton(
                      label: l10n.importClipboard,
                      icon: ZxIcons.paste,
                      onPressed: () => unawaited(pasteImport(context, ref)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
