// The 3.x example: the deprecated API (ReaderWidget, WriterWidget), which
// keeps working until a later major version. Run it with
//   flutter run -t lib/legacy_3x.dart
// ignore_for_file: deprecated_member_use
import 'package:flutter/foundation.dart';
// material.dart is deprecated since Flutter 3.47 in favour of package:material_ui,
// which needs Flutter 3.47; this package still supports Flutter 3.41.
import 'package:flutter/material.dart';
import 'package:flutter_zxing/flutter_zxing.dart';

import 'widgets/debug_info_widget.dart';
import 'widgets/scan_result_widget.dart';
import 'widgets/unsupported_platform_widget.dart';

void main() {
  zx.setLogEnabled(kDebugMode);
  // print zxing version
  debugPrint('ZXing version:  ${zx.version()}');
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Flutter Zxing Example',
      debugShowCheckedModeBanner: false,
      home: DemoPage(),
    );
  }
}

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  Uint8List? createdCodeBytes;

  Code? result;
  Codes? multiResult;

  bool isMultiScan = false;

  bool showDebugInfo = true;
  int successScans = 0;
  int failedScans = 0;

  @override
  Widget build(BuildContext context) {
    // macOS and Linux get their camera from `camera_desktop`, which this app
    // depends on. Windows is left out until someone verifies its image stream.
    final isCameraSupported =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS;
    // `camera_desktop` fails to initialize above `low` on Linux
    // (https://github.com/hugocornellier/camera_desktop/issues/8). Everywhere
    // else a higher resolution reads dense codes from further away.
    final resolution = defaultTargetPlatform == TargetPlatform.linux
        ? ResolutionPreset.low
        : ResolutionPreset.high;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const TabBar(
            tabs: [
              Tab(text: 'Scan Code'),
              Tab(text: 'Create Code'),
            ],
          ),
        ),
        body: TabBarView(
          physics: const NeverScrollableScrollPhysics(),
          children: [
            if (kIsWeb)
              const UnsupportedPlatformWidget()
            else if (!isCameraSupported)
              const Center(child: Text('Camera not supported on this platform'))
            else if (result != null && result?.isValid == true)
              ScanResultWidget(
                result: result,
                onScanAgain: () => setState(() => result = null),
              )
            else
              Stack(
                children: [
                  ReaderWidget(
                    onScan: _onScanSuccess,
                    onScanFailure: _onScanFailure,
                    onMultiScan: _onMultiScanSuccess,
                    onMultiScanFailure: _onMultiScanFailure,
                    onMultiScanModeChanged: _onMultiScanModeChanged,
                    onControllerCreated: _onControllerCreated,
                    isMultiScan: isMultiScan,
                    cropPercent: 0.5,
                    verticalCropOffset: 0,
                    horizontalCropOffset: 0,
                    tryInverted: true,
                    onActionSecondButton: () {
                      setState(() {
                        showDebugInfo = !showDebugInfo;
                      });
                    },
                    actionSecondButtonIcon: const Icon(Icons.info_outline),
                    tryDownscale: true,
                    maxNumberOfSymbols: 5,
                    scanDelay: Duration(milliseconds: isMultiScan ? 50 : 500),
                    resolution: resolution,
                    lensDirection: CameraLensDirection.back,
                    flashOnIcon: const Icon(Icons.flash_on),
                    flashOffIcon: const Icon(Icons.flash_off),
                    flashAlwaysIcon: const Icon(Icons.flash_on),
                    flashAutoIcon: const Icon(Icons.flash_auto),
                    galleryIcon: const Icon(Icons.photo_library),
                    toggleCameraIcon: const Icon(Icons.switch_camera),
                    actionButtonsBackgroundBorderRadius: BorderRadius.circular(
                      10,
                    ),
                    actionButtonsBackgroundColor: Colors.black.withValues(
                      alpha: 0.5,
                    ),
                  ),
                  if (showDebugInfo)
                    DebugInfoWidget(
                      successScans: successScans,
                      failedScans: failedScans,
                      error: isMultiScan ? multiResult?.error : result?.error,
                      duration: isMultiScan
                          ? multiResult?.duration ?? 0
                          : result?.duration ?? 0,
                      onReset: _onReset,
                      imageBytes: isMultiScan ? null : _debugImage(result),
                    ),
                ],
              ),
            if (kIsWeb)
              const UnsupportedPlatformWidget()
            else
              SingleChildScrollView(
                child: Column(
                  children: [
                    WriterWidget(
                      messages: const Messages(createButton: 'Create Code'),
                      onSuccess: (result, bytes) {
                        setState(() {
                          createdCodeBytes = bytes;
                        });
                      },
                      onError: (error) {
                        _showMessage(context, 'Error: $error');
                      },
                    ),
                    if (createdCodeBytes != null)
                      Image.memory(createdCodeBytes ?? Uint8List(0)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The image the decoder actually scanned, if `zx.setLogEnabled(true)`
  /// attached one. Rendered as a grayscale PNG for the debug panel.
  Uint8List? _debugImage(Code? code) {
    final bytes = code?.imageBytes;
    final width = code?.imageWidth ?? 0;
    final height = code?.imageHeight ?? 0;
    if (bytes == null || width <= 0 || height <= 0) {
      return null;
    }
    return pngFromBytes(bytes, width, height);
  }

  void _onControllerCreated(CameraController? controller, Exception? error) {
    if (error != null) {
      // Handle permission or unknown errors
      _showMessage(context, 'Error: $error');
    }
  }

  void _onScanSuccess(Code? code) {
    setState(() {
      successScans++;
      result = code;
    });
  }

  void _onScanFailure(Code? code) {
    setState(() {
      failedScans++;
      result = code;
    });
    if (code?.error?.isNotEmpty == true) {
      _showMessage(context, 'Error: ${code?.error}');
    }
  }

  void _onMultiScanSuccess(Codes codes) {
    setState(() {
      successScans++;
      multiResult = codes;
    });
  }

  void _onMultiScanFailure(Codes result) {
    setState(() {
      failedScans++;
      multiResult = result;
    });
    if (result.codes.isNotEmpty == true) {
      _showMessage(context, 'Error: ${result.codes.first.error}');
    }
  }

  void _onMultiScanModeChanged(bool isMultiScan) {
    setState(() {
      this.isMultiScan = isMultiScan;
    });
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _onReset() {
    setState(() {
      successScans = 0;
      failedScans = 0;
    });
  }
}
