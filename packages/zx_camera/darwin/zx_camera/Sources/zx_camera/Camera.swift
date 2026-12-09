import AVFoundation

/// An open camera. Everything is called on `queue`, unless it says otherwise.
final class Camera {
  /// Of all cameras: turning one on or off takes its time.
  static let queue = DispatchQueue(label: "com.markosyan.zx_camera", qos: .userInitiated)

  /// How long to wait for the first frame. Cameras that have to be connected
  /// take some seconds.
  private static let patience = 15.0

  /// How often a camera goes on by itself when the media services of the
  /// system have begun anew: more often than that, they do not work.
  private static let mostResets = 3

  private let number: Int64
  private let events: CameraEvents
  private let device: AVCaptureDevice
  private let mode: ChosenMode
  private let mirrored: Bool
  private let texture: PreviewTexture?
  private let frames: FrameOutput
  private let session = AVCaptureSession()
  private var observers: [NSObjectProtocol] = []
  private var torchObservation: NSKeyValueObservation?
  private var lensObservation: NSKeyValueObservation?
  #if os(iOS)
    private var rotation: PreviewRotation?
  #endif

  private var size: CMVideoDimensions
  private var degrees = 0

  private var isOn = false
  private var isClosed = false
  private var interruption: InterruptionMessage?

  /// What Dart thinks the torch is.
  private var torch = false

  /// Counts the times it was turned on, to know what is of the one before.
  private var run = 0

  /// How often the media services of the system began anew since it was turned
  /// on.
  private var resets = 0
  private var started: ((Result<Void, Error>) -> Void)?

  /// The core does not want its frames any more.
  var onDisposed: (() -> Void)?

  /// Does not turn the camera on. The texture is not registered yet.
  init(
    _ number: Int64, _ message: OpenMessage, texture: PreviewTexture?, events: CameraEvents
  ) throws {
    guard Permission.check() == .granted else {
      throw CameraError(.permissionDenied)
    }
    guard let core = Core(address: message.functions),
      let coreSession = Core.session(message.session)
    else {
      throw CameraError(.failed, "There is no core.")
    }
    device = try Devices.choose(facing: message.facing, id: message.device)
    mode = try device.choose(message)
    switch message.mirror {
    case .front: mirrored = device.facing == .front
    case .always: mirrored = true
    case .never: mirrored = false
    }
    self.number = number
    self.events = events
    self.texture = texture
    size = mode.format.size
    frames = FrameOutput(
      core: core, session: coreSession, texture: texture, mirrored: mirrored, size: size)
    try configure()
  }

