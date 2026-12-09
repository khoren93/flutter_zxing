import AVFoundation

/// The cameras of the device.
enum Devices {
  /// The system's default one first.
  static func all() -> [AVCaptureDevice] {
    #if os(iOS)
      var found = [back, front].compactMap { $0 }
      if #available(iOS 17.0, *) {
        found += discover([.external])
      }
      return found
    #else
      var types: [AVCaptureDevice.DeviceType] = [.builtInWideAngleCamera]
      if #available(macOS 14.0, *) {
        types += [.external, .continuityCamera]
      } else {
        types.append(.externalUnknown)
      }
      var found = discover(types)
      if let first = AVCaptureDevice.default(for: .video),
        let index = found.firstIndex(of: first)
      {
        found.insert(found.remove(at: index), at: 0)
      }
      return found
    #endif
  }

  /// The one that was asked for.
  static func choose(facing: FacingMessage?, id: String?) throws -> AVCaptureDevice {
    if let id {
      guard let device = AVCaptureDevice(uniqueID: id), device.hasMediaType(.video) else {
        throw CameraError(.notFound, "There is no camera \(id).")
      }
      return device
    }
    let devices = all()
    guard let device = devices.first(where: { $0.facing == facing }) ?? devices.first else {
      throw CameraError(.notFound, "There is no camera.")
    }
    return device
  }

  private static func discover(
    _ types: [AVCaptureDevice.DeviceType], _ position: AVCaptureDevice.Position = .unspecified
  ) -> [AVCaptureDevice] {
    AVCaptureDevice.DiscoverySession(deviceTypes: types, mediaType: .video, position: position)
      .devices
  }

  #if os(iOS)
    /// All back lenses as one camera, which changes between them by itself.
    private static var back: AVCaptureDevice? {
      first(
        [
          .builtInTripleCamera, .builtInDualWideCamera, .builtInDualCamera,
          .builtInWideAngleCamera,
        ], .back)
    }

    private static var front: AVCaptureDevice? {
      first([.builtInWideAngleCamera, .builtInUltraWideCamera], .front)
    }

    private static func first(
      _ types: [AVCaptureDevice.DeviceType], _ position: AVCaptureDevice.Position
    ) -> AVCaptureDevice? {
      let found = discover(types, position)
      return types.lazy.compactMap { type in found.first { $0.deviceType == type } }.first
    }
  #endif
}

extension AVCaptureDevice {
  var facing: FacingMessage {
    #if os(macOS)
      // Above the screen, whatever position it says it has.
      if deviceType == .builtInWideAngleCamera { return .front }
    #endif
    switch position {
    case .back: return .back
    case .front: return .front
    default: return .external
    }
  }

  /// The formats with frames of 8 bits: the output converts the others to them.
  var usableFormats: [Format] {
    #if os(iOS)
      return formats.filter { $0.pixelType.map(biPlanar.contains) ?? false }
    #else
      return formats.filter { !$0.videoSupportedFrameRateRanges.isEmpty }
    #endif
  }

  /// The zoom factor of the main lens's whole view, the zoom 1 of Dart.
  var mainZoomFactor: Double {
    #if os(iOS)
      guard
        let index = constituentDevices.firstIndex(where: {
          $0.deviceType == .builtInWideAngleCamera
        }), index > 0, index <= virtualDeviceSwitchOverVideoZoomFactors.count
      else { return 1 }
      return virtualDeviceSwitchOverVideoZoomFactors[index - 1].doubleValue
    #else
      return 1
    #endif
  }

