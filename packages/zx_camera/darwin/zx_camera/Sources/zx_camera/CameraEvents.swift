import Foundation

/// Tells Dart what happens, in order. Can be called on any thread.
final class CameraEvents {
  private let api: ZxCameraFlutterApi

  init(_ api: ZxCameraFlutterApi) {
    self.api = api
  }

  func devicesChanged(_ devices: [DeviceMessage]) {
    send { try await $0.devicesChanged(devices: devices) }
  }

  func viewChanged(_ camera: Int64, _ view: ViewMessage) {
    send { try await $0.viewChanged(camera: camera, view: view) }
  }

  func interrupted(_ camera: Int64, _ interruption: InterruptionMessage?) {
    send { try await $0.interrupted(camera: camera, interruption: interruption) }
  }

  func torchChanged(_ camera: Int64, _ on: Bool) {
    send { try await $0.torchChanged(camera: camera, on: on) }
  }

  func failed(_ camera: Int64, _ error: CameraError) {
    send { try await $0.failed(camera: camera, error: error.code, message: error.message) }
  }

  /// Errors mean that nobody listens, as after a hot restart.
  private func send(_ message: @escaping @MainActor (ZxCameraFlutterApi) async throws -> Void) {
    let api = api
    Task { @MainActor in try? await message(api) }
  }
}
