import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

/// The camera scanners of the app: the library's [BarcodeScanner] and its
/// list of cameras. Widget tests put still stand-ins in their place, as
/// there is no camera plugin there.
class Scanners {
  const Scanners();

  /// The scanner on the screen.
  Widget scanner({
    required ScannerTemplate template,
    ScannerController? controller,
    ScannerOverlayBuilder? foregroundBuilder,
    VoidCallback? onOpenSettings,
    ValueChanged<ScannerController>? onPickImage,
  }) => BarcodeScanner(
    template: template,
    controller: controller,
    foregroundBuilder: foregroundBuilder,
    onOpenSettings: onOpenSettings,
    onPickImage: onPickImage,
  );

  /// The cameras to choose from ([ScannerController.availableCameras]);
  /// none where listing them fails.
  Future<List<ScannerCamera>> cameras() async {
    try {
      return await ScannerController.availableCameras();
    } on Object {
      return const <ScannerCamera>[];
    }
  }
}

/// The app's [Scanners]; tests override it.
final Provider<Scanners> scannersProvider = Provider<Scanners>(
  (Ref ref) => const Scanners(),
);
