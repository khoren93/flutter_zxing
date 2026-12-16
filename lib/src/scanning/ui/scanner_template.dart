import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../barcode/barcode.dart';
import '../../barcode/barcode_format.dart';
import '../l10n/scanner_localizations.dart';
import '../scan_window.dart';
import '../scanner_controller.dart';
import 'result_sheet.dart';
import 'scan_verdict.dart';
import 'scanner_icons.dart';
import 'scanner_theme.dart';

/// Builds the sheet shown for a code the scanner found: see
/// [ScannerResult]. Return `null` for the default sheet, such as for a
/// code of another kind than the one your sheet shows:
///
/// ```dart
/// resultBuilder: (context, result) => switch (result.barcode.content) {
///   WifiContent wifi => MyWifiSheet(wifi, onDone: result.scanAgain),
///   _ => null, // the default sheet, with its verdict and buttons
/// },
/// ```
typedef ScannerResultBuilder =
    Widget? Function(BuildContext context, ScannerResult result);

/// Builds the buttons of the default result sheet, such as
/// `[...result.defaultActions, ScannerAction(label: 'Open', ...)]`.
typedef ScannerActionsBuilder =
    List<ScannerAction> Function(BuildContext context, ScannerResult result);

/// A code the scanner found and shows, for a [ScannerResultBuilder] and a
/// [ScannerActionsBuilder].
@immutable
final class ScannerResult {
  /// Creates a result.
  const ScannerResult({
    required this.barcode,
    required this.capture,
    required this.scanAgain,
    required this.finish,
    this.cutOut,
    this.backToCodes,
    this.defaultActions = const <ScannerAction>[],
    this.verdict,
  });

  /// The code.
  final Barcode barcode;

  /// The capture the code came from: the other codes found with it, where
  /// it came from (camera or photo), and its picture with
  /// `capture.snapshot(barcode)`.
  final BarcodeCapture capture;

  /// The camera's cut-out of the code, for a [BarcodeThumbnail]: from the
  /// sharpest frame read in the moment after the code, lightly sharpened;
  /// `null` until it is cut out, or where it cannot be. Owned by the scanner and
  /// valid while the result shows: `clone()` it to keep it.
  final ui.Image? cutOut;

  /// Hides the result and scans the next code with the camera.
  final VoidCallback scanAgain;

  /// Closes the scanner's screen with [value] as the route's result: the
  /// customer a loyalty card belongs to, a product the check found
  /// (`verdict?.data`). With [openScanner], `await openScanner<T>(…)`
  /// returns it; [value] must then be a `T` or `null`.
  ///
  /// ```dart
  /// actionsBuilder: (context, result) => [
  ///   ScannerAction(
  ///     label: 'Attach to the sale',
  ///     primary: true,
  ///     onPressed: () => result.finish(result.verdict?.data),
  ///   ),
  /// ],
  /// ```
  final void Function([Object? value]) finish;

  /// Hides the result without scanning again: back to the codes to pick
  /// from in [ScannerMode.pick] (`BarcodeResultSheet.onClose`). `null` in
  /// the other modes, where the result hides by scanning again.
  final VoidCallback? backToCodes;

  /// The buttons of the default sheet: a copy of what matters, such as
  /// "Copy IBAN" with the IBAN alone for a payment (none for a code with a
  /// secret), then "Scan again".
  final List<ScannerAction> defaultActions;

  /// What the template's `check` said about the code: accepted or flagged,
  /// with its title and message (shown on the default sheet) and what the
  /// check found in [ScanVerdict.data]. `null` without a check.
  final ScanVerdict? verdict;
}

/// Called with the [barcode] the user picked in [ScannerMode.pick] and the
/// [capture] it came from, which also holds the other codes found with it
/// and gives its picture with `capture.snapshot(barcode)`.
typedef ScannerPickCallback =
    void Function(Barcode barcode, BarcodeCapture capture);

/// Where a [ScannerTemplate] puts its controls: the photo button, the zoom
/// presets, the camera switch, and the torch with
/// [ScannerTorchPosition.withControls]. Each layout keeps them clear of the
/// scan window and the hint: where it has no room, the controls take their
/// [adaptive] place. They hide under a result sheet.
enum ScannerControlsLayout {
  /// A row at the bottom: the photo button at the left, the zoom in the
  /// middle, the camera switch at the right. In landscape, where a row
  /// would run into the window, a column at the right. The default.
  adaptive,

  /// A column at the right, beside the scan window, from top to bottom:
  /// photo, zoom, camera switch. On a screen with no room beside the
  /// window, such as a phone in portrait, as [adaptive].
  sideColumn,

  /// A row under the top bar, as [adaptive]'s row. Where it would run into
  /// the scan window, such as in landscape or with a window high up, as
  /// [adaptive].
  topBar,
}

/// Where a [ScannerTemplate] puts its torch button.
enum ScannerTorchPosition {
  /// At the top right, across from the close button. The default.
  topBar,

  /// With the other controls ([ScannerTemplate.controlsLayout]), after
  /// them: at the right of the row, or at the bottom of the column. In
  /// [ScannerMode.collect], which shows no controls, at the top right.
  withControls,
}

