import 'package:zxscanner/platform/capabilities.dart';

/// [Capabilities] a test sets as it needs.
class FakeCapabilities implements Capabilities {
  FakeCapabilities({
    this.startsOnCamera = true,
    this.canScanScreenArea = false,
  });

  @override
  bool startsOnCamera;

  @override
  bool canScanScreenArea;
}
