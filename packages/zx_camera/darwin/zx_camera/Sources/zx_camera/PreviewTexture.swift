import CoreVideo

#if os(iOS)
  import Flutter
#else
  import FlutterMacOS
#endif

/// The last frame, for Flutter to draw.
final class PreviewTexture: NSObject, FlutterTexture {
  private let registry: FlutterTextureRegistry
  private let lock = NSLock()
  private var latest: CVPixelBuffer?
  private var isTold = false

  /// Its number, when it has been registered.
  private(set) var id: Int64 = 0

  /// Whether it shows frames of BT.709 as copies in BT.601: see PreviewColors.
  let matchesColors: Bool

  init(_ registry: FlutterTextureRegistry, matchesColors: Bool) {
    self.registry = registry
    self.matchesColors = matchesColors
  }

  @MainActor
  func register() {
    id = registry.register(self)
  }

  func unregister() {
    DispatchQueue.main.async { [self] in
      registry.unregisterTexture(id)
      lock.lock()
      latest = nil
      lock.unlock()
    }
  }

  /// Draws a frame, on any thread.
  func show(_ pixels: CVPixelBuffer) {
    lock.lock()
    latest = pixels
    let tell = !isTold
    isTold = true
    lock.unlock()
    // A busy main thread is told once, of the latest one.
    if tell {
      DispatchQueue.main.async { [self] in
        lock.lock()
        isTold = false
        lock.unlock()
        registry.textureFrameAvailable(id)
      }
    }
  }

  func copyPixelBuffer() -> Unmanaged<CVPixelBuffer>? {
    lock.lock()
    defer { lock.unlock() }
    return latest.map { Unmanaged.passRetained($0) }
  }
}