/// What a [ScannerTemplate] does with the codes it finds.
enum ScannerMode {
  /// One code at a time: the brackets lock onto it, scanning pauses and a
  /// result sheet slides up (or the screen closes, with
  /// [ScannerTemplate.closeOnResult]). With several codes in view, each
  /// gets a numbered label and a tap on one takes it, as in [pick]; once
  /// the others leave the view, the one left is taken by itself. A photo
  /// with several codes shows them to pick from.
  single,

  /// Every code goes into a [BarcodeListSheet], with counts; scanning goes
  /// on.
  collect,

  /// Scanning goes on: each code gets a short verdict that hides by itself
  /// ([ScannerTemplate.resumeAfter]), such as tickets at a door.
  continuous,

  /// Every code in view gets a label; a tap on one picks it, then as
  /// [single].
  pick,
}

/// What happened to a code, for `ScannerTemplate.onFeedback` to play a
/// sound or haptic of your own.
enum ScanFeedback {
  /// A code was taken, by a template without a check.
  found,

  /// The template's check accepted a code (`ScanVerdict.accept`).
  accepted,

  /// The check flagged a code that needs a look (`ScanVerdict.warn`).
  warned,

  /// The check refused a code (`ScanVerdict.reject`).
  rejected,
}

/// A ready-made scanner screen: which buttons it has, where the scan window
/// is, what happens when a code is found, and its default [theme].
///
/// ```dart
/// BarcodeScanner(template: ScannerTemplate.minimal())
/// BarcodeScanner(
///   template: ScannerTemplate.retail(onDone: (items) => save(items)),
///   theme: ScannerTheme(accent: Color(0xFFFF6A1A)),
/// )
/// ```
///
/// The named constructors are presets for common screens; every field can
/// be changed with [copyWith]. The [mode] decides what happens with a
/// code: one result at a time with a [BarcodeResultSheet] (or
/// [resultBuilder]'s sheet), a list with counts, short verdicts while
/// scanning goes on, or a pick among the codes in view. A [check] accepts,
/// flags or refuses each code before that.
///
/// [scanWindow], [formats], [facing], [initialZoom], [repeatAfter], [mirror]
/// and the detection the template needs apply to the controller
/// `BarcodeScanner` creates. A
/// controller you pass keeps its own settings: make it with
/// `ScannerController.fromTemplate` to take the template's.
@immutable
final class ScannerTemplate {
  /// Creates a template; prefer a preset and [copyWith].
  const ScannerTemplate({
    this.theme = const ScannerTheme(),
    this.scanWindow = const ScanWindow.centered(),
    this.formats,
    this.title,
    this.hint,
    this.hintIcon,
    this.largeHint = false,
    this.hiddenExit = false,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.photoButton = false,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
    this.mode = ScannerMode.single,
    this.onDone,
    this.onPick,
    this.check,
    this.counter = false,
    this.showResult = true,
    this.resultHeader = ResultHeader.picture,
    this.resultBuilder,
    this.actionsBuilder,
    this.closeOnResult = false,
    this.resumeAfter,
    this.repeatAfter = _repeatAfter,
    this.mirror = PreviewMirror.auto,
    this.initialZoom,
    this.facing,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
  }) : _titleOf = null,
       _hintOf = null;

  const ScannerTemplate._copy({
    required this.theme,
    required this.scanWindow,
    required this.formats,
    required this.title,
    required this.hint,
    required this.hintIcon,
    required this.largeHint,
    required this.hiddenExit,
    required this.closeButton,
    required this.onClose,
    required this.onOpenSettings,
    required this.onPickImage,
    required this.torchButton,
    required this.photoButton,
    required this.zoomButtons,
    required this.switchCameraButton,
    required this.controlsLayout,
    required this.torchPosition,
    required this.mode,
    required this.onDone,
    required this.onPick,
    required this.check,
    required this.counter,
    required this.showResult,
    required this.resultHeader,
    required this.resultBuilder,
    required this.actionsBuilder,
    required this.closeOnResult,
    required this.resumeAfter,
    required this.repeatAfter,
    required this.mirror,
    required this.initialZoom,
    required this.facing,
    required this.haptics,
    required this.sound,
    required this.onFeedback,
    required String Function(ScannerLocalizations texts)? titleOf,
    required String Function(ScannerLocalizations texts)? hintOf,
  }) : _titleOf = titleOf,
       _hintOf = hintOf;

  /// The default screen: close and torch buttons, a hint under the window,
  /// a photo button, zoom presets and a camera switch; a result sheet with
  /// the parsed content.
  const ScannerTemplate.minimal({
    this.theme = const ScannerTheme(),
    this.scanWindow = const ScanWindow.centered(alignment: Alignment(0, -0.1)),
    this.formats,
    this.title,
    this.hint,
    this.hintIcon = ScannerIcons.qrCode,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.photoButton = true,
    this.zoomButtons = true,
    this.switchCameraButton = true,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
    this.check,
    this.showResult = true,
    this.resultBuilder,
    this.actionsBuilder,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
  }) : mode = ScannerMode.single,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       onPick = null,
       counter = false,
       resultHeader = ResultHeader.picture,
       closeOnResult = false,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = null,
       _hintOf = _hintCode;

