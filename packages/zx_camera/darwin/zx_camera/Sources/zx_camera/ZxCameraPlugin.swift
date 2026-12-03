#if os(iOS)
import Flutter
#elseif os(macOS)
import FlutterMacOS
#endif

/// Does nothing yet.
public class ZxCameraPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {}
}
