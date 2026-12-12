import CoreVideo
import VideoToolbox

/// Flutter draws a YUV texture with the BT.601 matrix, whatever the frame's label says. Frames of
/// BT.709, on iPhones those of HD and more, would show saturated colors dull: red 229 instead of
/// 250. The preview gets a copy of those in BT.601, made by the system on the GPU; the frames of
/// the processors are left as they are. Frames of BT.601 are shown as they are, and so is
/// everything on iOS 15, which has no transfer session.
///
/// For a preview that matches colors: `ZxCameraConfig.matchPreviewColors`. On the queue of the
/// frames.
final class PreviewColors {
  /// A VTPixelTransferSession.
  private var session: AnyObject?
  private var pool: CVPixelBufferPool?
  private var poolFormat: (OSType, Int, Int) = (0, 0, 0)

  /// What the preview shows of `pixels`, which `isBt709` has found to be of BT.709: a copy in
  /// BT.601, or they themselves if there can be none.
  func forPreview(_ pixels: CVPixelBuffer) -> CVPixelBuffer {
    guard #available(iOS 16, macOS 13, *) else { return pixels }
    return copy(pixels) ?? pixels
  }

  /// Whether the preview would show `pixels` with other colors than they have.
  static func isBt709(_ pixels: CVPixelBuffer) -> Bool {
    guard #available(iOS 16, macOS 13, *),
      let matrix = CVBufferCopyAttachment(pixels, kCVImageBufferYCbCrMatrixKey, nil)
    else { return false }
    return CFEqual(matrix, kCVImageBufferYCbCrMatrix_ITU_R_709_2)
  }

  @available(iOS 16, macOS 13, *)
  private func copy(_ pixels: CVPixelBuffer) -> CVPixelBuffer? {
    guard let session = (session as! VTPixelTransferSession?) ?? makeSession(),
      let pool = poolFor(pixels)
    else { return nil }
    var copy: CVPixelBuffer?
    guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &copy) == kCVReturnSuccess, let copy,
      VTPixelTransferSessionTransferImage(session, from: pixels, to: copy) == noErr
    else { return nil }
    return copy
  }

  @available(iOS 16, macOS 13, *)
  private func makeSession() -> VTPixelTransferSession? {
    var made: VTPixelTransferSession?
    guard VTPixelTransferSessionCreate(allocator: nil, pixelTransferSessionOut: &made) == noErr,
      let made
    else { return nil }
    let properties: [CFString: CFString] = [
      kVTPixelTransferPropertyKey_DestinationYCbCrMatrix: kCVImageBufferYCbCrMatrix_ITU_R_601_4,
      kVTPixelTransferPropertyKey_DestinationColorPrimaries:
        kCVImageBufferColorPrimaries_ITU_R_709_2,
      kVTPixelTransferPropertyKey_DestinationTransferFunction:
        kCVImageBufferTransferFunction_ITU_R_709_2,
    ]
    for (key, value) in properties {
      VTSessionSetProperty(made, key: key, value: value)
    }
    session = made
    return made
  }

  private func poolFor(_ pixels: CVPixelBuffer) -> CVPixelBufferPool? {
    let format = (
      CVPixelBufferGetPixelFormatType(pixels), CVPixelBufferGetWidth(pixels),
      CVPixelBufferGetHeight(pixels)
    )
    if let pool, poolFormat == format { return pool }
    let attributes: [CFString: Any] = [
      kCVPixelBufferPixelFormatTypeKey: format.0,
      kCVPixelBufferWidthKey: format.1,
      kCVPixelBufferHeightKey: format.2,
      kCVPixelBufferIOSurfacePropertiesKey: [CFString: Any](),
      kCVPixelBufferMetalCompatibilityKey: true,
    ]
    // Buffers as they are needed: the one shown, the one Flutter may still draw, and the next.
    var made: CVPixelBufferPool?
    guard
      CVPixelBufferPoolCreate(nil, nil, attributes as CFDictionary, &made)
        == kCVReturnSuccess
    else { return nil }
    pool = made
    poolFormat = format
    return made
  }
}
