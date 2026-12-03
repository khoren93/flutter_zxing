#if os(iOS)
  import Flutter
#elseif os(macOS)
  import FlutterMacOS
#endif

/// The cameras of iOS and macOS.
public class ZxCameraPlugin: NSObject, FlutterPlugin {
  private let host: CameraHost

  private init(_ host: CameraHost) {
    self.host = host
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    #if os(iOS)
      let messenger = registrar.messenger()
      let textures = registrar.textures()
    #else
      let messenger = registrar.messenger
      let textures = registrar.textures
    #endif
    let host = CameraHost(
      textures: textures, events: CameraEvents(ZxCameraFlutterApi(binaryMessenger: messenger)))
    ZxCameraHostApiSetup.setUp(binaryMessenger: messenger, api: host)
    registrar.publish(ZxCameraPlugin(host))
  }

  #if os(iOS)
    public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
      ZxCameraHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: nil)
      host.detach()
    }
  #endif
}
