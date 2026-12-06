// The zx_camera example: zx_camera against the camera plugin, the same work
// on the same frames, with live numbers and diagnostics; and what zx_camera
// can do besides.
import 'package:material_ui/material_ui.dart';

import 'src/camera_page.dart';
import 'src/devices_page.dart';
import 'src/hub.dart';
import 'src/look.dart';
import 'src/processors_page.dart';
import 'src/diagnostics.dart';
import 'src/results_page.dart';

/// `--dart-define=ZX_DIAGNOSTICS=true` runs diagnostics at start: `make perf`.
const _diagnoseAtStart = bool.fromEnvironment('ZX_DIAGNOSTICS');

void main() => runApp(const ExampleApp());

/// The app.
class ExampleApp extends StatefulWidget {
  /// Creates the app.
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  final Hub _hub = Hub();

  @override
  void dispose() {
    _hub.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HubScope(
    hub: _hub,
    child: MaterialApp(
      title: 'zx_camera',
      debugShowCheckedModeBanner: false,
      theme: Look.theme(),
      home: const _Shell(),
    ),
  );
}

/// A tab of the app.
enum _Tab {
  camera('Camera', Icons.photo_camera_outlined, Area.compare),
  results('Results', Icons.bar_chart, Area.none),
  processors('Processors', Icons.memory, Area.showcase),
  devices('Devices', Icons.tune, Area.showcase);

  const _Tab(this.label, this.icon, this.area);

  final String label;
  final IconData icon;

  /// The camera it needs.
  final Area area;
}

class _Shell extends StatefulWidget {
  const _Shell();

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  _Tab _tab = _diagnoseAtStart ? _Tab.results : _Tab.camera;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      HubScope.read(context).area = _tab.area;
      if (_diagnoseAtStart) {
        ResultsPage.diagnose(context, TestSet.values.byName(startSet));
      }
    });
  }

  void _go(_Tab tab) {
    setState(() => _tab = tab);
    HubScope.read(context).area = tab.area;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: switch (_tab) {
      _Tab.camera => const CameraPage(),
      _Tab.results => const ResultsPage(),
      _Tab.processors => const ProcessorsPage(),
      _Tab.devices => const DevicesPage(),
    },
    bottomNavigationBar: DecoratedBox(
      decoration: const BoxDecoration(
        color: Look.ground,
        border: Border(top: BorderSide(color: Look.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: Row(
            children: [
              for (final tab in _Tab.values)
                Expanded(
                  child: Semantics(
                    selected: tab == _tab,
                    button: true,
                    label: tab.label,
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _go(tab),
                      child: SizedBox(
                        height: 52,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              tab.icon,
                              size: 22,
                              color: tab == _tab ? Look.zx : Look.muted,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tab.label,
                              style: TextStyle(
                                fontSize: 11,
                                color: tab == _tab ? Look.zx : Look.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
