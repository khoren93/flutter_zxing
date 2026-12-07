import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import '../core/core.dart';
import '../frames/frame.dart';
import '../frames/frame_geometry.dart';
import '../frames/image.dart';
import '../frames/pixel_format.dart';
import '../frames/planes.dart';
import 'wasm_core.dart';

/// Where a plane is in the pixels of a frame.
final class PlaneLayout {
  /// Creates a layout.
  const PlaneLayout({
    required this.offset,
    required this.width,
    required this.height,
    required this.bytesPerRow,
    required this.bytesPerPixel,
  });

  /// Bytes from the start of the pixels to the first pixel of the plane.
  final int offset;

  /// Pixels in a row.
  final int width;

  /// Rows.
  final int height;

  /// Bytes from a row to the next.
  final int bytesPerRow;

  /// Bytes from a pixel to the next in a row.
  final int bytesPerPixel;
}

/// Whether a frame can still be read: shared by the frame and its crops.
final class FrameLife {
  /// Whether the function the frame was given to has completed.
  bool ended = false;

  /// Throws if the frame has ended.
  void check() {
    if (ended) {
      throw StateError(
        'The frame is not valid any more: the function it was given to has '
        'completed. Keep a converted copy instead.',
      );
    }
  }
}

/// A frame of the web: its pixels in an `ArrayBuffer` of its own, where the
/// browser copied them to.
final class WebFrame extends ZxFrame {
  /// Creates a frame of [pixels].
  WebFrame({
    required this.source,
    required ZxPixelFormat format,
    required this.geometry,
    required List<PlaneLayout> layouts,
    required ZxColorMatrix colorMatrix,
    required bool fullRange,
    required Duration time,
    required int sequence,
    FrameLife? life,
  }) : _format = format,
       _layouts = layouts,
       _colorMatrix = colorMatrix,
       _fullRange = fullRange,
       _time = time,
       _sequence = sequence,
       life = life ?? FrameLife(),
       super.base();

  /// A frame of a copy of [planes].
  factory WebFrame.copied({
    required ZxPixelFormat format,
    required ZxFrameGeometry geometry,
    required List<ZxPlane> planes,
    required ZxColorMatrix colorMatrix,
    required bool fullRange,
    required Duration time,
    required int sequence,
  }) {
    checkPlanes(format, geometry, planes);
    final interleaved =
        format == ZxPixelFormat.nv12 || format == ZxPixelFormat.nv21;
    final starts = <int>[];
    var size = 0;
    for (final plane in planes) {
      starts.add(size);
      size += planeLength(format, plane);
    }
    if (interleaved) {
      // One interleaved plane: U and V a byte apart.
      final swapped = format == ZxPixelFormat.nv21;
      starts[1] = starts[1] + (swapped ? 1 : 0);
      starts[2] = starts[1] + (swapped ? -1 : 1);
    }
    final source = JSArrayBuffer(size + 1);
    final to = source.toDart.asUint8List();
    for (final (i, plane) in planes.indexed) {
      if (interleaved && i > 0) {
        for (var y = 0; y < plane.height; y++) {
          for (var x = 0; x < plane.width; x++) {
            final at = y * plane.bytesPerRow + x * plane.bytesPerPixel;
            to[starts[i] + at] = plane.bytes[at];
          }
        }
      } else {
        final length = planeLength(format, plane);
        to.setRange(starts[i], starts[i] + length, plane.bytes);
      }
    }
    return WebFrame(
      source: source,
      format: format,
      geometry: geometry,
      layouts: [
        for (final (i, plane) in planes.indexed)
          PlaneLayout(
            offset: starts[i],
            width: plane.width,
            height: plane.height,
            bytesPerRow: plane.bytesPerRow,
            bytesPerPixel: plane.bytesPerPixel,
          ),
      ],
      colorMatrix: colorMatrix,
      fullRange: fullRange,
      time: time,
      sequence: sequence,
    );
  }

  /// The pixels, in memory of JavaScript: that of Dart would be a copy for
  /// dart2wasm.
  final JSArrayBuffer source;

  /// The pixels, for Dart.
  late final ByteBuffer pixels = source.toDart;

  /// Shared with the parts cropped from it.
  final FrameLife life;

  final ZxPixelFormat _format;
  final List<PlaneLayout> _layouts;

