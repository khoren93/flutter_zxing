import CoreVideo

/// The functions of the core, which Dart passes: a zxc_platform of src/zxc.h.
struct Core {
  typealias Session = UnsafeMutableRawPointer

  enum Submitted: Int32 {
    case ok = 0
    /// Nobody wants frames of the session any more.
    case disposed = 1
    /// The buffer is not one of a frame.
    case refused = 2
  }

  private typealias Start = @convention(c) (Session, Int32) -> Void
  private typealias Stop = @convention(c) (Session) -> Void
  private typealias Submit =
    @convention(c) (Session, UnsafeMutableRawPointer, Int64, Int32, Int32) -> Int32
  private typealias IsDisposed = @convention(c) (Session) -> Bool

  private let functions: UnsafePointer<UnsafeRawPointer>

  init?(address: Int64) {
    guard let functions = UnsafePointer<UnsafeRawPointer>(bitPattern: Int(address)) else {
      return nil
    }
    self.functions = functions
  }

  /// The address of a session of the core.
  static func session(_ address: Int64) -> Session? {
    Session(bitPattern: Int(address))
  }

  func start(_ session: Session, maxFrames: Int32) {
    unsafeBitCast(functions[0], to: Start.self)(session, maxFrames)
  }

  func stop(_ session: Session) {
    unsafeBitCast(functions[1], to: Stop.self)(session)
  }

  func end(_ session: Session) {
    unsafeBitCast(functions[2], to: Stop.self)(session)
  }

  func submit(
    _ session: Session, _ pixels: CVPixelBuffer, timeNs: Int64, rotation: Int, mirrored: Bool
  ) -> Submitted {
    let result = unsafeBitCast(functions[3], to: Submit.self)(
      session, Unmanaged.passUnretained(pixels).toOpaque(), timeNs, Int32(rotation),
      mirrored ? 1 : 0)
    return Submitted(rawValue: result) ?? .refused
  }

  /// Whether nobody wants frames of the session any more, as `submit` tells.
  func isDisposed(_ session: Session) -> Bool {
    unsafeBitCast(functions[4], to: IsDisposed.self)(session)
  }
}
