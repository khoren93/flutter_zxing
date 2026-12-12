// The app's cameras: one open at a time. The Camera tab opens a lane of the
// plugin it compares; Processors and Devices open the showcase camera. Both
// use the settings chosen on Devices; Results opens none.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zx_camera/zx_camera.dart';

import 'camera_problem.dart';
import 'lanes.dart';
import 'meter.dart';
import 'report.dart';
import 'works.dart';

/// Which camera a screen needs.
enum Area { compare, showcase, none }

/// The app's state.
class Hub extends ChangeNotifier with WidgetsBindingObserver {
  /// Creates the state and loads the last report.
  Hub() {
    WidgetsBinding.instance.addObserver(this);
    unawaited(
      Report.load()
          .then((report) => this.report ??= report)
          .then((_) => notifyListeners()),
    );
  }

  /// The plugin the Camera tab shows.
  Side side = Side.zx;

  /// The work it does on every frame.
  Work work = Work.none;

  /// Its camera, while it is open.
  Lane? lane;

  /// Why it could not open.
  Object? laneError;

  /// The live numbers of the Camera tab.
  final LiveMeter meter = LiveMeter();

  /// The camera of Processors, Reading window and Devices.
  final ZxCamera showcase = ZxCamera();

  /// The last diagnostics.
  Report? report;

  /// Shows [report] on Results.
  void keep(Report report) {
    this.report = report;
    notifyListeners();
  }

  Area _area = Area.none;
  bool _visible = true;
  Future<void> _queue = Future.value();

  /// Which camera the screen on view needs.
  Area get area => _area;
  set area(Area area) {
    if (_area == area) return;
    _area = area;
    _settle();
  }

  /// Shows [side] on the Camera tab.
  void choose({Side? side, Work? work}) {
    this.side = side ?? this.side;
    this.work = work ?? this.work;
    notifyListeners();
    _settle();
  }

  /// Opens the camera of the screen on view anew, after it failed.
  void retry() {
    _again = true;
    _settle();
  }

  bool _again = false;

  /// Done when the cameras are as the screen needs them.
  Future<void> get settled => _queue;

  void _settle() {
    _queue = _queue.then((_) => _apply()).catchError((Object error) {
      laneError = error;
      notifyListeners();
    });
  }

  Future<void> _apply() async {
    final compare = _visible && _area == Area.compare;
    final current = lane;
    final again = _again;
    _again = false;
    if (current != null &&
        (!compare ||
            again ||
            current.side != side ||
            current.work != work ||
            current.config != showcase.config)) {
      lane = null;
      meter.lane = null;
      notifyListeners();
      await current.close().catchError((_) {});
    }
    if (!(_visible && _area == Area.showcase) &&
        showcase.value.status != ZxCameraStatus.closed) {
      await showcase.close();
    }
    if (compare && lane == null) {
      // The camera, resolution and frame rate chosen on Devices.
      final next = side.lane(work, showcase.config);
      laneError = null;
      lane = next;
      meter.lane = next;
      notifyListeners();
      try {
        await next.open();
      } catch (error) {
        // Unless the lane tells it itself, and when it is over.
        laneError = next.error.value == null ? error : null;
        notifyListeners();
      }
    }
    final status = showcase.value.status;
    if (_visible &&
        _area == Area.showcase &&
        (status == ZxCameraStatus.closed ||
            (again && status == ZxCameraStatus.failed))) {
      await showcase.open().catchError((_) {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // zx_camera opens by itself when the camera is allowed; the camera
    // plugin is opened anew on the way back from the settings.
    final current = lane;
    if (state == AppLifecycleState.resumed &&
        current?.side == Side.plugin &&
        CameraProblem.of(current?.error.value ?? laneError, null) ==
            CameraProblem.permission) {
      retry();
    }
    final visible =
        state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    if (visible == _visible) return;
    _visible = visible;
    _settle();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    meter.dispose();
    unawaited(lane?.close());
    showcase.dispose();
    super.dispose();
  }
}

/// Gives the [Hub] to the screens.
class HubScope extends InheritedNotifier<Hub> {
  /// Gives [hub] to [child].
  const HubScope({super.key, required Hub hub, required super.child})
    : super(notifier: hub);

  /// The hub, rebuilding [context] when it changes.
  static Hub of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HubScope>()!.notifier!;

  /// The hub, without rebuilding.
  static Hub read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<HubScope>()!.notifier!;
}
