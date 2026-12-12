import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../app/preferences.dart';
import '../../app/routes.dart';
import '../../app/shell.dart';
import '../../data/check_ins.dart';
import '../../data/code_picture.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../data/scanned.dart';
import '../../platform/capabilities.dart';
import '../../platform/location.dart';
import '../../platform/scanners.dart';
import '../../platform/system_actions.dart';
import '../../ui/buttons.dart';
import '../../ui/dropdown.dart';
import '../../ui/glass.dart';
import '../../ui/icons.dart';
import '../../ui/large_content.dart';
import '../../ui/page.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../history/history_sheets.dart';
import '../import/import_start.dart';
import '../import/sources_sheet.dart';
import '../settings/place.dart';
import 'camera_choice.dart';
import 'camera_hold.dart';
import 'check_in.dart';
import 'check_in_sheet.dart';
import 'code_formats.dart';
import 'recent_captures.dart';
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
      // Not now on onboarding: the camera waits until the user starts it.
      // Both are dark in either theme: the status bar's clock and icons
      // are white over them.
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: const Color(0x00000000),
        ),
        child: ref.watch(cameraHeldProvider)
            ? const CameraHeld()
            : const CameraScan(),
      );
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

  /// For the pictures of the codes taken.
  late final RecentCaptures _captures;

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
    _captures = RecentCaptures(_controller);
  }

  @override
  void dispose() {
    _noticeEnd?.cancel();
    _captures.dispose();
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
    final ScannerTemplate base = ScannerTemplate.minimal(
      theme: appScannerTheme(context),
      closeButton: false,
      check: _taken,
      onOpenSettings: capabilities.canOpenCameraSettings
          ? capabilities.openCameraSettings
          : null,
    );
    return withFeedback(
      switch (mode) {
        // Open shows the code's page; the close button scans again.
        ScanMode.single => base.copyWith(
          resultBuilder: () =>
              (BuildContext context, ScannerResult result) =>
                  _resultSheet(context, result, base.resultHeader),
        ),
        // A batch is saved only when it is done.
        ScanMode.batch => base.copyWith(
          mode: ScannerMode.collect,
          check: () => null,
          onDone: () => _saveBatch,
        ),
        // Each guest against the list, with the answer until Next.
        ScanMode.checkIn => base.copyWith(
          check: () => _checkIn,
          showResult: true,
          resultBuilder: () => _checkInSheet,
          resumeAfter: () => null,
        ),
      },
      behaviour,
      capabilities,
      ref.read(systemActionsProvider),
    );
  }

  /// A code taken in single mode: saved, and copied or opened as the
  /// settings say. The result shows whatever the app does with it, or
  /// with "Open the code's page" its page opens in place of the sheet.
  ScanVerdict? _taken(Barcode barcode) {
    final Completer<String?> saved = Completer<String?>();
    // A code History does not keep has no page to open.
    _saved = scannedCode(barcode, CodeOrigin.camera) == null
        ? null
        : saved.future;
    _pageAtOnce =
        ref.read(scanBehaviourProvider).afterScan == AfterScan.openPage
        ? _saved
        : null;
    unawaited(
      ref
          .read(scanActionsProvider)
          .taken(
            barcode,
            CodeOrigin.camera,
            cutOut: _captures.cutOutOf(barcode),
            onPlaceOff: _placeOff,
            onSaved: (String id) => saved.complete(id),
          )
          .whenComplete(() {
            if (!saved.isCompleted) {
              saved.complete(null);
            }
          }),
    );
    return null;
  }

  /// The History id of the code shown, once saved; `null` for a code
  /// History does not keep.
  Future<String?>? _saved;

  /// Whether the page of a code is on its way.
  bool _opening = false;

  /// The code taken whose page opens at once, without its sheet
  /// ([AfterScan.openPage]), and the one whose page was asked for already.
  Future<String?>? _pageAtOnce;
  Future<String?>? _pageOpened;

  /// The sheet of a code taken in single mode: Open and a tap on it show
  /// its page, as History does; the close button and a tap outside scan
  /// again. A code History does not keep gets the scanner's own sheet.
  Widget? _resultSheet(
    BuildContext context,
    ScannerResult result,
    ResultHeader header,
  ) {
    final Future<String?>? saved = _saved;
    if (saved == null) {
      return null;
    }
    if (identical(saved, _pageAtOnce)) {
      // The page opens once the code is saved; nothing shows meanwhile.
      if (!identical(saved, _pageOpened)) {
        _pageOpened = saved;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => unawaited(_open(saved, result.scanAgain)),
        );
      }
      return const SizedBox.shrink();
    }
    void open() => unawaited(_open(saved, result.scanAgain));
    return Semantics(
      container: true,
      button: true,
      label: context.l10n.scanResultOpenCode,
      onTap: open,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: open,
          child: BarcodeResultSheet(
            result.barcode,
            actions: <ScannerAction>[
              ScannerAction(
                label: context.l10n.scanResultOpen,
                primary: true,
                onPressed: open,
              ),
              // Scan again is the close button in the corner.
              for (final ScannerAction action in result.defaultActions)
                if (action.onPressed != result.scanAgain) action,
            ],
            onScanAgain: result.scanAgain,
            header: header,
            cutOut: result.cutOut,
            verdict: result.verdict,
          ),
        ),
      ),
    );
  }

  /// Shows the page of the code [saved] once it is in History, the camera
  /// paused; back from it, the scanner is ready for the next code. A code
  /// that was not saved shows its sheet instead.
  Future<void> _open(Future<String?> saved, VoidCallback scanAgain) async {
    if (_opening) {
      return;
    }
    _opening = true;
    try {
      final String? id = await saved;
      if (!mounted) {
        return;
      }
      if (id == null) {
        if (identical(saved, _pageAtOnce)) {
          setState(() => _pageAtOnce = null);
        }
        return;
      }
      await context.push<void>(resultPath(id));
      if (mounted) {
        scanAgain();
      }
    } finally {
      _opening = false;
    }
  }

  /// Says that Save the place went off: the location is no longer allowed.
  void _placeOff(LocationAccess why) {
    if (mounted) {
      showPlaceTurnedOff(context, ref, why);
    }
  }

  /// Checks a guest against the list: let in when on it for the first
  /// time; flagged when let in before; refused when not on it.
  Future<ScanVerdict?> _checkIn(Barcode barcode) async {
    final AppLocalizations l10n = context.l10n;
    final String? list = ref.read(checkInListProvider);
    if (list == null) {
      return ScanVerdict.reject(title: l10n.checkInNoList);
    }
    final String name = ref.read(checkInListNameProvider).value ?? '';
    final String device = ref.read(deviceIdProvider);
    final CheckInRepository checkIns = ref.read(checkInsProvider);
    final CheckInVerdict verdict = await checkIns.check(
      list,
      barcode.text,
      device,
    );
    final CheckInProgress progress = await checkIns.progress(list);
    final CheckInShown shown = (
      verdict: verdict,
      progress: progress,
      list: name,
      device: device,
    );
    return switch (verdict.kind) {
      CheckInKind.admitted => ScanVerdict.accept(data: shown),
      CheckInKind.already => ScanVerdict.warn(data: shown),
      CheckInKind.notOnList => ScanVerdict.reject(
        title: l10n.checkInNotOnList,
        message: l10n.checkInNotOnListSub(name),
      ),
    };
  }

  /// The answer at the door; Next scans the next guest.
  Widget? _checkInSheet(BuildContext context, ScannerResult result) {
    final Object? data = result.verdict?.data;
    if (data is! CheckInShown) {
      return null;
    }
    final CheckInRepository checkIns = ref.read(checkInsProvider);
    return CheckInSheet(
      shown: data,
      onNext: result.scanAgain,
      onUndo: () {
        if (data.verdict.admission case final CheckInRow admission) {
          unawaited(checkIns.undo(admission.id));
        }
        result.scanAgain();
      },
      onAnyway: () {
        if (ref.read(checkInListProvider) case final String list) {
          unawaited(checkIns.admitAnyway(list, data.verdict, data.device));
        }
        result.scanAgain();
      },
    );
  }

  /// Asks for the folder to use as the guest list; without one, check-in
  /// is left.
  Future<void> _pickList() async {
    final ({String? id, String name})? picked = await pickFolder(context);
    if (!mounted) {
      return;
    }
    if (picked?.id case final String id) {
      ref.read(checkInListProvider.notifier).choose(id);
    } else if (ref.read(checkInListProvider) == null) {
      ref.read(scanModeProvider.notifier).choose(ScanMode.single);
    }
  }

  /// Saves the batch to History as a folder of its own, in the order the
  /// codes were read, and starts an empty one.
  Future<void> _saveBatch(List<CollectedBarcode> items) async {
    if (items.isEmpty) {
      return;
    }
    // The scanner owns the cut-outs and lets them go with this round.
    final bool pictures = ref.read(picturesProvider);
    final List<ui.Image?> cutOuts = <ui.Image?>[
      for (final CollectedBarcode item in items)
        if (pictures) item.cutOut?.clone() else null,
    ];
    final AppLocalizations l10n = context.l10n;
    final MaterialLocalizations dates = MaterialLocalizations.of(context);
    final DateTime now = DateTime.now();
    final String when =
        '${dates.formatMediumDate(now)}, '
        '${dates.formatTimeOfDay(TimeOfDay.fromDateTime(now), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}';
    final HistoryRepository history = ref.read(historyProvider);
    // Read now: the page may be gone once the codes are saved.
    final ScanActions actions = ref.read(scanActionsProvider);
    final FolderRow folder = await history.addFolder(
      l10n.batchFolder(when),
      batch: true,
    );
    final List<NewCode> codes = <NewCode>[];
    for (int i = items.length - 1; i >= 0; i--) {
      final ui.Image? cutOut = cutOuts[i];
      final Barcode barcode = items[i].barcode;
      final Uint8List? picture = pictures
          ? await pictureOf(
              barcode,
              cutOut: cutOut == null ? null : () async => cutOut,
            )
          : null;
      // pictureOf disposes what it was given, not a cut-out it had no use for.
      if (cutOut != null && !BarcodeThumbnail.needsCutOut(barcode)) {
        cutOut.dispose();
      }
      if (scannedCode(
            barcode,
            CodeOrigin.camera,
            folderId: folder.id,
            picture: picture,
          )
          case final NewCode code) {
        codes.add(code);
      }
    }
    final List<CodeRow> rows = await history.addAll(codes);
    unawaited(
      actions.place(<String>[
        for (final CodeRow r in rows) r.id,
      ], onPlaceOff: _placeOff),
    );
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
      if (now == ScanMode.checkIn && ref.read(checkInListProvider) == null) {
        unawaited(_pickList());
      }
    });
    final bool settingsHere = !isWideLayout(context);
    final String? notice = _notice;
    final String? listName = mode == ScanMode.checkIn
        ? ref.watch(checkInListNameProvider).value
        : null;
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
                        // The mode's text grows to 135 % only, as the
                        // scanner's own buttons do; a long press shows it.
                        child: Center(
                          child: CappedText(
                            label: switch (mode) {
                              ScanMode.single => context.l10n.scanModeSingle,
                              ScanMode.batch => context.l10n.scanModeBatch,
                              ScanMode.checkIn => context.l10n.scanModeCheckIn,
                            },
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
                                ZxDropdownItem<ScanMode>(
                                  ScanMode.checkIn,
                                  context.l10n.scanModeCheckIn,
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
                      ),
                      if (mode == ScanMode.checkIn && listName != null)
                        Positioned(
                          left: safe.left + 20,
                          right: safe.right + 20,
                          top: safe.top + 72,
                          child: Center(
                            child: _ListChip(listName, onTap: _pickList),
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

/// The guest list over the camera; a tap picks another.
class _ListChip extends StatelessWidget {
  const _ListChip(this.name, {required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    semanticLabel: '${context.l10n.checkInChangeList}: $name',
    excludeChildSemantics: true,
    focusRadius: BorderRadius.circular(999),
    builder: (BuildContext context, TapState state) => ZxGlass(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const ScannerIcon(ZxIcons.list, size: 18, color: Colors.white),
            const SizedBox(width: space2),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ZxTheme.of(context).text.label
                    .copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
