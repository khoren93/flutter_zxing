import AVFoundation

/// An error with a code that Dart knows.
struct CameraError: Error {
  let code: ErrorMessage
  let message: String?

  init(_ code: ErrorMessage, _ message: String? = nil) {
    self.code = code
    self.message = message
  }

  /// Of an error of the system.
  init(_ error: Error) {
    if let error = error as? CameraError {
      self = error
      return
    }
    let code: ErrorMessage
    switch (error as? AVError)?.code {
    case .applicationIsNotAuthorizedToUseDevice?: code = .permissionDenied
    case .deviceWasDisconnected?, .deviceNotConnected?: code = .disconnected
    default: code = .failed
    }
    self.init(code, "\(error)")
  }

  /// As Dart receives it.
  var asPigeon: PigeonError {
    PigeonError(code: "\(code)", message: message, details: nil)
  }
}
