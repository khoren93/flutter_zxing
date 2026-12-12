import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/layout.dart';
import '../../data/db/tables.dart';
import '../../data/scanned.dart';
import '../../platform/capabilities.dart';
import '../../platform/location.dart';
import '../../platform/scanners.dart';
import '../../platform/system_actions.dart';
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/dropdown.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../settings/place.dart';
import 'camera_choice.dart';
import 'code_formats.dart';
import 'recent_captures.dart';
import 'scan_behaviour.dart';
import 'scanner_look.dart';
import 'webcam_session.dart';

/// Below this width the session list goes under the camera.
const double _sideBySideMinWidth = 900;

/// The webcam of a computer or of the web (board ZxsDeskWebcam): the
/// app's camera picker and a mirror switch above the picture, and the codes
/// held up to it in a list beside it. Scanning never stops; each code shows
/// "Added" under it for a moment.
class WebcamPage extends ConsumerStatefulWidget {
  const WebcamPage({super.key});

  @override
  ConsumerState<WebcamPage> createState() => _WebcamPageState();
}

class _WebcamPageState extends ConsumerState<WebcamPage> {
  late final ScannerTemplate _template = ScannerTemplate(
    mode: ScannerMode.continuous,
    check: _add,
    closeButton: false,
    torchButton: false,
  );
  // The webcam, its mirror, the kinds of code and the reader options come
  // from the settings.
  late final ScannerController _controller = ScannerController(
    formats: ref.read(readFormatsProvider).formats,
    options: ref.read(readFormatsProvider).cameraOptions,
    detection: _template.detection,
    scanWindow: _template.scanWindow,
    maxBarcodes: _template.maxBarcodes,
    repeatAfter: _template.repeatAfter,
    camera: ref.read(cameraChoiceProvider).webcam,
    mirror: ref.read(cameraChoiceProvider).mirror,
  );
  List<ScannerCamera> _cameras = const <ScannerCamera>[];

  /// For the pictures of the codes taken.
  late final RecentCaptures _captures;

  /// Whether the cameras were listed again once one ran: browsers name
  /// their cameras only after the user allowed one.
  bool _listedRunning = false;

  @override
  void initState() {
    super.initState();
    _captures = RecentCaptures(_controller);
    _controller.addListener(_onCamera);
    unawaited(_listCameras());
  }

  @override
  void dispose() {
    _captures.dispose();
    _controller
      ..removeListener(_onCamera)
      ..dispose();
    super.dispose();
  }

  void _onCamera() {
    if (!_listedRunning && _controller.value.status == ScannerStatus.running) {
      _listedRunning = true;
      unawaited(_listCameras());
    }
  }

  Future<void> _listCameras() async {
    final List<ScannerCamera> cameras = await ref
        .read(scannersProvider)
        .cameras();
    if (mounted) {
      setState(() => _cameras = cameras);
    }
  }

  ScanVerdict? _add(Barcode barcode) {
    if (!mounted) {
      return null;
    }
    ref.read(webcamSessionProvider.notifier).add(barcode, DateTime.now());
    unawaited(
      ref
          .read(scanActionsProvider)
          .taken(
            barcode,
            CodeOrigin.camera,
            cutOut: _captures.cutOutOf(barcode),
            onPlaceOff: _placeOff,
          ),
    );
    return ScanVerdict.accept(
      title: codeTitle(barcode),
      message: context.l10n.webcamAdded,
    );
  }

  /// Says that Save the place went off: the location is no longer allowed.
  void _placeOff(LocationAccess why) {
    if (mounted) {
      showPlaceTurnedOff(context, ref, why);
    }
  }

