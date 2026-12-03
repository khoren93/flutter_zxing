import 'package:material_ui/material_ui.dart';
import 'package:zx_camera/zx_camera.dart';

void main() => runApp(const ExampleApp());

/// The app.
class ExampleApp extends StatelessWidget {
  /// Creates the app.
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(home: CameraPage());
}

/// A camera, what it does, and how bright its picture is.
class CameraPage extends StatefulWidget {
  /// Creates the page.
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  final ZxCamera _camera = ZxCamera();
  late final ZxFrameTask<double> _brightness = _camera.process(
    meanBrightness,
    maxRate: 10,
  );

  @override
  void initState() {
    super.initState();
    // A failure is shown: it is the error of the state.
    _camera.open().ignore();
  }

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Column(
      children: [
        Expanded(child: ZxCameraPreview(_camera)),
        SafeArea(
          top: false,
          child: ListTile(
            textColor: Colors.white,
            title: ValueListenableBuilder(
              valueListenable: _camera,
              builder: (context, state, _) => Text(
                '${state.error ?? state.interruption?.name ?? state.status.name}',
              ),
            ),
            subtitle: StreamBuilder(
              stream: _brightness.results,
              builder: (context, result) => Text(switch (result.data) {
                null => 'No frames yet',
                final value => 'Brightness ${(value * 100).round()} %',
              }),
            ),
          ),
        ),
      ],
    ),
  );
}

/// How bright a frame is, from 0 to 1.
double meanBrightness(ZxFrame frame) {
  final small = frame.convert(ZxPixelFormat.gray, width: 16, height: 16);
  return small.bytes.reduce((a, b) => a + b) / small.bytes.length / 255;
}
