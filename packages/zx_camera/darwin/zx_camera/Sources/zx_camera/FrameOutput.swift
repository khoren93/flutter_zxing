import AVFoundation

/// Passes the frames of a camera to the core and to the preview.
final class FrameOutput: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
  /// The most buffers that the tasks of an app hold: the camera stops without a
  /// few of its own.
  private static let maxFrames: Int32 = 6

  let output = AVCaptureVideoDataOutput()

  private let core: Core
  private let session: Core.Session
  private let texture: PreviewTexture?
  private let colors = PreviewColors()
  private let mirrored: Bool

  /// Where frames come, and the session ends.
  private let queue = DispatchQueue(label: "com.markosyan.zx_camera.frames", qos: .userInteractive)

  // Of the queue.

  private var clock: CMClock?
  private var rotation = 0
  private var size: CMVideoDimensions
  private var isOn = false
  private var isEnded = false
  private var isRefusalTold = false
  private var onFirst: (() -> Void)?

  /// Whether a task wants frames: only then they go to the core.
  private var wanted = true

  #if os(macOS)
    /// Held while tasks are given frames: see `keepPace`.
    private var activity: NSObjectProtocol?
  #endif

  /// The frames have another size than the format. On the queue, like the next.
  var onSize: ((CMVideoDimensions) -> Void)?

  /// The core does not want frames any more.
  var onDisposed: (() -> Void)?

  init(
    core: Core, session: Core.Session, texture: PreviewTexture?, mirrored: Bool,
    size: CMVideoDimensions
  ) {
    self.core = core
    self.session = session
    self.texture = texture
    self.mirrored = mirrored
    self.size = size
    super.init()
    var settings: [String: Any] = [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
    ]
    #if os(macOS)
      settings[kCVPixelBufferMetalCompatibilityKey as String] = true
      // Flutter takes all frames to be of this one.
      settings[AVVideoColorPropertiesKey] = [
        AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
        AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
        AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_601_4,
      ]
    #endif
    output.videoSettings = settings
    output.alwaysDiscardsLateVideoFrames = true
    output.setSampleBufferDelegate(self, queue: queue)
  }

  /// Frames are wanted. Calls `onFirst` once, on the queue of frames.
  func start(clock: CMClock?, onFirst: @escaping () -> Void) {
    queue.sync {
      self.clock = clock
      self.onFirst = onFirst
      isOn = true
      core.start(session, maxFrames: FrameOutput.maxFrames)
      keepPace()
    }
  }

  /// Calls `onFirst` when a frame comes after now.
  func expect(onFirst: @escaping () -> Void) {
    queue.async { self.onFirst = onFirst }
  }

  /// No frames any more.
  func stop() {
    queue.sync {
      onFirst = nil
      if isOn {
        isOn = false
        core.stop(session)
      }
      keepPace()
    }
  }

  /// The last call.
  func end() {
    output.setSampleBufferDelegate(nil, queue: nil)
    queue.sync {
      isOn = false
      onFirst = nil
      if !isEnded {
        isEnded = true
        core.end(session)
      }
      keepPace()
    }
  }

  func turn(_ degrees: Int) {
    queue.async { self.rotation = degrees }
  }

  func want(_ wanted: Bool) {
    queue.async {
      self.wanted = wanted
      self.keepPace()
    }
  }

  /// A Mac slows down an app whose windows nobody sees, after most of a minute,
  /// and a third of the frames are lost on their way to it. While tasks are
  /// given frames, the system is told that they are needed on time. On the
  /// queue.
  private func keepPace() {
    #if os(macOS)
      let needed = isOn && wanted
      if needed, activity == nil {
        activity = ProcessInfo.processInfo.beginActivity(
          options: [.userInitiatedAllowingIdleSystemSleep, .latencyCritical],
          reason: "A camera gives its frames to the tasks of the app.")
      } else if !needed, let held = activity {
        ProcessInfo.processInfo.endActivity(held)
        activity = nil
      }
    #endif
  }

  func captureOutput(
    _ output: AVCaptureOutput, didOutput sample: CMSampleBuffer,
    from connection: AVCaptureConnection
  ) {
    guard isOn, let pixels = CMSampleBufferGetImageBuffer(sample) else { return }
    let now = CMVideoDimensions(
      width: Int32(CVPixelBufferGetWidth(pixels)), height: Int32(CVPixelBufferGetHeight(pixels)))
    if now.width != size.width || now.height != size.height {
      size = now
      onSize?(now)
    }
    // A copy for the preview waits until the processors have the frame.
    let copiesForPreview = texture?.matchesColors == true && PreviewColors.isBt709(pixels)
    if !copiesForPreview { texture?.show(pixels) }
    let disposed: Bool
    if wanted {
      let result = core.submit(
        session, pixels, timeNs: time(of: sample), rotation: rotation, mirrored: mirrored)
      disposed = result == .disposed
      if result == .refused, !isRefusalTold {
        isRefusalTold = true
        NSLog(
          "zx_camera: the camera gives frames that cannot be read: format %x.",
          CVPixelBufferGetPixelFormatType(pixels))
      }
    } else {
      // Nothing for the core, which still tells whether it is gone.
      disposed = core.isDisposed(session)
    }
    if copiesForPreview { texture?.show(colors.forPreview(pixels)) }
    if disposed {
      isOn = false
      keepPace()
      onDisposed?()
    }
    if let onFirst {
      self.onFirst = nil
      onFirst()
    }
  }

  /// On the clock of the core, that of the system.
  private func time(of sample: CMSampleBuffer) -> Int64 {
    var time = CMSampleBufferGetPresentationTimeStamp(sample)
    let host = CMClockGetHostTimeClock()
    if let clock, clock !== host {
      time = CMSyncConvertTime(time, from: clock, to: host)
    }
    guard time.isNumeric else { return 0 }
    return CMTimeConvertScale(time, timescale: 1_000_000_000, method: .default).value
  }
}
