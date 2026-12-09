import AVFoundation

#if os(iOS)
  import Flutter
#else
  import FlutterMacOS
#endif

/// Answers the calls of Dart.
final class CameraHost: ZxCameraHostApi {
  private let textures: FlutterTextureRegistry
  private let events: CameraEvents

  // Of the queue of cameras.

  private var cameras: [Int64: Camera] = [:]
  private var watching: [NSObjectProtocol] = []

  /// Counts the times Dart began anew or went: a camera it was opening then is
  /// not kept.
  private var generation = 0

  init(textures: FlutterTextureRegistry, events: CameraEvents) {
    self.textures = textures
    self.events = events
  }

  /// The engine is gone.
  func detach() {
    try? watchDevices(watch: false)
    Camera.queue.async { self.closeAll() }
  }

  func reset() async throws {
    try await onQueue { self.closeAll() }
  }

  private func closeAll() {
    generation += 1
    cameras.values.forEach { $0.close() }
    cameras = [:]
  }

  func devices() async throws -> [DeviceMessage] {
    try await onQueue { Devices.all().map { $0.message() } }
  }

  func watchDevices(watch: Bool) throws {
    Camera.queue.async { [self] in
      watching.forEach(NotificationCenter.default.removeObserver)
      watching = []
      guard watch else { return }
      for name in [
        AVCaptureDevice.wasConnectedNotification, AVCaptureDevice.wasDisconnectedNotification,
      ] {
        watching.append(
          NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) {
            [events] _ in
            Camera.queue.async {
              events.devicesChanged(Devices.all().map { $0.message() })
            }
          })
      }
      // The system only tells those who have asked.
      _ = Devices.all()
    }
  }

  func checkPermission() throws -> PermissionMessage {
    Permission.check()
  }

  func requestPermission() async throws -> PermissionMessage {
    try await pigeon { try await Permission.request() }
  }

  func openSettings() async throws {
    try await pigeon { try await Permission.openSettings() }
  }

  func open(camera number: Int64, message: OpenMessage) async throws -> OpenedMessage {
    let texture =
      message.preview
      ? PreviewTexture(textures, matchesColors: message.matchPreviewColors) : nil
    let (camera, generation) = try await onQueue {
      (try Camera(number, message, texture: texture, events: self.events), self.generation)
    }
    await MainActor.run {
      texture?.register()
      #if os(iOS)
        camera.followScreen()
      #endif
    }
    return try await onQueue { [self] in
      guard generation == self.generation else {
        camera.abandon()
        throw CameraError(.failed, "The app has begun anew.")
      }
      keep(camera, number)
      camera.begin()
      return camera.opened
    }
  }

  private func keep(_ camera: Camera, _ number: Int64) {
    cameras[number] = camera
    camera.onDisposed = { [weak self] in
      self?.cameras.removeValue(forKey: number)?.close()
    }
  }

  func start(camera number: Int64, controls: ControlsMessage) async throws {
    try await withQueue { (finish: @escaping (Result<Void, Error>) -> Void) in
      guard let camera = self.cameras[number] else {
        finish(.failure(CameraHost.notOpen))
        return
      }
      camera.start(controls, completion: finish)
    }
  }

  func stop(camera: Int64) async throws {
    try await with(camera) { $0.stop() }
  }

  func close(camera: Int64) async throws {
    try await onQueue { self.cameras.removeValue(forKey: camera)?.close() }
  }

  func setFrames(camera: Int64, wanted: Bool) throws {
    Camera.queue.async { self.cameras[camera]?.setFrames(wanted) }
  }

  func setZoom(camera: Int64, zoom: Double) async throws {
    try await with(camera) { try $0.setZoom(zoom) }
  }

  func setTorch(camera: Int64, on: Bool) async throws {
    try await with(camera) { try $0.setTorch(on) }
  }

  func setExposureOffset(camera: Int64, offset: Double) async throws {
    try await with(camera) { try $0.setExposureOffset(offset) }
  }

  func focusAt(camera: Int64, point: PointMessage, lock: Bool) async throws {
    try await with(camera) { try $0.focusAt(point, lock: lock) }
  }

  func resetFocus(camera: Int64) async throws {
    try await with(camera) { try $0.resetFocus() }
  }

  private static let notOpen = CameraError(.failed, "The camera is not open.")

  private func with(_ number: Int64, _ call: @escaping (Camera) throws -> Void) async throws {
    try await onQueue {
      guard let camera = self.cameras[number] else { throw CameraHost.notOpen }
      try call(camera)
    }
  }

  private func onQueue<T>(_ call: @escaping () throws -> T) async throws -> T {
    try await withQueue { finish in finish(Result { try call() }) }
  }

  /// Answers after what Dart was told before.
  private func withQueue<T>(
    _ call: @escaping (_ finish: @escaping (Result<T, Error>) -> Void) -> Void
  ) async throws -> T {
    try await pigeon {
      try await withCheckedThrowingContinuation { continuation in
        Camera.queue.async {
          call { result in
            DispatchQueue.main.async { continuation.resume(with: result) }
          }
        }
      }
    }
  }

  private func pigeon<T>(_ call: () async throws -> T) async throws -> T {
    do {
      return try await call()
    } catch {
      throw CameraError(error).asPigeon
    }
  }
}
