import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'zx_camera_pigeon.dart';

/// The platform side of the plugin.
abstract class ZxCameraPlatform extends PlatformInterface {
  /// Constructs a ZxCameraPlatform.
  ZxCameraPlatform() : super(token: _token);

  static final Object _token = Object();

  static ZxCameraPlatform _instance = PigeonZxCamera();

  /// The instance of [ZxCameraPlatform] to use.
  ///
  /// Defaults to [PigeonZxCamera].
  static ZxCameraPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [ZxCameraPlatform] when
  /// they register themselves.
  static set instance(ZxCameraPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// The version of the platform.
  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
