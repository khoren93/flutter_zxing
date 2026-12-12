import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/preferences.dart';
import '../../app/routes.dart';
import '../../data/code_picture.dart';
import '../../data/db/database.dart';
import '../../data/history.dart';
import '../../data/providers.dart';
import '../../data/scanned.dart';
import '../../platform/capabilities.dart';
import '../../platform/scan_caller.dart';
import '../../platform/scanners.dart';
import '../../platform/system_actions.dart';
import '../../ui/tokens.dart';
import 'code_formats.dart';
import 'recent_captures.dart';
import 'scan_behaviour.dart';
import 'scanner_look.dart';

/// The scanner another app started ZXScanner for (Android's `SCAN`
/// intent): the first code goes back to that app and the scanner closes;
/// Close or Back tells it nothing was scanned.
///
/// The code is not kept in History, since it was read for the other app,
/// unless that app asks for it with `SAVE_HISTORY`. It is not copied or
/// opened either.
class CallerScanPage extends ConsumerStatefulWidget {
  const CallerScanPage({super.key});

  @override
  ConsumerState<CallerScanPage> createState() => _CallerScanPageState();
}

class _CallerScanPageState extends ConsumerState<CallerScanPage> {
  late final ScanCaller _caller = ref.read(scanCallerProvider);
  ScanRequest? _request;
  ScannerController? _controller;

  /// For the picture of the code, when it is saved.
  RecentCaptures? _captures;

  /// A code went back, or the scanner was closed: nothing more is sent.
  bool _done = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final ScanRequest? request = await _caller.request();
    if (!mounted) {
      return;
    }
    if (request == null) {
      await _leave();
      return;
    }
    final ReadFormats formats = ref.read(readFormatsProvider);
    final ScannerController controller = ScannerController.fromTemplate(
      const ScannerTemplate.minimal(),
      options: formats.cameraOptions,
    )..formats = request.formats ?? formats.formats;
    setState(() {
      _request = request;
      _controller = controller;
      _captures = RecentCaptures(controller);
    });
  }

  /// No app is waiting: the usual scanner, once this page is in.
  Future<void> _leave() async {
    final Animation<double>? opening = ModalRoute.of(context)?.animation;
    if (opening != null && opening.status == AnimationStatus.forward) {
      final Completer<void> opened = Completer<void>();
      void done(AnimationStatus status) {
        if (status != AnimationStatus.forward && !opened.isCompleted) {
          opened.complete();
        }
      }

      opening.addStatusListener(done);
      await opened.future;
      opening.removeStatusListener(done);
    }
    if (mounted) {
      context.go(AppSection.scan.path);
    }
  }

  @override
  void dispose() {
    _captures?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  /// Sends the first code back; the codes found meanwhile are skipped.
  Future<ScanVerdict?> _taken(Barcode barcode) async {
    if (_done) {
      return null;
    }
    _done = true;
    // Read now: the page may be gone before the reply, which must still go.
    final HistoryRepository history = ref.read(historyProvider);
    final ScanActions actions = ref.read(scanActionsProvider);
    if (_request?.save ?? false) {
      final Uint8List? picture = ref.read(picturesProvider)
          ? await pictureOf(barcode, cutOut: _captures?.cutOutOf(barcode))
          : null;
      if (scannedCode(barcode, CodeOrigin.camera, picture: picture)
          case final NewCode code) {
        final CodeRow row = await history.add(code);
        // The place comes after the reply, if it comes.
        unawaited(actions.place(<String>[row.id]));
      }
    }
    await _caller.reply(ScanReply.of(barcode));
    return null;
  }

  void _cancel() {
    if (_done) {
      return;
    }
    _done = true;
    unawaited(_caller.cancel());
  }

  @override
  Widget build(BuildContext context) {
    final ScanRequest? request = _request;
    final ScannerController? controller = _controller;
    if (request == null || controller == null) {
      return const ColoredBox(color: cameraColor);
    }
    final Capabilities capabilities = ref.watch(capabilitiesProvider);
    final String? caller = request.caller;
    final ScannerTemplate template = withFeedback(
      ScannerTemplate.minimal(
        theme: appScannerTheme(context),
        title: caller == null
            ? context.l10n.entryCallerTitleAny
            : context.l10n.entryCallerTitle(caller),
        hint: request.prompt,
        onClose: _cancel,
        onOpenSettings: capabilities.canOpenCameraSettings
            ? capabilities.openCameraSettings
            : null,
        // Only the camera: the other app waits for one code.
        photoButton: false,
        showResult: false,
        check: _taken,
      ),
      ref.watch(scanBehaviourProvider),
      capabilities,
      ref.read(systemActionsProvider),
    );
    // Back leaves the app, which the other app takes for a cancel.
    return ColoredBox(
      color: cameraColor,
      child: ref
          .watch(scannersProvider)
          .scanner(controller: controller, template: template),
    );
  }
}