  private func configure() throws {
    let input = try AVCaptureDeviceInput(device: device)
    session.beginConfiguration()
    defer { session.commitConfiguration() }
    guard session.canAddInput(input) else {
      throw CameraError(.failed, "\(device.localizedName) cannot be used.")
    }
    session.addInput(input)
    guard session.canAddOutput(frames.output) else {
      throw CameraError(.failed, "\(device.localizedName) has no frames.")
    }
    session.addOutput(frames.output)
    #if os(iOS)
      session.automaticallyConfiguresApplicationAudioSession = false
      session.automaticallyConfiguresCaptureDeviceForWideColor = false
      session.sessionPreset = .inputPriority
      if #available(iOS 16.0, *), session.isMultitaskingCameraAccessSupported {
        session.isMultitaskingCameraAccessEnabled = true
      }
    #endif
    // Frames as the sensor gives them.
    if let connection = frames.output.connection(with: .video) {
      if connection.isVideoMirroringSupported {
        connection.automaticallyAdjustsVideoMirroring = false
        connection.isVideoMirrored = false
      }
      // Some turn them by default, as the front camera of the iPhone 17 does.
      if #available(iOS 17.0, macOS 14.0, *), connection.videoRotationAngle != 0,
        connection.isVideoRotationAngleSupported(0)
      {
        connection.videoRotationAngle = 0
      }
    }
  }

  /// Once, before anything else: from here on it has to be closed.
  func begin() {
    frames.onSize = { [weak self] size in
      Camera.queue.async { self?.resize(size) }
    }
    frames.onDisposed = { [weak self] in
      Camera.queue.async { self?.onDisposed?() }
    }
    observe(AVCaptureSession.runtimeErrorNotification, session) { camera, notification in
      camera.onError(notification.userInfo?[AVCaptureSessionErrorKey] as? Error)
    }
    observe(AVCaptureDevice.wasDisconnectedNotification, device) { camera, _ in
      camera.fail(CameraError(.disconnected, "\(camera.device.localizedName) was disconnected."))
    }
    #if os(iOS)
      observe(AVCaptureSession.wasInterruptedNotification, session) { camera, notification in
        let reason = notification.userInfo?[AVCaptureSessionInterruptionReasonKey] as? Int
        camera.interrupt(Camera.interruption(reason))
      }
      observe(AVCaptureSession.interruptionEndedNotification, session) { camera, _ in
        camera.expectFrames()
      }
      observe(AVCaptureDevice.subjectAreaDidChangeNotification, device) { camera, _ in
        if camera.isOn { try? camera.resetFocus() }
      }
      // A virtual device that goes over to another lens does not hold the
      // lock of the one before: it is found and locked again with the lens.
      lensObservation = device.observe(\.activePrimaryConstituent) { [weak self] _, _ in
        Camera.queue.async { self?.relock() }
      }
      torchObservation = device.observe(\.isTorchActive) { [weak self] _, _ in
        // Not at once: it changes a little after it was told to.
        Camera.queue.asyncAfter(deadline: .now() + 0.5) { self?.checkTorch() }
      }
    #endif
  }

  #if os(iOS)
    /// Follows the screen. On the main thread.
    @MainActor
    func followScreen() {
      let rotation = PreviewRotation(device, frames.output.connection(with: .video)) {
        [weak self] degrees in
        Camera.queue.async { self?.turn(degrees) }
      }
      let degrees = rotation.degrees
      // Not waited for: the queue may be busy turning a camera on or off. What
      // is asked of it later comes after this.
      Camera.queue.async { [self] in
        self.rotation = rotation
        self.degrees = degrees
        frames.turn(degrees)
      }
    }
  #endif

  /// What it was opened as.
  var opened: OpenedMessage {
    OpenedMessage(device: device.message(format: mode.format), view: view)
  }

  private var view: ViewMessage {
    ViewMessage(
      width: Int64(size.width), height: Int64(size.height), rotation: Int64(degrees),
      mirrored: mirrored, texture: texture?.id, textureRotation: Int64(degrees),
      textureMirrored: mirrored)
  }

  private func turn(_ degrees: Int) {
    guard !isClosed, degrees != self.degrees else { return }
    self.degrees = degrees
    frames.turn(degrees)
    events.viewChanged(number, view)
  }

  private func resize(_ size: CMVideoDimensions) {
    guard !isClosed else { return }
    self.size = size
    events.viewChanged(number, view)
  }

  // On and off.

  /// Calls `completion` when frames come, or when there is something in their
  /// way.
  func start(_ controls: ControlsMessage, completion: @escaping (Result<Void, Error>) -> Void) {
    run += 1
    let run = run
    isOn = true
    interruption = nil
    torch = false
    resets = 0
    started = completion
    do {
      frames.start(clock: clock) { [weak self] in
        Camera.queue.async { self?.onFrames(run) }
      }
      // A session does not change the format of a device that is locked.
      try device.lockForConfiguration()
      if device.activeFormat != mode.format {
        device.activeFormat = mode.format
      }
      device.activeVideoMinFrameDuration = mode.shortest
      device.activeVideoMaxFrameDuration = mode.longest
      apply { try setZoom(controls.zoom) }
      apply { try setExposureOffset(controls.exposureOffset) }
      session.startRunning()
      device.unlockForConfiguration()
    } catch {
      finishStart(.failure(CameraError(error)))
      return
    }
    apply { try setTorch(controls.torch) }
    // A device keeps its focus from one session to the next, and from one
    // camera of the app to the next.
    if let focus = controls.focus {
      apply { try focusAt(focus) }
    } else {
      apply { try resetFocus() }
    }
    // A lock waits for the frames: one given before them does not last.
    lockOnFrames = controls.lockFocus ? controls.focus : nil
    #if os(iOS)
      if started != nil, session.isInterrupted, interruption == nil {
        // Waits for its notification, which says why.
        Camera.queue.asyncAfter(deadline: .now() + 1) { [weak self] in
          guard let self, self.run == run, self.started != nil, self.session.isInterrupted else {
            return
          }
          self.interrupt(.inUse)
        }
      }
    #endif
    Camera.queue.asyncAfter(deadline: .now() + Camera.patience) { [weak self] in
      guard let self, self.run == run, self.started != nil else { return }
      self.finishStart(.failure(CameraError(.failed, "The camera delivers no frames.")))
    }
  }

  private var clock: CMClock? {
    if #available(iOS 15.4, macOS 12.3, *) { return session.synchronizationClock }
    return session.masterClock
  }

  /// It runs without what it refuses.
  private func apply(_ control: () throws -> Void) {
    try? control()
  }

  private func finishStart(_ result: Result<Void, Error>) {
    guard let started else { return }
    self.started = nil
    if case .failure = result { turnOff() }
    started(result)
  }

  func stop() {
    turnOff()
    finishStart(.success(()))
  }

  /// The preview needs the frames output: it stays, and only the core gets no
  /// frames.
  func setFrames(_ wanted: Bool) {
    frames.want(wanted)
  }

  private func turnOff() {
    isOn = false
    interruption = nil
    run += 1
    frames.stop()
    if session.isRunning { session.stopRunning() }
  }

  func close() {
    guard !isClosed else { return }
    isClosed = true
    observers.forEach(NotificationCenter.default.removeObserver)
    observers = []
    torchObservation = nil
    lensObservation = nil
    turnOff()
    frames.end()
    finishStart(.success(()))
    letGo()
  }

  /// Instead of `close`, of a camera that was not begun and will not be: Dart,
  /// which was not told that it is open, still has the session of the core.
  func abandon() {
    isClosed = true
    letGo()
  }

  /// Of what the main thread has of it.
  private func letGo() {
    texture?.unregister()
    #if os(iOS)
      if let rotation {
        self.rotation = nil
        DispatchQueue.main.async { rotation.end() }
      }
    #endif
  }

  // What happens to it.

  private func observe(
    _ name: Notification.Name, _ object: Any,
    _ handle: @escaping (Camera, Notification) -> Void
  ) {
    observers.append(
      NotificationCenter.default.addObserver(forName: name, object: object, queue: nil) {
        [weak self] notification in
        Camera.queue.async {
          if let self, !self.isClosed { handle(self, notification) }
        }
      })
  }

  private func onFrames(_ run: Int) {
    guard isOn, run == self.run else { return }
    if interruption != nil {
      interruption = nil
      events.interrupted(number, nil)
    }
    if let point = lockOnFrames {
      lockOnFrames = nil
      apply { try focusAt(point, lock: true) }
    }
    finishStart(.success(()))
  }

  /// The point to lock focus and exposure on when the frames of a start come.
  private var lockOnFrames: PointMessage?

  /// The point focus and exposure are locked on.
  private var lockedAt: PointMessage?

  private func relock() {
    guard isOn, interruption == nil, let point = lockedAt else { return }
    apply { try focusAt(point, lock: true) }
  }

  private func expectFrames() {
    guard isOn else { return }
    let run = run
    frames.expect { [weak self] in
      Camera.queue.async { self?.onFrames(run) }
    }
  }

  private func interrupt(_ interruption: InterruptionMessage?) {
    guard isOn, let interruption else { return }
    if interruption != self.interruption {
      self.interruption = interruption
      torch = false
      events.interrupted(number, interruption)
    }
    // Also frames that were on their way do not end it.
    frames.expect {}
    finishStart(.success(()))
  }

  private func onError(_ error: Error?) {
    guard isOn else { return }
    #if os(iOS)
      switch (error as? AVError)?.code {
      case .mediaServicesWereReset? where resets < Camera.mostResets:
        resets += 1
        session.startRunning()
        return
      case .deviceIsNotAvailableInBackground?:
        interrupt(.background)
        return
      default: break
      }
    #endif
    fail(error.map { CameraError($0) } ?? CameraError(.failed))
  }

  /// Nothing comes of it any more until Dart closes it.
  private func fail(_ error: CameraError) {
    if started != nil {
      finishStart(.failure(error))
    } else {
      turnOff()
      events.failed(number, error)
    }
  }

  // Controls. Not part of Dart's limits, which it keeps itself.

  func setZoom(_ zoom: Double) throws {
    #if os(iOS)
      try configureDevice {
        let factor = CGFloat(zoom * device.mainZoomFactor)
        device.videoZoomFactor = min(
          max(factor, device.minAvailableVideoZoomFactor), device.maxAvailableVideoZoomFactor)
      }
    #endif
  }

  func setTorch(_ on: Bool) throws {
    #if os(iOS)
      guard device.hasTorch else { return }
      try configureDevice {
        guard device.isTorchModeSupported(on ? .on : .off) else {
          throw CameraError(.unsupported)
        }
        if on && !device.isTorchAvailable {
          throw CameraError(.failed, "The torch is not available now.")
        }
        device.torchMode = on ? .on : .off
        torch = on
      }
    #endif
  }

  func setExposureOffset(_ offset: Double) throws {
    #if os(iOS)
      try configureDevice {
        let bias = min(max(Float(offset), device.minExposureTargetBias), device.maxExposureTargetBias)
        device.setExposureTargetBias(bias)
      }
    #endif
  }

  /// Until the scene changes, where the system tells. With `lock`, until the next call of this or
  /// of resetFocus: focus and exposure are found once and then locked, and the scene is not
  /// watched.
  func focusAt(_ point: PointMessage, lock: Bool = false) throws {
    lockOnFrames = nil
    lockedAt = lock ? point : nil
    try aim(
      CGPoint(x: point.x, y: point.y), focus: .autoFocus,
      exposure: lock ? .autoExpose : .continuousAutoExposure, watching: !lock)
  }

  func resetFocus() throws {
    lockOnFrames = nil
    lockedAt = nil
    try aim(
      CGPoint(x: 0.5, y: 0.5), focus: .continuousAutoFocus, exposure: .continuousAutoExposure,
      watching: false)
  }

  private func aim(
    _ point: CGPoint, focus: AVCaptureDevice.FocusMode, exposure: AVCaptureDevice.ExposureMode,
    watching: Bool
  ) throws {
    try configureDevice {
      if device.isFocusPointOfInterestSupported { device.focusPointOfInterest = point }
      let modes: [AVCaptureDevice.FocusMode] = [focus, .continuousAutoFocus]
      if let mode = modes.first(where: device.isFocusModeSupported) { device.focusMode = mode }
      if device.isExposurePointOfInterestSupported { device.exposurePointOfInterest = point }
      let exposures: [AVCaptureDevice.ExposureMode] = [exposure, .continuousAutoExposure]
      if let mode = exposures.first(where: device.isExposureModeSupported) {
        device.exposureMode = mode
      }
      #if os(iOS)
        device.isSubjectAreaChangeMonitoringEnabled = watching
      #endif
    }
  }

  private func configureDevice(_ change: () throws -> Void) throws {
    try device.lockForConfiguration()
    defer { device.unlockForConfiguration() }
    try change()
  }

  #if os(iOS)
    private func checkTorch() {
      guard isOn, interruption == nil, started == nil, device.isTorchActive != torch else {
        return
      }
      torch = device.isTorchActive
      events.torchChanged(number, torch)
    }

    /// Nil: not one of the camera.
    private static func interruption(_ reason: Int?) -> InterruptionMessage? {
      switch reason.flatMap(AVCaptureSession.InterruptionReason.init(rawValue:)) {
      case .videoDeviceNotAvailableInBackground?: return .background
      case .audioDeviceInUseByAnotherClient?: return nil
      case .videoDeviceNotAvailableWithMultipleForegroundApps?: return .multitasking
      case .videoDeviceNotAvailableDueToSystemPressure?: return .systemPressure
      default: return .inUse
      }
    }
  #endif
}
