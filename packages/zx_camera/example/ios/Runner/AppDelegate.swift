import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Diagnostics keep the screen on while they run, and free memory between
    // runs (the C heap is freed from Dart, through works_trim).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "Screen") {
      FlutterMethodChannel(name: "zx_camera_example/screen", binaryMessenger: registrar.messenger())
        .setMethodCallHandler { call, result in
          if call.method == "keepOn" {
            UIApplication.shared.isIdleTimerDisabled = call.arguments as? Bool ?? false
            result(nil)
          } else if call.method == "trim" {
            result(nil)
          } else {
            result(FlutterMethodNotImplemented)
          }
        }
    }
  }
}