  String _cameraName(ScannerCamera camera, int index) =>
      camera.name ??
      switch (camera.facing) {
        CameraFacing.front => context.l10n.webcamFront,
        CameraFacing.back => context.l10n.webcamBack,
        null => context.l10n.webcamNumbered(index + 1),
      };

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final Capabilities capabilities = ref.watch(capabilitiesProvider);
    final ScanBehaviour behaviour = ref.watch(scanBehaviourProvider);
    final ReadFormats formats = ref.watch(readFormatsProvider);
    _controller
      ..repeatAfter = behaviour.repeatGap
      ..formats = formats.formats
      ..options = formats.cameraOptions;
    final bool wide = isWideLayout(context) && !isShortLayout(context);
    final Widget camera = ClipRRect(
      borderRadius: BorderRadius.circular(radiusXl),
      child: ColoredBox(
        color: cameraColor,
        child: ref
            .watch(scannersProvider)
            .scanner(
              controller: _controller,
              template: withFeedback(
                _template.copyWith(
                  theme: appScannerTheme(context),
                  hint: () => ScannerLocalizations.of(context).hintCode,
                ),
                behaviour,
                capabilities,
                ref.read(systemActionsProvider),
              ),
              onOpenSettings: capabilities.canOpenCameraSettings
                  ? capabilities.openCameraSettings
                  : null,
            ),
      ),
    );
    final Widget header = ValueListenableBuilder<ScannerState>(
      valueListenable: _controller,
      builder: (BuildContext context, ScannerState state, Widget? child) =>
          _Header(
            cameras: <ZxDropdownItem<String>>[
              for (int i = 0; i < _cameras.length; i++)
                ZxDropdownItem<String>(
                  _cameras[i].id,
                  _cameraName(_cameras[i], i),
                ),
            ],
            camera: state.camera?.id ?? _controller.cameraId,
            onCamera: (String id) {
              ref.read(cameraChoiceProvider.notifier).chooseWebcam(id);
              unawaited(
                _controller.selectCamera(
                  _cameras.firstWhere((ScannerCamera c) => c.id == id),
                ),
              );
            },
            mirrored: switch (_controller.mirror) {
              PreviewMirror.on => true,
              PreviewMirror.off => false,
              PreviewMirror.auto => state.mirrored,
            },
            // The controller says nothing while its camera is closed.
            onMirror: (bool on) {
              final PreviewMirror mirror = on
                  ? PreviewMirror.on
                  : PreviewMirror.off;
              ref.read(cameraChoiceProvider.notifier).setMirror(mirror);
              setState(() => _controller.mirror = mirror);
            },
          ),
    );
    final EdgeInsets pad = wide
        ? const EdgeInsets.fromLTRB(40, 32, 24, 32)
        : const EdgeInsets.fromLTRB(20, 14, 20, 16);
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            unawaited(Navigator.maybePop(context)),
      },
      child: Focus(
        autofocus: true,
        // For the shortcuts only: not a Tab stop.
        skipTraversal: true,
        child: Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                final Widget pane = Padding(
                  padding: pad,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      header,
                      const SizedBox(height: 20),
                      Expanded(child: camera),
                    ],
                  ),
                );
                // A short window (a phone in landscape) has no height for
                // the codes under the camera: they go beside it.
                if (box.maxWidth >= _sideBySideMinWidth ||
                    (box.maxWidth > box.maxHeight &&
                        box.maxHeight < shortLayoutMaxHeight)) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(child: pane),
                      Container(
                        width: math.min(320, box.maxWidth * 0.4),
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: zx.colors.line,
                              width: zx.edgeWidth,
                            ),
                          ),
                        ),
                        padding: EdgeInsets.fromLTRB(16, pad.top, 16, 16),
                        child: const _Session(),
                      ),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(flex: 3, child: pane),
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(pad.left - 8, 0, 12, 0),
                        child: const _Session(),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Back, the title, the mirror switch and the camera picker.
class _Header extends StatelessWidget {
  const _Header({
    required this.cameras,
    required this.camera,
    required this.onCamera,
    required this.mirrored,
    required this.onMirror,
  });

  final List<ZxDropdownItem<String>> cameras;
  final String? camera;
  final ValueChanged<String> onCamera;
  final bool mirrored;
  final ValueChanged<bool> onMirror;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Wrap(
      spacing: space4,
      runSpacing: space3,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (GoRouter.of(context).canPop()) ...<Widget>[
              ZxIconButton(
                icon: ZxIcons.back,
                tooltip: context.l10n.back,
                flat: true,
                onPressed: () => context.pop(),
              ),
              const SizedBox(width: space2),
            ],
            Semantics(
              container: true,
              header: true,
              child: Text(
                context.l10n.webcamTitle,
                style: zx.text.largeTitle.copyWith(color: c.ink),
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ZxSwitch(
              value: mirrored,
              onChanged: onMirror,
              semanticLabel: context.l10n.webcamMirror,
            ),
            const SizedBox(width: 10),
            ExcludeSemantics(
              child: Text(
                context.l10n.webcamMirror,
                style: zx.text.bodyStrong.copyWith(color: c.ink),
              ),
            ),
            if (cameras.isNotEmpty) ...<Widget>[
              const SizedBox(width: space4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: ZxDropdown<String>(
                  items: cameras,
                  value: camera,
                  placeholder: context.l10n.scanCamera,
                  onChanged: cameras.length > 1 ? onCamera : null,
                  semanticLabel: context.l10n.scanCamera,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// The codes read in this session, the last first.
class _Session extends ConsumerWidget {
  const _Session();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ZxTheme zx = ZxTheme.of(context);
    final List<SessionCode> codes = ref.watch(webcamSessionProvider);
    final ScannerLocalizations texts = ScannerLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 44,
          child: Row(
            children: <Widget>[
              const SizedBox(width: space2),
              Expanded(child: ZxSectionLabel(context.l10n.webcamSession)),
              if (codes.isNotEmpty)
                ZxIconButton(
                  icon: ZxIcons.trash,
                  tooltip: context.l10n.webcamClear,
                  flat: true,
                  onPressed: ref.read(webcamSessionProvider.notifier).clear,
                ),
            ],
          ),
        ),
        const SizedBox(height: space2),
        Expanded(
          child: codes.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: space2),
                  child: Text(
                    context.l10n.webcamSessionEmpty,
                    style: zx.text.body.copyWith(color: zx.colors.inkMuted),
                  ),
                )
              : ListView.builder(
                  itemCount: codes.length,
                  itemBuilder: (BuildContext context, int i) {
                    final SessionCode code = codes[i];
                    final Barcode barcode = code.barcode;
                    final String time = TimeOfDay.fromDateTime(code.time)
                        .format(context);
                    return ZxRow(
                      leading: ExcludeSemantics(
                        child: BarcodeThumbnail(barcode, size: 44),
                      ),
                      title: codeTitle(barcode),
                      detail:
                          '${texts.kindOf(barcode.content)} · '
                          '${barcode.format.displayName} · $time',
                      trailing: code.count > 1
                          ? Text(
                              '×${code.count}',
                              style: zx.text.bodyStrong.copyWith(
                                color: zx.colors.inkMuted,
                              ),
                            )
                          : null,
                    );
                  },
                ),
        ),
      ],
    );
  }
}
