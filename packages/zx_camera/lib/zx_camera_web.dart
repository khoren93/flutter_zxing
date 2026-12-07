import 'package:flutter_web_plugins/flutter_web_plugins.dart';

import 'src/web/wasm_core.dart';

/// The web side of the plugin.
abstract final class ZxCameraWeb {
  /// Registers the plugin, and loads the image conversion of the core, so
  /// that it is there by the time the first frame is.
  static void registerWith(Registrar registrar) {
    WasmCore.load().ignore();
  }
}
