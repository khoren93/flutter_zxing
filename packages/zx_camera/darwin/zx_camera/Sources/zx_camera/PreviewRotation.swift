import AVFoundation

#if os(iOS)
  import UIKit

  /// How far frames have to be turned clockwise to be upright on the screen.
  @MainActor
  final class PreviewRotation {
    private let device: AVCaptureDevice
    private let connection: AVCaptureConnection?
    private let onChange: (Int) -> Void
    private var last: Int
    private var observations: [Any] = []

    /// In the window, invisible: the system tells how to turn what is in it.
    private let layer = CALayer()

    init(
      _ device: AVCaptureDevice, _ connection: AVCaptureConnection?,
      onChange: @escaping (Int) -> Void
    ) {
      self.device = device
      self.connection = connection
      self.onChange = onChange
      last = 0
      if #available(iOS 17.0, *) {
        PreviewRotation.window?.layer.addSublayer(layer)
        let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: layer)
        last = PreviewRotation.quarter(coordinator.videoRotationAngleForHorizonLevelPreview)
        observations.append(
          coordinator.observe(\.videoRotationAngleForHorizonLevelPreview) { [weak self] now, _ in
            let angle = now.videoRotationAngleForHorizonLevelPreview
            DispatchQueue.main.async { self?.set(PreviewRotation.quarter(angle)) }
          })
        // The observation does not keep it.
        observations.append(coordinator)
      } else {
        last = turned
        UIDevice.current.beginGeneratingDeviceOrientationNotifications()
        observations.append(
          NotificationCenter.default.addObserver(
            forName: UIDevice.orientationDidChangeNotification, object: nil, queue: .main
          ) { [weak self] _ in
            // The interface turns after the device.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
              MainActor.assumeIsolated {
                guard let self else { return }
                self.set(self.turned)
              }
            }
          })
      }
    }

    /// Now.
    var degrees: Int { last }

    func end() {
      // The coordinator takes its own layer out of [layer] when it goes, and
      // does not keep [layer]: it has to go here, while [layer] is there, and
      // not in an autorelease pool after this one is gone.
      autoreleasepool {
        if #available(iOS 17.0, *) {
          for case let observation as NSKeyValueObservation in observations {
            observation.invalidate()
          }
        } else {
          observations.forEach(NotificationCenter.default.removeObserver)
          UIDevice.current.endGeneratingDeviceOrientationNotifications()
        }
        observations = []
      }
      layer.removeFromSuperlayer()
    }

    private func set(_ degrees: Int) {
      if degrees != last && !observations.isEmpty {
        last = degrees
        onChange(degrees)
      }
    }

    private static var window: UIWindow? {
      let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
      return scene?.windows.first { $0.isKeyWindow } ?? scene?.windows.first
    }

    private static func quarter(_ angle: CGFloat) -> Int {
      ((Int((angle / 90).rounded()) % 4 + 4) % 4) * 90
    }

    /// Before iOS 17: from how the sensor is built in, and how the interface is
    /// turned.
    private var turned: Int {
      guard let sensor = connection?.videoOrientation,
        let interface = PreviewRotation.window?.windowScene?.interfaceOrientation,
        interface != .unknown, let screen = AVCaptureVideoOrientation(rawValue: interface.rawValue)
      else { return last }
      let difference = PreviewRotation.angle(screen) - PreviewRotation.angle(sensor)
      return ((device.position == .front ? -difference : difference) + 360) % 360
    }

    private static func angle(_ orientation: AVCaptureVideoOrientation) -> Int {
      switch orientation {
      case .portrait: return 90
      case .landscapeLeft: return 180
      case .portraitUpsideDown: return 270
      default: return 0
      }
    }
  }
#endif