  /// Paying with a QR code: a title pill, the window high up and a sheet
  /// for the payment below it.
  const ScannerTemplate.payment({
    this.theme = const ScannerTheme(),
    this.scanWindow = const ScanWindow.centered(
      width: 0.6,
      alignment: Alignment(0, -0.5),
    ),
    this.formats = const <BarcodeFormat>{BarcodeFormat.qrCode},
    this.title,
    this.hint,
    this.hintIcon,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = false,
    this.photoButton = false,
    this.check,
    this.resultBuilder,
    this.actionsBuilder,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.single,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       onPick = null,
       counter = false,
       showResult = true,
       resultHeader = ResultHeader.picture,
       closeOnResult = false,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = _titlePayment,
       _hintOf = null;

  /// Retail and warehouse: dark glass, a wide window for product and
  /// shipping barcodes, the torch, and a list of everything scanned with
  /// counts; [onDone] receives the list. A [check] keeps codes out of it.
  const ScannerTemplate.retail({
    this.theme = const ScannerTheme(brightness: Brightness.dark),
    this.scanWindow = const ScanWindow.centered(
      width: 0.88,
      aspectRatio: 3,
      alignment: Alignment(0, -0.6),
    ),
    this.formats = const <BarcodeFormat>{
      ...BarcodeFormat.retail,
      ...BarcodeFormat.industrial,
    },
    this.title,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.onDone,
    this.check,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.hint,
    this.photoButton = false,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.collect,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       onPick = null,
       hintIcon = null,
       largeHint = false,
       hiddenExit = false,
       counter = false,
       showResult = true,
       resultHeader = ResultHeader.picture,
       resultBuilder = null,
       actionsBuilder = null,
       closeOnResult = false,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = null,
       _hintOf = null;

  /// Tickets and documents: a wide window for boarding passes, tickets and
  /// IDs (PDF417, Aztec, QR, Data Matrix), a title pill and a sheet for the
  /// fields.
  const ScannerTemplate.ticket({
    this.theme = const ScannerTheme(),
    this.scanWindow = const ScanWindow.centered(
      width: 0.87,
      aspectRatio: 2.2,
      alignment: Alignment(0, -0.35),
    ),
    this.formats = const <BarcodeFormat>{
      BarcodeFormat.pdf417,
      BarcodeFormat.aztec,
      BarcodeFormat.qrCode,
      BarcodeFormat.dataMatrix,
    },
    this.title,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.check,
    this.resultBuilder,
    this.actionsBuilder,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.hint,
    this.photoButton = false,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.single,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       hintIcon = null,
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       onPick = null,
       counter = false,
       showResult = true,
       resultHeader = ResultHeader.picture,
       closeOnResult = false,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = _titleTicket,
       _hintOf = null;

  /// Everyday QR codes: links, Wi‑Fi networks, contacts, events. Dark
  /// glass and a sheet with an icon of the content's kind; add buttons such
  /// as "Open" or "Connect" with [actionsBuilder].
  const ScannerTemplate.content({
    this.theme = const ScannerTheme(brightness: Brightness.dark),
    this.scanWindow = const ScanWindow.centered(
      width: 0.62,
      alignment: Alignment(0, -0.62),
    ),
    this.formats = const <BarcodeFormat>{BarcodeFormat.qrCode},
    this.title,
    this.hint,
    this.hintIcon = ScannerIcons.qrCode,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.photoButton = true,
    this.check,
    this.resultBuilder,
    this.actionsBuilder,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.single,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       onPick = null,
       counter = false,
       showResult = true,
       resultHeader = ResultHeader.icon,
       closeOnResult = false,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = null,
       _hintOf = _hintQrCode;

  /// Products and books: a wide window for EAN and UPC barcodes and a
  /// sheet with the GTIN, or the ISBN of a book ([ProductContent]).
  const ScannerTemplate.product({
    this.theme = const ScannerTheme(),
    this.scanWindow = const ScanWindow.centered(
      width: 0.88,
      aspectRatio: 3,
      alignment: Alignment(0, -0.45),
    ),
    this.formats = BarcodeFormat.retail,
    this.title,
    this.hint,
    this.hintIcon = ScannerIcons.barcode,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.photoButton = true,
    this.check,
    this.resultBuilder,
    this.actionsBuilder,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.single,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       onPick = null,
       counter = false,
       showResult = true,
       resultHeader = ResultHeader.icon,
       closeOnResult = false,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = null,
       _hintOf = _hintBarcode;

  /// Small codes on parts, boards and labels: a small window, the camera
  /// zoomed to 2× from the start, zoom presets, and 2D formats that are
  /// printed small (Data Matrix, QR, Micro QR, rMQR).
  const ScannerTemplate.small({
    this.theme = const ScannerTheme(brightness: Brightness.dark),
    this.scanWindow = const ScanWindow.centered(
      width: 0.45,
      alignment: Alignment(0, -0.15),
    ),
    this.formats = const <BarcodeFormat>{
      BarcodeFormat.dataMatrix,
      BarcodeFormat.qrCode,
      BarcodeFormat.microQrCode,
      BarcodeFormat.rmqrCode,
    },
    this.title,
    this.hint,
    this.hintIcon = ScannerIcons.closer,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.zoomButtons = true,
    this.check,
    this.resultBuilder,
    this.actionsBuilder,
    this.initialZoom = 2,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.photoButton = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.single,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       onPick = null,
       counter = false,
       showResult = true,
       resultHeader = ResultHeader.icon,
       closeOnResult = false,
       resumeAfter = null,
       facing = null,
       _titleOf = null,
       _hintOf = _hintCloser;

  /// Signing in or pairing a device with a QR code shown on another
  /// screen: a title pill, QR codes only, and the screen closes with the
  /// code once it is accepted (on a screen that does not close, a result
  /// sheet shows). A [check] refuses codes that are not yours. Read the
  /// code from `Navigator.push`'s result or from `onDetect`.
  const ScannerTemplate.signIn({
    this.theme = const ScannerTheme(),
    this.scanWindow = const ScanWindow.centered(
      width: 0.6,
      alignment: Alignment(0, -0.2),
    ),
    this.formats = const <BarcodeFormat>{BarcodeFormat.qrCode},
    this.title,
    this.hint,
    this.hintIcon,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = false,
    this.check,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.photoButton = false,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.single,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       onPick = null,
       counter = false,
       showResult = false,
       resultHeader = ResultHeader.picture,
       resultBuilder = null,
       actionsBuilder = null,
       closeOnResult = true,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = _titleSignIn,
       _hintOf = null;

  /// Tickets at the door: scanning never stops, [check] judges each code
  /// and the window flashes in the verdict's color with a sound and a
  /// haptic of its own; a counter at the top counts the accepted codes.
  const ScannerTemplate.checkIn({
    required ScannerCheck this.check,
    this.theme = const ScannerTheme(brightness: Brightness.dark),
    this.scanWindow = const ScanWindow.centered(
      width: 0.6,
      alignment: Alignment(0, -0.35),
    ),
    this.formats = const <BarcodeFormat>{
      BarcodeFormat.qrCode,
      BarcodeFormat.aztec,
      BarcodeFormat.pdf417,
      BarcodeFormat.dataMatrix,
    },
    this.hint,
    this.hintIcon = ScannerIcons.qrCode,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.counter = true,
    this.resumeAfter = const Duration(seconds: 2),
    this.haptics = true,
    this.sound = true,
    this.onFeedback,
    this.title,
    this.photoButton = false,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.continuous,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       onPick = null,
       showResult = true,
       resultHeader = ResultHeader.picture,
       resultBuilder = null,
       actionsBuilder = null,
       closeOnResult = false,
       initialZoom = null,
       facing = null,
       _titleOf = null,
       _hintOf = _hintTicket;

  /// Medicine packs: GS1 Data Matrix, and a sheet with the GTIN, batch,
  /// serial number and expiry date, marked when it has passed.
  const ScannerTemplate.pharma({
    this.theme = const ScannerTheme(),
    this.scanWindow = const ScanWindow.centered(
      width: 0.45,
      alignment: Alignment(0, -0.5),
    ),
    this.formats = const <BarcodeFormat>{
      BarcodeFormat.dataMatrix,
      BarcodeFormat.qrCode,
    },
    this.title,
    this.hint,
    this.hintIcon = ScannerIcons.qrCode,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.check,
    this.resultBuilder,
    this.actionsBuilder,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.photoButton = false,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.single,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       onPick = null,
       counter = false,
       showResult = true,
       resultHeader = ResultHeader.icon,
       closeOnResult = false,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = null,
       _hintOf = _hintDataMatrix;

  /// Several codes in view, such as on a box or a poster: no window, a
  /// label on every code, and a tap on one picks it: [onPick] is told, and
  /// its result sheet opens. The camera stops on that frame, so that closing
  /// the sheet with its close button or a tap around it goes back to the same
  /// codes (on the web, to the codes then in view); "Scan again" goes to the
  /// camera. A photo with several codes opens with the same labels and stays
  /// until the user leaves it.
  const ScannerTemplate.pick({
    this.theme = const ScannerTheme(brightness: Brightness.dark),
    this.formats,
    this.title,
    this.hint,
    this.hintIcon = ScannerIcons.qrCode,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.photoButton = true,
    this.onPick,
    this.check,
    this.showResult = true,
    this.resultBuilder,
    this.actionsBuilder,
    this.closeOnResult = false,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.pick,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       scanWindow = const ScanWindow.full(),
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       counter = false,
       resultHeader = ResultHeader.icon,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = null,
       _hintOf = _hintPick;

  /// Logistics labels: GS1-128 and GS1 2D codes with SSCC, GTIN, batch
  /// and quantity in a list with counts; [onDone] receives the list.
  const ScannerTemplate.logistics({
    this.theme = const ScannerTheme(brightness: Brightness.dark),
    this.scanWindow = const ScanWindow.centered(
      width: 0.9,
      aspectRatio: 3,
      alignment: Alignment(0, -0.6),
    ),
    this.formats = const <BarcodeFormat>{
      BarcodeFormat.code128,
      BarcodeFormat.dataMatrix,
      BarcodeFormat.qrCode,
      BarcodeFormat.itf,
    },
    this.title,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.onDone,
    this.check,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.hint,
    this.photoButton = false,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.collect,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       onPick = null,
       hintIcon = null,
       largeHint = false,
       hiddenExit = false,
       counter = false,
       showResult = true,
       resultHeader = ResultHeader.picture,
       resultBuilder = null,
       actionsBuilder = null,
       closeOnResult = false,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = null,
       _hintOf = null;

  /// A self-service kiosk: the front camera, no buttons, the [title] and
  /// [hint] large in a panel (at the side in landscape), and a verdict for
  /// each code that hides by itself. Pass a [check] to accept or refuse
  /// codes.
  const ScannerTemplate.kiosk({
    this.theme = const ScannerTheme(brightness: Brightness.dark),
    this.scanWindow = const ScanWindow.centered(width: 0.6),
    this.formats = const <BarcodeFormat>{
      BarcodeFormat.qrCode,
      BarcodeFormat.aztec,
      BarcodeFormat.pdf417,
      BarcodeFormat.dataMatrix,
    },
    this.title,
    this.hint,
    this.check,
    this.hiddenExit = false,
    this.onOpenSettings,
    this.onPickImage,
    this.counter = false,
    this.resumeAfter = const Duration(seconds: 3),
    this.facing = CameraFacing.front,
    this.haptics = false,
    this.sound = true,
    this.onFeedback,
    this.photoButton = false,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
    this.torchButton = false,
    this.closeButton = false,
    this.onClose,
  }) : mode = ScannerMode.continuous,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       hintIcon = null,
       largeHint = true,
       onDone = null,
       onPick = null,
       showResult = true,
       resultHeader = ResultHeader.picture,
       resultBuilder = null,
       actionsBuilder = null,
       closeOnResult = false,
       initialZoom = null,
       _titleOf = _titleTicket,
       _hintOf = _hintKiosk;

  /// The whole camera, without a window or dimming: the brackets appear
  /// on the code found. Photo, zoom and camera buttons at the bottom.
  const ScannerTemplate.fullscreen({
    this.theme = const ScannerTheme(brightness: Brightness.dark),
    this.formats,
    this.title,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.photoButton = true,
    this.zoomButtons = true,
    this.switchCameraButton = true,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
    this.check,
    this.showResult = true,
    this.resultBuilder,
    this.actionsBuilder,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.hint,
  }) : mode = ScannerMode.single,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       scanWindow = const ScanWindow.full(),
       hintIcon = null,
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       onPick = null,
       counter = false,
       resultHeader = ResultHeader.icon,
       closeOnResult = false,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = null,
       _hintOf = null;

  /// Vehicle identification numbers on the windshield or the door pillar:
  /// a long, low window, Code 39 and 2D codes, and a sheet with the VIN
  /// ([VinContent]).
  const ScannerTemplate.vin({
    this.theme = const ScannerTheme(brightness: Brightness.dark),
    this.scanWindow = const ScanWindow.centered(
      width: 0.9,
      aspectRatio: 4,
      alignment: Alignment(0, -0.35),
    ),
    this.formats = const <BarcodeFormat>{
      BarcodeFormat.code39,
      BarcodeFormat.code128,
      BarcodeFormat.dataMatrix,
      BarcodeFormat.qrCode,
    },
    this.title,
    this.hint,
    this.hintIcon = ScannerIcons.vehicle,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.check,
    this.resultBuilder,
    this.actionsBuilder,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.photoButton = false,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.single,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       onPick = null,
       counter = false,
       showResult = true,
       resultHeader = ResultHeader.icon,
       closeOnResult = false,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = null,
       _hintOf = _hintVin;

  /// Loyalty and membership cards: the barcodes they carry (Code 128,
  /// PDF417, QR, EAN-13, Aztec, Code 39) and a sheet with the card number
  /// large. Add a button such as "Add card" with [actionsBuilder].
  const ScannerTemplate.loyalty({
    this.theme = const ScannerTheme(),
    this.scanWindow = const ScanWindow.centered(
      width: 0.85,
      aspectRatio: 2.2,
      alignment: Alignment(0, -0.45),
    ),
    this.formats = const <BarcodeFormat>{
      BarcodeFormat.code128,
      BarcodeFormat.pdf417,
      BarcodeFormat.qrCode,
      BarcodeFormat.ean13,
      BarcodeFormat.aztec,
      BarcodeFormat.code39,
    },
    this.title,
    this.hint,
    this.hintIcon = ScannerIcons.card,
    this.closeButton = true,
    this.onClose,
    this.onOpenSettings,
    this.onPickImage,
    this.torchButton = true,
    this.photoButton = true,
    this.check,
    this.resultBuilder,
    this.actionsBuilder,
    this.haptics = true,
    this.sound = false,
    this.onFeedback,
    this.zoomButtons = false,
    this.switchCameraButton = false,
    this.controlsLayout = ScannerControlsLayout.adaptive,
    this.torchPosition = ScannerTorchPosition.topBar,
  }) : mode = ScannerMode.single,
       repeatAfter = _repeatAfter,
       mirror = PreviewMirror.auto,
       largeHint = false,
       hiddenExit = false,
       onDone = null,
       onPick = null,
       counter = false,
       showResult = true,
       resultHeader = ResultHeader.card,
       closeOnResult = false,
       resumeAfter = null,
       initialZoom = null,
       facing = null,
       _titleOf = null,
       _hintOf = _hintCard;

  /// The template's theme; `BarcodeScanner.theme` is merged on top.
  final ScannerTheme theme;

  /// The scan window of the scanner's own controller. With
  /// [ScanWindow.full] there is no window: no dimming, and the brackets
  /// show only on a code.
  final ScanWindow scanWindow;

  /// Formats of the scanner's own controller; `null` reads all.
  final Set<BarcodeFormat>? formats;

  /// A title pill at the top, e.g. "Pay with QR"; an empty string for
  /// none. `null` is the preset's title from [ScannerLocalizations], such as
  /// [ScannerLocalizations.titlePayment], or none. See [resolveTitle].
  final String? title;

  /// A hint under the window while searching; an empty string for none.
  /// `null` is the preset's hint from [ScannerLocalizations], such as
  /// [ScannerLocalizations.hintCode], or none. See [resolveHint].
  final String? hint;

  /// The preset's title and hint, from the texts of the scanner.
  final String Function(ScannerLocalizations texts)? _titleOf;
  final String Function(ScannerLocalizations texts)? _hintOf;

  /// The title shown with [texts]: [title], or the preset's; `null` for
  /// none.
  String? resolveTitle(ScannerLocalizations texts) =>
      _shown(title ?? _titleOf?.call(texts));

  /// The hint shown with [texts]: [hint], or the preset's; `null` for
  /// none.
  String? resolveHint(ScannerLocalizations texts) =>
      _shown(hint ?? _hintOf?.call(texts));

  static String? _shown(String? text) =>
      text == null || text.isEmpty ? null : text;

  static String _hintCode(ScannerLocalizations s) => s.hintCode;
  static String _hintQrCode(ScannerLocalizations s) => s.hintQrCode;
  static String _hintBarcode(ScannerLocalizations s) => s.hintBarcode;
  static String _hintCloser(ScannerLocalizations s) => s.hintCloser;
  static String _hintTicket(ScannerLocalizations s) => s.hintTicket;
  static String _hintDataMatrix(ScannerLocalizations s) => s.hintDataMatrix;
  static String _hintPick(ScannerLocalizations s) => s.hintPick;
  static String _hintKiosk(ScannerLocalizations s) => s.hintKiosk;
  static String _hintVin(ScannerLocalizations s) => s.hintVin;
  static String _hintCard(ScannerLocalizations s) => s.hintCard;
  static String _titlePayment(ScannerLocalizations s) => s.titlePayment;
  static String _titleTicket(ScannerLocalizations s) => s.titleTicket;
  static String _titleSignIn(ScannerLocalizations s) => s.titleSignIn;

  /// An icon before [hint].
  final ScannerIconData? hintIcon;

  /// Shows [title] and [hint] large in a panel at the bottom (at the side
  /// in landscape) instead of the pills, for a screen read from a step
  /// away, such as a kiosk.
  final bool largeHint;

  /// A long press of two seconds in the top-left corner closes the screen
  /// ([onClose], or the route's pop): a way out for staff where the screen
  /// shows no buttons, such as [ScannerTemplate.kiosk].
  final bool hiddenExit;

  /// A close button at the top left, shown when [onClose] is set or the
  /// scanner's route can be popped.
  final bool closeButton;

  /// Called by the close button; default `Navigator.maybePop`.
  final VoidCallback? onClose;

  /// Opens the app's settings, where the user allows the camera: the
  /// error card then offers "Open Settings" when camera access is off.
  /// Opening the settings needs a plugin such as `app_settings`;
  /// `BarcodeScanner.onOpenSettings` takes precedence.
  final VoidCallback? onOpenSettings;

  /// Called by the photo buttons ([photoButton]) with the scanner's
  /// controller: the app picks photos and reads them with
  /// [ScannerController.readImage]. Without it there are no photo buttons;
  /// `BarcodeScanner.onPickImage` takes precedence.
  final ValueChanged<ScannerController>? onPickImage;

  /// A torch button, when the camera has a torch: at the top right, or
  /// with the other controls ([torchPosition]).
  final bool torchButton;

  /// A photo button, first of the controls (at the bottom left by
  /// default; see [controlsLayout]), and one in the error view. They show
  /// only when the app picks photos: with [onPickImage].
  final bool photoButton;

  /// Zoom presets, in the middle of the controls.
  final bool zoomButtons;

  /// A camera switch, last of the controls (at the bottom right by
  /// default).
  final bool switchCameraButton;

  /// Where the controls go: [photoButton], [zoomButtons],
  /// [switchCameraButton], and the torch with
  /// [ScannerTorchPosition.withControls]. Default
  /// [ScannerControlsLayout.adaptive]: a row at the bottom, a column at the
  /// right in landscape. They hide under a result sheet. For buttons of
  /// your own elsewhere, turn these off and place yours with
  /// `BarcodeScanner.foregroundBuilder`.
  final ScannerControlsLayout controlsLayout;

  /// Where the torch button goes: at the top right (the default), or with
  /// the other controls, after them.
  final ScannerTorchPosition torchPosition;

  /// What happens with the codes found.
  final ScannerMode mode;

  /// With [ScannerMode.collect]: called by the list's "Done" button with
  /// the collected codes.
  final ValueChanged<List<CollectedBarcode>>? onDone;

  /// With [ScannerMode.pick]: called each time the user picks a code that
  /// [check] did not refuse. `BarcodeScanner.onDetect` reports every code
  /// found instead, picked or not.
  final ScannerPickCallback? onPick;

  /// Accepts, flags or refuses each code before anything else happens.
  /// With [ScannerMode.single] and [ScannerMode.pick], a refused code
  /// flashes the window in [ScannerTheme.dangerColor] with the verdict's
  /// text, and scanning goes on; a flagged one is taken like an accepted
  /// one, after a flash in [ScannerTheme.warningColor] with the verdict's
  /// text; with [ScannerMode.collect], a refused code
  /// stays out of the list and a flagged one goes in, each with the
  /// verdict's text; with [ScannerMode.continuous], every verdict shows for
  /// [resumeAfter]. `null` accepts every code.
  final ScannerCheck? check;

  /// With [ScannerMode.continuous]: a counter of the accepted codes at the
  /// top ([ScannerLocalizations.checkedIn]).
  final bool counter;

  /// With one result at a time: pause and show a result sheet. Without it,
  /// the brackets lock onto the code, the scanner pauses as well, and the
  /// app handles `onDetect` and calls `ScannerController.resume` to scan
  /// the next code. `onDetect` runs before the template takes the code:
  /// resume after an `await` there (such as once the code is handled), as
  /// a resume before the template paused is lost.
  final bool showResult;

  /// What the default result sheet shows next to its title
  /// ([BarcodeResultSheet.header]): the picture of the code, an icon of its
  /// kind, the text as a card number, or nothing.
  final ResultHeader resultHeader;

  /// Builds the result sheet; default [BarcodeResultSheet]. A tap on the
  /// camera around it scans again.
  final ScannerResultBuilder? resultBuilder;

  /// The buttons of the default result sheet; default
  /// [ScannerResult.defaultActions]. Buttons that do not scan again get a
  /// close in the sheet's corner; a tap on the camera around the sheet
  /// scans again too.
  final ScannerActionsBuilder? actionsBuilder;

  /// Once a code is accepted, the brackets lock onto it and the scanner's
  /// route is popped with the [Barcode] as its result, instead of showing
  /// a result sheet. Where the route does not close, such as the app's
  /// first screen, the result sheet shows, as in a single scan.
  final bool closeOnResult;

  /// How long a result shows before scanning goes on by itself: the
  /// verdict of [ScannerMode.continuous] (default 2 seconds), or the
  /// result sheet of [ScannerMode.single]. `null` waits for the user in
  /// [ScannerMode.single].
  final Duration? resumeAfter;

  /// How long a code must be out of view before it is reported again, so
  /// that the same code is not counted or checked twice; the scanner's own
  /// controller takes it ([ScannerController.repeatAfter]). Default 1
  /// second. Longer keeps a code that comes back soon from counting again
  /// in [ScannerMode.collect] or getting a second verdict in
  /// [ScannerMode.continuous]:
  ///
  /// ```dart
  /// ScannerTemplate.retail().copyWith(repeatAfter: Duration(seconds: 10))
  /// ```
  final Duration repeatAfter;

  /// Whether the camera preview shows a mirror image of the scene; the
  /// scanner's own controller takes it ([ScannerController.mirror]).
  /// Default [PreviewMirror.auto]: front cameras and computer webcams do.
  final PreviewMirror mirror;

  /// The default of [repeatAfter].
  static const Duration _repeatAfter = Duration(seconds: 1);

  /// The zoom the camera starts with, such as 2 for small codes; `null`
  /// keeps 1×.
  final double? initialZoom;

  /// The camera of the scanner's own controller; `null` is the back
  /// camera.
  final CameraFacing? facing;

  /// A haptic when a code is found; with a [check], a stronger one for a
  /// code that needs a look and a vibration for a refused one.
  final bool haptics;

  /// The system click sound when a code is found, the alert sound when one
  /// is refused or flagged (Android and iOS; the system's sound settings
  /// apply). For a sound of your own, use [onFeedback].
  final bool sound;

  /// Your own sound or haptic for each outcome, instead of the built-in
  /// ones: when set, [haptics] and [sound] are not played.
  ///
  /// ```dart
  /// onFeedback: (kind) => switch (kind) {
  ///   ScanFeedback.found || ScanFeedback.accepted => player.play(beep),
  ///   ScanFeedback.warned || ScanFeedback.rejected => player.play(buzz),
  /// },
  /// ```
  ///
  /// Called once for each code taken, refused or flagged, at the moment the
  /// built-in feedback would play; in [ScannerMode.collect], once for the
  /// codes of a frame.
  final ValueChanged<ScanFeedback>? onFeedback;

  /// How the scanner's own controller reports codes for this template:
  /// each code once. The camera goes on reading after a code is found, so
  /// that the labels of several codes in view follow them; the template
  /// pauses it when it takes one.
  DetectionMode get detection => DetectionMode.distinct;

  /// How many codes the scanner's own controller looks for in a frame:
  /// every one, but one at a time in [ScannerMode.continuous].
  int? get maxBarcodes => switch (mode) {
    ScannerMode.continuous => 1,
    _ => null,
  };

  /// A copy with the given fields replaced.
  ///
  /// Fields that may be `null` take a function that returns the new value,
  /// so that they can be cleared as well as set:
  ///
  /// ```dart
  /// template.copyWith(
  ///   hint: () => 'Scan the label',
  ///   formats: () => null, // every format
  ///   check: () => null, // no check
  ///   onDone: () => (items) => save(items),
  /// )
  /// ```
  ///
  /// For [title] and [hint], `null` is the preset's text; `''` shows none.
  /// [onClose], [onOpenSettings] and [onPickImage] take a function that
  /// returns the callback, as in `onClose: () => () => leave()`, and cannot be
  /// cleared: `onClose: () {}` would be read as the callback itself, so it
  /// does not compile.
  ScannerTemplate copyWith({
    ScannerTheme? theme,
    ScanWindow? scanWindow,
    ValueGetter<Set<BarcodeFormat>?>? formats,
    ValueGetter<String?>? title,
    ValueGetter<String?>? hint,
    ValueGetter<ScannerIconData?>? hintIcon,
    bool? largeHint,
    bool? hiddenExit,
    bool? closeButton,
    ValueGetter<VoidCallback>? onClose,
    ValueGetter<VoidCallback>? onOpenSettings,
    ValueGetter<ValueChanged<ScannerController>>? onPickImage,
    bool? torchButton,
    bool? photoButton,
    bool? zoomButtons,
    bool? switchCameraButton,
    ScannerControlsLayout? controlsLayout,
    ScannerTorchPosition? torchPosition,
    ScannerMode? mode,
    ValueGetter<ValueChanged<List<CollectedBarcode>>?>? onDone,
    ValueGetter<ScannerPickCallback?>? onPick,
    ValueGetter<ScannerCheck?>? check,
    bool? counter,
    bool? showResult,
    ResultHeader? resultHeader,
    ValueGetter<ScannerResultBuilder?>? resultBuilder,
    ValueGetter<ScannerActionsBuilder?>? actionsBuilder,
    bool? closeOnResult,
    ValueGetter<Duration?>? resumeAfter,
    Duration? repeatAfter,
    PreviewMirror? mirror,
    ValueGetter<double?>? initialZoom,
    ValueGetter<CameraFacing?>? facing,
    bool? haptics,
    bool? sound,
    ValueGetter<ValueChanged<ScanFeedback>?>? onFeedback,
  }) => ScannerTemplate._copy(
    theme: theme ?? this.theme,
    scanWindow: scanWindow ?? this.scanWindow,
    formats: formats == null ? this.formats : formats(),
    title: title == null ? this.title : title(),
    hint: hint == null ? this.hint : hint(),
    hintIcon: hintIcon == null ? this.hintIcon : hintIcon(),
    largeHint: largeHint ?? this.largeHint,
    hiddenExit: hiddenExit ?? this.hiddenExit,
    closeButton: closeButton ?? this.closeButton,
    onClose: onClose == null ? this.onClose : onClose(),
    onOpenSettings: onOpenSettings == null
        ? this.onOpenSettings
        : onOpenSettings(),
    onPickImage: onPickImage == null ? this.onPickImage : onPickImage(),
    torchButton: torchButton ?? this.torchButton,
    photoButton: photoButton ?? this.photoButton,
    zoomButtons: zoomButtons ?? this.zoomButtons,
    switchCameraButton: switchCameraButton ?? this.switchCameraButton,
    controlsLayout: controlsLayout ?? this.controlsLayout,
    torchPosition: torchPosition ?? this.torchPosition,
    mode: mode ?? this.mode,
    onDone: onDone == null ? this.onDone : onDone(),
    onPick: onPick == null ? this.onPick : onPick(),
    check: check == null ? this.check : check(),
    counter: counter ?? this.counter,
    showResult: showResult ?? this.showResult,
    resultHeader: resultHeader ?? this.resultHeader,
    resultBuilder: resultBuilder == null ? this.resultBuilder : resultBuilder(),
    actionsBuilder: actionsBuilder == null
        ? this.actionsBuilder
        : actionsBuilder(),
    closeOnResult: closeOnResult ?? this.closeOnResult,
    resumeAfter: resumeAfter == null ? this.resumeAfter : resumeAfter(),
    repeatAfter: repeatAfter ?? this.repeatAfter,
    mirror: mirror ?? this.mirror,
    initialZoom: initialZoom == null ? this.initialZoom : initialZoom(),
    facing: facing == null ? this.facing : facing(),
    haptics: haptics ?? this.haptics,
    sound: sound ?? this.sound,
    onFeedback: onFeedback == null ? this.onFeedback : onFeedback(),
    titleOf: _titleOf,
    hintOf: _hintOf,
  );
}
