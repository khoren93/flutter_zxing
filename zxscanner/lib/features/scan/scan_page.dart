import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/routes.dart';
import '../../app/shell.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../data/scanned.dart';
import '../../platform/capabilities.dart';
import '../../platform/scanners.dart';
import '../../platform/system_actions.dart';
import '../../ui/buttons.dart';
import '../../ui/dropdown.dart';
import '../../ui/icons.dart';
import '../../ui/page.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../import/import_start.dart';
import '../import/sources_sheet.dart';
import 'camera_choice.dart';
import 'code_formats.dart';
import 'scan_behaviour.dart';
import 'scan_mode.dart';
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
              Wrap(
                alignment: WrapAlignment.center,
                spacing: space2,
                runSpacing: space2,
                children: <Widget>[
                  ZxButton(
                    label: context.l10n.importOpenFiles,
                    icon: ZxIcons.file,
                    kind: ZxButtonKind.primary,
                    onPressed: () => unawaited(filesImport(context, ref)),
                  ),
                  ZxButton(
                    label: context.l10n.importPaste,
                    icon: ZxIcons.paste,
                    shortcut: _pasteKeys,
                    onPressed: () => unawaited(pasteImport(context, ref)),
                  ),
                  if (capabilities.canScanScreenArea)
                    ZxButton(
                      label: context.l10n.scanScreenArea,
                      icon: ZxIcons.area,
                      shortcut: screenAreaKeys,
                      onPressed: () =>
                          unawaited(screenAreaImport(context, ref)),
                    ),
                  ZxButton(
                    label: context.l10n.scanWithWebcam,
                    icon: ZxIcons.webcam,
                    onPressed: () => context.push(webcamPath),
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

/// The app's key for the screen area: ⇧⌘A on a Mac, Ctrl+Shift+A
/// elsewhere (`AppShell`).
String get screenAreaKeys =>
    defaultTargetPlatform == TargetPlatform.macOS ? '⇧⌘A' : 'Ctrl+Shift+A';

/// ⌘V on Apple systems, Ctrl+V elsewhere.
String get _pasteKeys =>
    defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS
    ? '⌘V'
    : 'Ctrl+V';

/// The library's scanner filling the Scan section: the torch at the top
/// right, photo, zoom and camera switch at the bottom, the app's Settings
/// at the top left where a pushed scanner has its close button, and the
/// mode in a pill at the top.
///
/// The app owns the controller: a new round of the scanner (a saved batch,
/// another mode) starts with an empty list while the camera goes on. The
/// camera stops while another section or a page over this one shows (the
/// section is then hidden: `BarcodeScanner.pauseWhenHidden`).
class CameraScan extends ConsumerStatefulWidget {
  const CameraScan({super.key});

  @override
  ConsumerState<CameraScan> createState() => _CameraScanState();
}

class _CameraScanState extends ConsumerState<CameraScan> {
  // The side of the camera, the kinds of code and the reader options come
  // from the settings.
  late final ScannerController _controller = ScannerController.fromTemplate(
    const ScannerTemplate.minimal().copyWith(
      facing: () => ref.read(cameraChoiceProvider).facing,
    ),
    options: ref.read(readFormatsProvider).cameraOptions,
  )..formats = ref.read(readFormatsProvider).formats;

  /// Bumped for a fresh scanner over the same camera.
  int _round = 0;

  /// A short message under the mode, such as a saved batch.
  String? _notice;
  Timer? _noticeEnd;

  @override
  void initState() {
    super.initState();
    _choice = ref.read(cameraChoiceProvider.notifier);
    _controller.addListener(_onCamera);
    // Not now on onboarding's camera step: photos and files at once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(sourcesRequestedProvider.notifier).take()) {
        unawaited(showImportSources(context, ref));
      }
    });
  }

  @override
  void dispose() {
    _noticeEnd?.cancel();
    _controller
      ..removeListener(_onCamera)
      ..dispose();
    super.dispose();
  }

  // Read once: the controller also reports while this page is going away.
  late final CameraChoiceNotifier _choice;

  /// Keeps the side the camera was switched to for the next launch.
  void _onCamera() => _choice.face(_controller.value.facing);

  ScannerTemplate _template(
    ScanMode mode,
    Capabilities capabilities,
    ScanBehaviour behaviour,
  ) {
    final ScannerTemplate single = ScannerTemplate.minimal(
      theme: appScannerTheme(context),
      closeButton: false,
      check: _taken,
      onOpenSettings: capabilities.canOpenCameraSettings
          ? capabilities.openCameraSettings
          : null,
    );
    return withFeedback(
      switch (mode) {
        ScanMode.single => single,
        // A batch is saved only when it is done.
        ScanMode.batch => single.copyWith(
          mode: ScannerMode.collect,
          check: () => null,
          onDone: () => _saveBatch,
        ),
      },
      behaviour,
      capabilities,
      ref.read(systemActionsProvider),
    );
  }

  /// A code taken in single mode: saved, and copied or opened as the
  /// settings say. The result shows whatever the app does with it.
  ScanVerdict? _taken(Barcode barcode) {
    unawaited(ref.read(scanActionsProvider).taken(barcode, CodeOrigin.camera));
    return null;
  }

  /// Saves the batch to History as a folder of its own, in the order the
  /// codes were read, and starts an empty one.
  Future<void> _saveBatch(List<CollectedBarcode> items) async {
    if (items.isEmpty) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final MaterialLocalizations dates = MaterialLocalizations.of(context);
    final DateTime now = DateTime.now();
    final String when =
        '${dates.formatMediumDate(now)}, '
        '${dates.formatTimeOfDay(TimeOfDay.fromDateTime(now), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}';
    final HistoryRepository history = ref.read(historyProvider);
    final FolderRow folder = await history.addFolder(l10n.batchFolder(when));
    final List<NewCode> codes = <NewCode>[
      for (final CollectedBarcode item in items.reversed)
        if (scannedCode(item.barcode, CodeOrigin.camera, folderId: folder.id)
            case final NewCode code)
          code,
    ];
    await history.addAll(codes);
    if (!mounted) {
      return;
    }
    _noticeEnd?.cancel();
    setState(() {
      _round++;
      _notice = l10n.batchSaved(codes.length);
    });
    _noticeEnd = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _notice = null);
      }
    });
    // The batch opens as one result, as a single code does.
    unawaited(context.push(batchPath(folder.id)));
  }

  @override
  Widget build(BuildContext context) {
    final Capabilities capabilities = ref.watch(capabilitiesProvider);
    final ScanMode mode = ref.watch(scanModeProvider);
    final ScanBehaviour behaviour = ref.watch(scanBehaviourProvider);
    final ScannerTemplate template = _template(mode, capabilities, behaviour);
    final ReadFormats formats = ref.watch(readFormatsProvider);
    // The app owns the controller, so the scanner does not copy these from
    // the template.
    _controller
      ..repeatAfter = behaviour.repeatGap
      ..formats = formats.formats
      ..options = formats.cameraOptions;
    ref.listen(scanModeProvider, (ScanMode? before, ScanMode now) {
      final ScannerTemplate next = _template(now, capabilities, behaviour);
      _controller
        ..detection = next.detection
        ..maxBarcodes = next.maxBarcodes;
      // A batch left unsaved does not come back in the other mode.
      setState(() => _round++);
    });
    final bool settingsHere = !isWideLayout(context);
    final String? notice = _notice;
    return ColoredBox(
      color: cameraColor,
      child: KeyedSubtree(
        key: ValueKey<int>(_round),
        child: ref
            .watch(scannersProvider)
            .scanner(
              controller: _controller,
              template: template,
              // Photos, files and the clipboard (board ZxsScanSources).
              onPickImage: (_) => unawaited(showImportSources(context, ref)),
              foregroundBuilder: (BuildContext context, ScannerLayout layout) {
                final EdgeInsets safe = MediaQuery.viewPaddingOf(context);
                return Positioned.fill(
                  child: Stack(
                    children: <Widget>[
                      if (settingsHere)
                        Positioned(
                          left: safe.left + 20,
                          top: safe.top + 12,
                          child: const SettingsButton(overCamera: true),
                        ),
                      Positioned(
                        left: safe.left + 80,
                        right: safe.right + 80,
                        top: safe.top + 14,
                        child: Center(
                          child: ZxDropdown<ScanMode>(
                            overCamera: true,
                            items: <ZxDropdownItem<ScanMode>>[
                              ZxDropdownItem<ScanMode>(
                                ScanMode.single,
                                context.l10n.scanModeSingle,
                              ),
                              ZxDropdownItem<ScanMode>(
                                ScanMode.batch,
                                context.l10n.scanModeBatch,
                              ),
                            ],
                            value: mode,
                            onChanged: ref
                                .read(scanModeProvider.notifier)
                                .choose,
                            semanticLabel: context.l10n.scanMode,
                          ),
                        ),
                      ),
                      if (notice != null)
                        Positioned(
                          left: safe.left + 20,
                          right: safe.right + 20,
                          top: safe.top + 72,
                          child: Center(
                            child: ScannerHint(
                              notice,
                              icon: ZxIcons.check,
                              liveRegion: true,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
      ),
    );
  }
}
