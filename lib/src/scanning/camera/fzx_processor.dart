// The messages to the engine's zx_camera processor and its results: the
// protocol of native/fzx_camera.h, which describes the layouts.
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import '../../engine/engine_protocol.dart';
import '../../engine/result_codec.dart';
import '../../reading/pixel_buffer.dart';
import '../snapshot.dart';
import 'frame_colors.dart';

/// FZX_CAMERA_VERSION: of the messages and the results.
const int fzxCameraVersion = 1;

/// ZXC_ABI_VERSION of native/zxc_processor.h, the copy of zx_camera's header
/// the processor is built with.
const int zxcAbiVersion = 1;

const int _settings = 1;
const int _goOn = 2;
const int _colors = 3;

const int _once = 1 << 0;
const int _samples = 1 << 1;
const int _pixels = 1 << 2;

const int _hasBarcodes = 1 << 0;
const int _hasCut = 1 << 1;
const int _hasColors = 1 << 2;
const int _hasPixels = 1 << 3;

// ZXC_FORMAT_*.
const int _formatGray = 1;
const int _formatI420 = 5;
const int _formatRgba = 6;
const int _formatBgra = 7;

/// Throws a [StateError] unless the processor of the engine was built for
/// [abiVersion], the `ZXC_ABI_VERSION` of the camera; [built] is what the
/// engine reports (`fzx_camera_abi_version`).
void checkFzxCameraAbi(int built, {int abiVersion = zxcAbiVersion}) {
  if (built != abiVersion) {
    throw StateError(
      'The engine was built for camera processors of version $built, '
      'the camera takes $abiVersion.',
    );
  }
}

/// The settings message: how to read, and where. [window] is in fractions
/// of the picture the preview shows, the margin around what the screen
/// shows included. With [once], a find stops reading until [fzxCameraGoOn];
/// with [samples], every frame read sends a result; with [pixels], every
/// frame read sends one with the brightness of its window.
Uint8List fzxCameraSettings(
  EngineReadOptions options, {
  Rect window = const Rect.fromLTRB(0, 0, 1, 1),
  bool once = false,
  bool samples = false,
  bool pixels = false,
}) {
  final Uint8List formats = utf8.encode(options.formats);
  final ByteData b = ByteData(8 + 24 + 32 + 4 + formats.length);
  int at = 0;
  void u32(int v) {
    b.setUint32(at, v, Endian.little);
    at += 4;
  }

  void i32(int v) {
    b.setInt32(at, v, Endian.little);
    at += 4;
  }

  void f64(double v) {
    b.setFloat64(at, v, Endian.little);
    at += 8;
  }

  u32(fzxCameraVersion);
  u32(_settings);
  u32(options.flags);
  i32(options.binarizer);
  i32(options.maxSymbols);
  i32(options.minLineCount);
  i32(options.characterSet);
  u32((once ? _once : 0) | (samples ? _samples : 0) | (pixels ? _pixels : 0));
  f64(window.left);
  f64(window.top);
  f64(window.right);
  f64(window.bottom);
  u32(formats.length);
  final Uint8List bytes = b.buffer.asUint8List();
  bytes.setRange(at, at + formats.length, formats);
  return bytes;
}

/// The message that has the processor read again after a find in `once`
/// mode.
Uint8List fzxCameraGoOn() => _plain(_goOn);

/// The message that asks for the colors of the next frame.
Uint8List fzxCameraColors() => _plain(_colors);

Uint8List _plain(int kind) {
  final ByteData b = ByteData(8)
    ..setUint32(0, fzxCameraVersion, Endian.little)
    ..setUint32(4, kind, Endian.little);
  return b.buffer.asUint8List();
}

/// A result of the processor, for a frame.
final class FzxCameraResult {
  /// Creates a result.
  const FzxCameraResult({
    required this.timeNs,
    required this.sequence,
    required this.width,
    required this.height,
    required this.rotation,
    required this.mirrored,
    required this.window,
    required this.readMicros,
    this.barcodes,
    this.cut,
    this.colors,
    this.pixels,
  });

  /// When the frame was captured, in nanoseconds of the monotonic clock.
  final int timeNs;

  /// The frame's number.
  final int sequence;

  /// The frame's width in pixels, as the sensor gives it.
  final int width;

  /// The frame's height in pixels.
  final int height;

  /// Clockwise turn from the frame to the picture: 0, 90, 180 or 270.
  final int rotation;

  /// Whether the picture is the turned frame mirrored left to right.
  final bool mirrored;

  /// The part of the frame read, in its pixels: `null` if the window has
  /// nothing of it.
  final Rect? window;

  /// How long the read took, in microseconds: `null` if the frame was not
  /// read (waiting after a find, or no window).
  final int? readMicros;

