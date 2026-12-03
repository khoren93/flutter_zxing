import 'package:flutter/foundation.dart';

import 'src/messages.g.dart';
import 'zx_camera_platform_interface.dart';

/// An implementation of [ZxCameraPlatform] that uses Pigeon, for
/// non-web platforms.
class PigeonZxCamera extends ZxCameraPlatform {
  /// Creates a new plugin implementation instance.
  PigeonZxCamera({@visibleForTesting ZxCameraPluginApi? api})
    : _hostApi = api ?? ZxCameraPluginApi();

  final ZxCameraPluginApi _hostApi;

  @override
  Future<String?> getPlatformVersion() async {
    return _hostApi.getPlatformVersion();
  }
}
