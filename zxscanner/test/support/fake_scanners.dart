import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/platform/scanners.dart';

/// Still stand-ins for the camera: a box that says what it would scan with,
/// and the foreground the app lays over it.
class FakeScanners extends Scanners {
  FakeScanners({this.cameraList = const <ScannerCamera>[]});

  /// What [cameras] gives.
  List<ScannerCamera> cameraList;

  /// The template of the scanner shown last.
  ScannerTemplate? template;

  /// The controller passed to the scanner shown last.
  ScannerController? controller;

  /// What the scanner shown last opens for a denied camera.
  VoidCallback? onOpenSettings;

  /// What its photo button does.
  ValueChanged<ScannerController>? onPickImage;

  /// The code whose result sheet shows at the bottom, as the scanner shows
  /// it after a scan; `null` while it scans.
  final ValueNotifier<Barcode?> result = ValueNotifier<Barcode?>(null);

  /// What the check said about the code of [result].
  ScanVerdict? verdict;

  /// How many times a result sheet scanned again.
  int scannedAgain = 0;

  /// Hides the result sheet and counts it.
  void scanAgain() {
    scannedAgain++;
    result.value = null;
  }

  @override
  Widget scanner({
    required ScannerTemplate template,
    ScannerController? controller,
    ScannerOverlayBuilder? foregroundBuilder,
    VoidCallback? onOpenSettings,
    ValueChanged<ScannerController>? onPickImage,
  }) {
    this.template = template;
    this.controller = controller;
    this.onOpenSettings = onOpenSettings;
    this.onPickImage = onPickImage;
    return _FakeScanner(
      scanners: this,
      template: template,
      controller: controller,
      foregroundBuilder: foregroundBuilder,
    );
  }

  @override
  Future<List<ScannerCamera>> cameras() async => cameraList;
}

class _FakeScanner extends StatefulWidget {
  const _FakeScanner({
    required this.scanners,
    required this.template,
    this.controller,
    this.foregroundBuilder,
  });

  final FakeScanners scanners;
  final ScannerTemplate template;
  final ScannerController? controller;
  final ScannerOverlayBuilder? foregroundBuilder;

  @override
  State<_FakeScanner> createState() => _FakeScannerState();
}

class _FakeScannerState extends State<_FakeScanner> {
  ScannerController? _own;

  ScannerController get _controller =>
      widget.controller ?? (_own ??= ScannerController(autoStart: false));

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints box) => Stack(
      children: <Widget>[
        const Positioned.fill(child: Center(child: Text('camera preview'))),
        if (widget.foregroundBuilder case final ScannerOverlayBuilder builder)
          builder(
            context,
            ScannerLayout(
              size: box.biggest,
              scanWindow: Rect.zero,
              barcodes: const <VisibleBarcode>[],
              state: _controller.value,
              controller: _controller,
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: MediaQuery.viewPaddingOf(context).bottom,
          child: ValueListenableBuilder<Barcode?>(
            valueListenable: widget.scanners.result,
            builder: (BuildContext context, Barcode? barcode, Widget? _) =>
                barcode == null ? const SizedBox() : _sheet(context, barcode),
          ),
        ),
      ],
    ),
  );

  /// The result sheet as the scanner builds it.
  Widget _sheet(BuildContext context, Barcode barcode) {
    final ScannerTemplate template = widget.template;
    final VoidCallback scanAgain = widget.scanners.scanAgain;
    final ScannerResult result = ScannerResult(
      barcode: barcode,
      capture: BarcodeCapture(
        barcodes: <Barcode>[barcode],
        imageSize: const Size(100, 100),
        time: DateTime(2026),
      ),
      scanAgain: scanAgain,
      finish: ([_]) {},
      verdict: widget.scanners.verdict,
      // The scanner's defaults for a plain code: copy, then Scan again.
      defaultActions: <ScannerAction>[
        ScannerAction.copy(barcode.text),
        ScannerAction(
          label: ScannerLocalizations.of(context).scanAgain,
          onPressed: scanAgain,
          primary: true,
        ),
      ],
    );
    return template.resultBuilder?.call(context, result) ??
        BarcodeResultSheet(
          barcode,
          actions: template.actionsBuilder?.call(context, result),
          onScanAgain: scanAgain,
          header: template.resultHeader,
          verdict: result.verdict,
        );
  }
}