  /// The barcodes read, in pixels of the frame: `null` if there are none.
  final EngineReadResult? barcodes;

  /// The brightness around the barcodes.
  final FrameCut? cut;

  /// The colors of the frame, asked for or brought by a find in `once` mode.
  final FrameColors? colors;

  /// The brightness of the [window] read, in `pixels` mode.
  final FrameCut? pixels;
}

/// Parses a result of the processor. Throws a [FormatException] if it is
/// of another version or cut short.
FzxCameraResult decodeFzxCameraResult(Uint8List bytes) {
  final ByteData b = ByteData.sublistView(bytes);
  int at = 0;
  void need(int n) {
    if (at + n > bytes.length) {
      throw const FormatException('The camera result is cut short.');
    }
  }

  int u32() {
    need(4);
    at += 4;
    return b.getUint32(at - 4, Endian.little);
  }

  int i32() {
    need(4);
    at += 4;
    return b.getInt32(at - 4, Endian.little);
  }

  // In two halves: dart2js has no 64-bit accessors. Exact up to 2^53, past
  // what a clock in nanoseconds or a frame count reaches.
  int i64() {
    need(8);
    at += 8;
    return b.getInt32(at - 4, Endian.little) * 0x100000000 +
        b.getUint32(at - 8, Endian.little);
  }

  Uint8List take(int n) {
    need(n);
    at += n;
    return Uint8List.sublistView(bytes, at - n, at);
  }

  final int version = u32();
  if (version != fzxCameraVersion) {
    throw FormatException(
      'A camera result of version $version, not $fzxCameraVersion.',
    );
  }
  final int parts = u32();
  final int timeNs = i64();
  // u64 in C; far below 2^53 in any camera's life.
  final int sequence = i64();
  final int width = i32();
  final int height = i32();
  final int rotation = i32();
  final bool mirrored = i32() != 0;
  final int wx = i32();
  final int wy = i32();
  final int ww = i32();
  final int wh = i32();
  final int micros = i32();

  EngineReadResult? barcodes;
  if (parts & _hasBarcodes != 0) {
    final Uint8List buffer = take(u32());
    final EngineReadResult read = decodeBarcodes(buffer);
    barcodes = EngineReadResult(
      barcodes: read.barcodes,
      details: read.details,
      imageWidth: read.imageWidth,
      imageHeight: read.imageHeight,
      engineMicros: micros < 0 ? 0 : micros,
    );
  }

  FrameCut gray() {
    final int x = i32();
    final int y = i32();
    final int w = i32();
    final int h = i32();
    return FrameCut(
      Uint8List.fromList(take(w * h)),
      w,
      h,
      Offset(x.toDouble(), y.toDouble()),
    );
  }

  final FrameCut? cut = parts & _hasCut != 0 ? gray() : null;

  FrameColors? colors;
  if (parts & _hasColors != 0) {
    final int format = i32();
    final int w = i32();
    final int h = i32();
    i32(); // color matrix: FrameColors converts as BT.601
    final bool fullRange = i32() != 0;
    switch (format) {
      case _formatI420:
        final int cw = (w + 1) ~/ 2;
        final int ch = (h + 1) ~/ 2;
        colors = FrameColors(
          Uint8List.fromList(take(w * h)),
          width: w,
          height: h,
          stride: w,
          u: Uint8List.fromList(take(cw * ch)),
          v: Uint8List.fromList(take(cw * ch)),
          chromaStride: cw,
          limitedRange: !fullRange,
        );
      case _formatGray || _formatRgba || _formatBgra:
        final PixelLayout layout = switch (format) {
          _formatRgba => PixelLayout.rgba,
          _formatBgra => PixelLayout.bgra,
          _ => PixelLayout.luminance,
        };
        colors = FrameColors(
          Uint8List.fromList(take(w * h * layout.bytesPerPixel)),
          width: w,
          height: h,
          stride: w * layout.bytesPerPixel,
          layout: layout,
        );
      default:
        throw FormatException('Colors of an unknown format $format.');
    }
  }

  final FrameCut? pixels = parts & _hasPixels != 0 ? gray() : null;

  return FzxCameraResult(
    timeNs: timeNs,
    sequence: sequence,
    width: width,
    height: height,
    rotation: rotation,
    mirrored: mirrored,
    window: ww > 0 && wh > 0
        ? Rect.fromLTWH(
            wx.toDouble(),
            wy.toDouble(),
            ww.toDouble(),
            wh.toDouble(),
          )
        : null,
    readMicros: micros < 0 ? null : micros,
    barcodes: barcodes,
    cut: cut,
    colors: colors,
    pixels: pixels,
  );
}