  /// As Dart knows it, in one of its formats, or in the best.
  func message(format: Format? = nil) -> DeviceMessage {
    var message = DeviceMessage(
      id: uniqueID, name: localizedName, facing: facing, modes: modes, minZoom: 1, maxZoom: 1,
      lensZooms: [1], hasTorch: false, canFocus: isFocusPointOfInterestSupported,
      // Focus found once is locked.
      canLockFocus: isFocusPointOfInterestSupported && isFocusModeSupported(.autoFocus),
      minExposureOffset: 0, maxExposureOffset: 0)
    #if os(iOS)
      let main = mainZoomFactor
      let formats = format.map { [$0] } ?? usableFormats
      message.minZoom = 1 / main
      message.maxZoom = max(1, Double(formats.map(\.videoMaxZoomFactor).max() ?? 1) / main)
      message.lensZooms = ([1] + virtualDeviceSwitchOverVideoZoomFactors.map(\.doubleValue))
        .map { $0 / main }
      message.hasTorch = hasTorch
      message.minExposureOffset = Double(minExposureTargetBias)
      message.maxExposureOffset = Double(maxExposureTargetBias)
    #endif
    return message
  }

  /// One for each size, the largest first.
  private var modes: [ModeMessage] {
    var modes: [ModeMessage] = []
    for format in usableFormats {
      let size = format.size
      let ranges = format.videoSupportedFrameRateRanges
      guard let low = ranges.map(\.minFrameRate).min(), let high = ranges.map(\.maxFrameRate).max()
      else { continue }
      if let index = modes.firstIndex(where: {
        $0.width == size.width && $0.height == size.height
      }) {
        modes[index].minFrameRate = min(modes[index].minFrameRate, low)
        modes[index].maxFrameRate = max(modes[index].maxFrameRate, high)
      } else {
        modes.append(
          ModeMessage(
            width: Int64(size.width), height: Int64(size.height), minFrameRate: low,
            maxFrameRate: high))
      }
    }
    return modes.sorted { $0.width * $0.height > $1.width * $1.height }
  }

  /// The closest format to what was asked for, and how fast.
  func choose(_ message: OpenMessage) throws -> ChosenMode {
    let formats = usableFormats
    let candidates = formats.map { format in
      ModeCandidate(
        width: Int(format.size.width), height: Int(format.size.height),
        rates: format.videoSupportedFrameRateRanges.map { $0.minFrameRate...$0.maxFrameRate },
        fieldOfView: format.shownAngle, isBinned: format.isBinned,
        isNative: format.pixelType == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange)
    }
    let low = min(message.minFrameRate, message.maxFrameRate)
    guard message.width > 0, message.height > 0, low.isFinite, message.maxFrameRate.isFinite,
      let choice = ModeChoice(
        of: candidates, width: Int(message.width), height: Int(message.height),
        rate: low...message.maxFrameRate)
    else {
      throw CameraError(.unsupported, "\(localizedName) has no frames of this kind.")
    }
    let format = formats[choice.index]
    let range = format.videoSupportedFrameRateRanges[choice.rateIndex]
    return ChosenMode(
      format: format, shortest: range.duration(of: choice.maxRate),
      longest: range.duration(of: choice.minRate))
  }
}

/// A format, and the time from a frame to the next in it.
struct ChosenMode {
  let format: AVCaptureDevice.Format
  let shortest: CMTime
  let longest: CMTime
}

private let biPlanar: Set<OSType> = [
  kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
  kCVPixelFormatType_420YpCbCr8BiPlanarFullRange,
]

extension AVCaptureDevice.Format {
  var size: CMVideoDimensions { CMVideoFormatDescriptionGetDimensions(formatDescription) }

  fileprivate var pixelType: OSType? { CMFormatDescriptionGetMediaSubType(formatDescription) }

  fileprivate var isBinned: Bool {
    #if os(iOS)
      return isVideoBinned
    #else
      return false
    #endif
  }

  fileprivate var shownAngle: Double {
    #if os(iOS)
      return Double(videoFieldOfView)
    #else
      return 0
    #endif
  }
}

extension AVFrameRateRange {
  /// Exactly its limits at them: a camera throws at what is outside by a hair.
  fileprivate func duration(of rate: Double) -> CMTime {
    if rate >= maxFrameRate - 0.1 { return minFrameDuration }
    if rate <= minFrameRate + 0.1 { return maxFrameDuration }
    return CMTime(seconds: 1 / rate, preferredTimescale: 600_000)
  }
}
