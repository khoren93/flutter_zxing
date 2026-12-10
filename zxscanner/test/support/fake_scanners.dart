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
      controller: controller,
      foregroundBuilder: foregroundBuilder,
    );
  }

  @override
  Future<List<ScannerCamera>> cameras() async => cameraList;
}

class _FakeScanner extends StatefulWidget {
  const _FakeScanner({this.controller, this.foregroundBuilder});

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
      ],
    ),
  );
}