  /// Where its planes are in [source].
  List<PlaneLayout> get layouts => _layouts;
  final ZxColorMatrix _colorMatrix;
  final bool _fullRange;
  final Duration _time;
  final int _sequence;
  List<ZxPlane>? _planes;

  /// The frame cannot be read any more.
  void end() => life.ended = true;

  /// Another frame of the same pixels, with a life of its own.
  WebFrame renewed() => WebFrame(
    source: source,
    format: _format,
    geometry: geometry,
    layouts: _layouts,
    colorMatrix: _colorMatrix,
    fullRange: _fullRange,
    time: _time,
    sequence: _sequence,
  );

  @override
  final ZxFrameGeometry geometry;

  @override
  ZxPixelFormat get format {
    life.check();
    return _format;
  }

  @override
  List<ZxPlane> get planes {
    life.check();
    return _planes ??= List.unmodifiable([
      for (final layout in _layouts) WebPlane._(this, layout),
    ]);
  }

  @override
  ZxColorMatrix get colorMatrix {
    life.check();
    return _colorMatrix;
  }

  @override
  bool get fullRange {
    life.check();
    return _fullRange;
  }

  @override
  Duration get time {
    life.check();
    return _time;
  }

  @override
  int get sequence {
    life.check();
    return _sequence;
  }

  @override
  ZxFrame crop(Rect pixels) {
    life.check();
    final part = geometry.cropped(pixels);
    final even = evenPixels(geometry, pixels)!;
    final x = even.left.toInt();
    final y = even.top.toInt();
    return WebFrame(
      source: source,
      format: _format,
      geometry: part,
      layouts: [
        for (final (i, layout) in _layouts.indexed)
          _cropped(layout, i == 0 ? 1 : 2, x, y, part.width, part.height),
      ],
      colorMatrix: _colorMatrix,
      fullRange: _fullRange,
      time: _time,
      sequence: _sequence,
      life: life,
    );
  }

  static PlaneLayout _cropped(
    PlaneLayout layout,
    int half,
    int x,
    int y,
    int width,
    int height,
  ) => PlaneLayout(
    offset:
        layout.offset +
        y ~/ half * layout.bytesPerRow +
        x ~/ half * layout.bytesPerPixel,
    width: (width + half - 1) ~/ half,
    height: (height + half - 1) ~/ half,
    bytesPerRow: layout.bytesPerRow,
    bytesPerPixel: layout.bytesPerPixel,
  );

  @override
  ZxImage convert(
    ZxPixelFormat format, {
    int? width,
    int? height,
    bool upright = false,
  }) {
    life.check();
    final request = ImageRequest(
      format: format,
      crop: ImageRequest.wholePicture,
      width: width,
      height: height,
      upright: upright,
    );
    return convertFrame(this, request, geometry);
  }

  /// The bytes from the first pixel of the frame to its last.
  (int, int) get _span {
    var start = pixels.lengthInBytes;
    var end = 0;
    for (final layout in _layouts) {
      final length =
          (layout.height - 1) * layout.bytesPerRow +
          (layout.width - 1) * layout.bytesPerPixel +
          (isPacked(_format) ? 4 : 1);
      if (layout.offset < start) start = layout.offset;
      if (layout.offset + length > end) end = layout.offset + length;
    }
    return (start, end);
  }
}

/// A plane of a [WebFrame].
final class WebPlane extends ZxPlane {
  WebPlane._(this._frame, this._layout) : super.base();

  final WebFrame _frame;
  final PlaneLayout _layout;
  Uint8List? _bytes;

  @override
  Uint8List get bytes {
    _frame.life.check();
    return _bytes ??= _frame.pixels.asUint8List(
      _layout.offset,
      (_layout.height - 1) * _layout.bytesPerRow +
          (_layout.width - 1) * _layout.bytesPerPixel +
          (isPacked(_frame._format) ? 4 : 1),
    );
  }

  @override
  int get width => _layout.width;

  @override
  int get height => _layout.height;

  @override
  int get bytesPerRow => _layout.bytesPerRow;

  @override
  int get bytesPerPixel => _layout.bytesPerPixel;
}

const _formats = {
  ZxPixelFormat.gray: 1,
  ZxPixelFormat.yuv420: 2,
  ZxPixelFormat.nv12: 3,
  ZxPixelFormat.nv21: 4,
  ZxPixelFormat.i420: 5,
  ZxPixelFormat.rgba: 6,
  ZxPixelFormat.bgra: 7,
  ZxPixelFormat.rgb: 1000,
};

final _formatsOfCore = {
  for (final MapEntry(:key, :value) in _formats.entries) value: key,
};

const _matrices = {
  ZxColorMatrix.bt601: 1,
  ZxColorMatrix.bt709: 2,
  ZxColorMatrix.bt2020: 3,
};

ZxColorMatrix _matrixOfCore(int matrix) => switch (matrix) {
  2 => ZxColorMatrix.bt709,
  3 => ZxColorMatrix.bt2020,
  _ => ZxColorMatrix.bt601,
};

// The layout of the structures of zxc.h in wasm32.
const _frameSize = 128;
const _planeSize = 20;
const _optionsSize = 48;
const _resultSize = 88;

/// Converts [frame] in the core, to an image of [part] of the picture.
ZxImage convertFrame(
  WebFrame frame,
  ImageRequest request,
  ZxFrameGeometry part,
) {
  final core = WasmCore.instance;
  final (start, end) = frame._span;
  final structs = _frameSize + _optionsSize + _resultSize;
  final block = core.alloc(structs + end - start);
  if (block == 0) {
    throw ArgumentError('There is no memory for the image.');
  }
  try {
    final frameAt = block;
    final optionsAt = block + _frameSize;
    final resultAt = optionsAt + _optionsSize;
    final pixelsAt = resultAt + _resultSize;
    _Bytes(
      core.source,
      pixelsAt,
      end - start,
    ).set(_Bytes(frame.source, start, end - start));
    final data = core.memory.asByteData(block, structs);
    void int32(int at, int value) => data.setInt32(at, value, Endian.little);
    void float64(int at, double value) =>
        data.setFloat64(at, value, Endian.little);

    final geometry = frame.geometry;
    int32(0, _frameSize);
    int32(4, _formats[frame._format]!);
    int32(8, geometry.width);
    int32(12, geometry.height);
    int32(24, geometry.rotation);
    int32(28, geometry.mirrored ? 1 : 0);
    int32(32, _matrices[frame._colorMatrix]!);
    int32(36, frame._fullRange ? 1 : 0);
    int32(60, frame._layouts.length);
    for (final (i, layout) in frame._layouts.indexed) {
      final at = 68 + i * _planeSize;
      int32(at, pixelsAt + layout.offset - start);
      int32(at + 4, layout.width);
      int32(at + 8, layout.height);
      int32(at + 12, layout.bytesPerRow);
      int32(at + 16, layout.bytesPerPixel);
    }
    final options = _frameSize;
    int32(options, _formats[request.format]!);
    int32(options + 4, request.width ?? 0);
    int32(options + 8, request.height ?? 0);
    int32(options + 12, request.upright ? 1 : 0);
    float64(options + 16, request.crop.left);
    float64(options + 24, request.crop.top);
    float64(options + 32, request.crop.right);
    float64(options + 40, request.crop.bottom);

    if (!core.convert(frameAt, optionsAt, resultAt)) {
      throw ArgumentError(
        'The image is too large, or there is no memory for it.',
      );
    }
    // The memory may have grown, and moved.
    final result = core.memory.asByteData(resultAt, _resultSize);
    int read(int at) => result.getInt32(at, Endian.little);
    final dataAt = read(0);
    final size = read(8);
    // A copy made by JavaScript: one by Dart goes byte by byte in dart2wasm.
    final bytes = dataAt == 0
        ? Uint8List(0)
        : core.source.slice(dataAt, dataAt + size).toDart.asUint8List();
    if (dataAt != 0) {
      core.freeResult(dataAt);
    }
    return ZxImage(
      format: _formatsOfCore[read(64)]!,
      geometry: (request.upright ? part.upright() : part).scaled(
        read(68),
        read(72),
      ),
      bytes: bytes,
      bytesPerRow: read(76),
      colorMatrix: _matrixOfCore(read(80)),
      fullRange: read(84) != 0,
      time: frame._time,
      sequence: frame._sequence,
    );
  } finally {
    core.free(block);
  }
}

/// A `Uint8Array`, for copies made by JavaScript.
@JS('Uint8Array')
extension type _Bytes._(JSObject _) implements JSObject {
  external _Bytes(JSArrayBuffer buffer, int offset, int length);

  external void set(_Bytes source);
}

extension on JSArrayBuffer {
  external JSArrayBuffer slice(int begin, int end);
}
