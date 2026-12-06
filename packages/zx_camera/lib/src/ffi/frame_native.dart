import 'dart:ffi';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:ffi/ffi.dart';

import '../core/core.dart';
import '../frames/frame.dart';
import '../frames/frame_geometry.dart';
import '../frames/image.dart';
import '../frames/pixel_format.dart';
import 'bindings.g.dart';

const _formats = {
  ZxPixelFormat.gray: ZXC_FORMAT_GRAY,
  ZxPixelFormat.yuv420: ZXC_FORMAT_YUV420,
  ZxPixelFormat.nv12: ZXC_FORMAT_NV12,
  ZxPixelFormat.nv21: ZXC_FORMAT_NV21,
  ZxPixelFormat.i420: ZXC_FORMAT_I420,
  ZxPixelFormat.rgb: ZXC_FORMAT_RGB,
  ZxPixelFormat.rgba: ZXC_FORMAT_RGBA,
  ZxPixelFormat.bgra: ZXC_FORMAT_BGRA,
};

final _formatsOfNative = {
  for (final MapEntry(:key, :value) in _formats.entries) value: key,
};

const _matrices = {
  ZxColorMatrix.bt601: ZXC_MATRIX_BT601,
  ZxColorMatrix.bt709: ZXC_MATRIX_BT709,
  ZxColorMatrix.bt2020: ZXC_MATRIX_BT2020,
};

ZxColorMatrix _matrixOfNative(int matrix) => switch (matrix) {
  ZXC_MATRIX_BT709 => ZxColorMatrix.bt709,
  ZXC_MATRIX_BT2020 => ZxColorMatrix.bt2020,
  _ => ZxColorMatrix.bt601,
};

/// A time of the core.
Duration durationOfNative(int nanoseconds) =>
    Duration(microseconds: nanoseconds ~/ 1000);

bool _isPacked(ZxPixelFormat format) =>
    format == ZxPixelFormat.rgba || format == ZxPixelFormat.bgra;

/// A frame in native memory.
final class NativeFrame extends ZxFrame implements Finalizable {
  NativeFrame._(this._pointer, this.geometry, this._life, this._parent)
    : super.base();

  /// A frame of the camera, valid until [end].
  NativeFrame.borrowed(Pointer<zxc_frame> pointer)
    : this._(
        pointer,
        ZxFrameGeometry(
          width: pointer.ref.width,
          height: pointer.ref.height,
          rotation: pointer.ref.rotation,
          mirrored: pointer.ref.mirrored != 0,
        ),
        _Life(borrowed: true),
        null,
      );

  /// A frame of the pixels of [planes], which are copied.
  factory NativeFrame.copied({
    required ZxPixelFormat format,
    required ZxFrameGeometry geometry,
    required List<ZxPlane> planes,
    required ZxColorMatrix colorMatrix,
    required bool fullRange,
    required Duration time,
    required int sequence,
  }) {
    _checkPlanes(format, geometry, planes);
    final interleaved =
        format == ZxPixelFormat.nv12 || format == ZxPixelFormat.nv21;
    // Where the planes begin, after the frame itself.
    final starts = <int>[];
    var size = sizeOf<zxc_frame>();
    for (final plane in planes) {
      starts.add(size);
      size += _plainLength(plane) + 3;
    }
    if (interleaved) {
      final swapped = format == ZxPixelFormat.nv21;
      starts[1] = starts[1] + (swapped ? 1 : 0);
      starts[2] = starts[1] + (swapped ? -1 : 1);
    }
    final memory = calloc<Uint8>(size);
    final frame = NativeFrame._(
      memory.cast(),
      geometry,
      _Life(borrowed: false),
      null,
    );
    _finalizer.attach(frame, memory.cast(), externalSize: size);
    frame._pointer.ref
      ..struct_size = sizeOf<zxc_frame>()
      ..format = _formats[format]!
      ..width = geometry.width
      ..height = geometry.height
      ..rotation = geometry.rotation
      ..mirrored = geometry.mirrored ? 1 : 0
      ..color_matrix = _matrices[colorMatrix]!
      ..full_range = fullRange ? 1 : 0
      ..time_ns = time.inMicroseconds * 1000
      ..sequence = sequence
      ..plane_count = planes.length;
    for (final (i, plane) in planes.indexed) {
      frame._pointer.ref.planes[i]
        ..data = memory + starts[i]
        ..width = plane.width
        ..height = plane.height
        ..row_stride = plane.bytesPerRow
        ..pixel_stride = plane.bytesPerPixel;
      final to = memory.asTypedList(size);
      if (interleaved && i > 0) {
        // The bytes in between are those of the other plane.
        for (var y = 0; y < plane.height; y++) {
          for (var x = 0; x < plane.width; x++) {
            final at = y * plane.bytesPerRow + x * plane.bytesPerPixel;
            to[starts[i] + at] = plane.bytes[at];
          }
        }
      } else {
        to.setRange(starts[i], starts[i] + _length(format, plane), plane.bytes);
      }
    }
    return frame;
  }

  static final NativeFinalizer _finalizer = NativeFinalizer(calloc.nativeFree);

  /// Frames, by the lists that show their memory.
  static final Expando<NativeFrame> _owners = Expando();

  final Pointer<zxc_frame> _pointer;
  final _Life _life;

  /// Whose pixels these are.
  final NativeFrame? _parent;

  List<ZxPlane>? _planes;

  /// The frame for native code.
  Pointer<zxc_frame> get pointer {
    if (_life.ended) {
      throw StateError(
        'The frame is not valid any more: the function it was given to has '
        'completed. Keep a converted copy instead.',
      );
    }
    return _pointer;
  }

  zxc_frame get _ref => pointer.ref;

  /// The frame, and those cropped from it, are not valid any more.
  void end() => _life.end();

  @override
  final ZxFrameGeometry geometry;

  @override
  ZxPixelFormat get format => _formatsOfNative[_ref.format]!;

  @override
  List<ZxPlane> get planes {
    final ref = _ref;
    return _planes ??= List.unmodifiable([
      for (var i = 0; i < ref.plane_count; i++)
        NativePlane._(this, ref.planes[i], _isPacked(format) ? 4 : 1),
    ]);
  }

  @override
  ZxColorMatrix get colorMatrix => _matrixOfNative(_ref.color_matrix);

  @override
  bool get fullRange => _ref.full_range != 0;

  @override
  Duration get time => durationOfNative(_ref.time_ns);

  @override
  int get sequence => _ref.sequence;

  @override
  ZxFrame crop(Rect pixels) {
    final from = pointer;
    final part = geometry.cropped(pixels);
    final even = evenPixels(geometry, pixels)!;
    final out = calloc<zxc_frame>();
    final frame = NativeFrame._(out, part, _life, this);
    _finalizer.attach(frame, out.cast());
    final isInside = zxc_crop(
      from,
      even.left.toInt(),
      even.top.toInt(),
      part.width,
      part.height,
      out,
    );
    assert(isInside);
    _life.parts.add(frame);
    return frame;
  }

  @override
  ZxImage convert(
    ZxPixelFormat format, {
    int? width,
    int? height,
    bool upright = false,
  }) {
    final from = pointer;
    final request = ImageRequest(
      format: format,
      crop: ImageRequest.wholePicture,
      width: width,
      height: height,
      upright: upright,
    );
    return using((arena) {
      final result = arena<zxc_result>();
      if (!_converter.convert(from, request.toNative(arena), result)) {
        throw ArgumentError(
          'The image is too large, or there is no memory for it.',
        );
      }
      return imageOfNative(result.ref, geometry, upright: upright);
    });
  }

  /// Whether the memory is of this frame, or of one it was cropped from.
  NativeFrame? get _owner => _parent?._owner ?? (_life.borrowed ? null : this);
}

/// Whether a frame is valid: of the frame and all that were cropped from it.
final class _Life {
  _Life({required this.borrowed});

  final bool borrowed;
  bool ended = false;

  /// Those that were cropped, so that their pointers are valid as long: also
  /// those of a frame of its own pixels, which a processor under test crops as
  /// it does a frame of the camera. They add up for as long as that one lives.
  final List<NativeFrame> parts = [];

  void end() {
    ended = true;
    parts.clear();
  }
}

/// A plane in native memory.
final class NativePlane extends ZxPlane {
  NativePlane._(this._frame, zxc_plane plane, int bytes)
    : _data = plane.data,
      width = plane.width,
      height = plane.height,
      bytesPerRow = plane.row_stride,
      bytesPerPixel = plane.pixel_stride,
      _length =
          (plane.height - 1) * plane.row_stride +
          (plane.width - 1) * plane.pixel_stride +
          bytes,
      super.base();

  final NativeFrame _frame;
  final Pointer<Uint8> _data;
  final int _length;
  Uint8List? _bytes;

  /// The first byte.
  Pointer<Uint8> get pointer {
    // Throws if it is not valid any more.
    _frame.pointer;
    return _data;
  }

  @override
  Uint8List get bytes {
    final data = pointer;
    return _bytes ??= _view(data);
  }

  Uint8List _view(Pointer<Uint8> data) {
    final bytes = data.asTypedList(_length);
    NativeFrame._owners[bytes] = _frame._owner;
    return bytes;
  }

  @override
  final int width;

  @override
  final int height;

  @override
  final int bytesPerRow;

  @override
  final int bytesPerPixel;
}

/// The bytes up to the first one of the last pixel.
int _plainLength(ZxPlane plane) =>
    (plane.height - 1) * plane.bytesPerRow +
    (plane.width - 1) * plane.bytesPerPixel +
    1;

int _length(ZxPixelFormat format, ZxPlane plane) =>
    _plainLength(plane) + (_isPacked(format) ? 3 : 0);

void _checkPlanes(
  ZxPixelFormat format,
  ZxFrameGeometry geometry,
  List<ZxPlane> planes,
) {
  final count = switch (format) {
    ZxPixelFormat.rgb => throw ArgumentError.value(
      format,
      'format',
      'only images come in it',
    ),
    ZxPixelFormat.gray || ZxPixelFormat.rgba || ZxPixelFormat.bgra => 1,
    _ => 3,
  };
  if (planes.length != count) {
    throw ArgumentError.value(
      planes.length,
      'planes',
      '${format.name} has $count',
    );
  }
  if (max(geometry.width, geometry.height) > ImageRequest.maxImageSide) {
    throw ArgumentError.value(geometry, 'geometry', 'too large');
  }
  if (geometry.region != ImageRequest.wholePicture) {
    throw ArgumentError.value(geometry, 'geometry', 'not a whole frame');
  }
  for (final (i, plane) in planes.indexed) {
    final half = i == 0 ? 1 : 2;
    final width = (geometry.width + half - 1) ~/ half;
    final height = (geometry.height + half - 1) ~/ half;
    final step = switch (format) {
      ZxPixelFormat.rgba || ZxPixelFormat.bgra => 4,
      ZxPixelFormat.nv12 || ZxPixelFormat.nv21 when i > 0 => 2,
      ZxPixelFormat.yuv420 => null,
      _ => 1,
    };
    void check(bool condition, String message) {
      if (!condition) {
        throw ArgumentError.value(planes, 'planes', 'plane $i: $message');
      }
    }

    check(
      plane.width == width && plane.height == height,
      '${plane.width}x${plane.height}, not ${width}x$height',
    );
    check(
      plane.bytesPerPixel >= 1 && (step == null || plane.bytesPerPixel == step),
      '${plane.bytesPerPixel} bytes per pixel',
    );
    // The pixels of a row do not reach into the next one.
    check(
      plane.bytesPerRow >=
          (width - 1) * plane.bytesPerPixel + (_isPacked(format) ? 4 : 1),
      '${plane.bytesPerRow} bytes per row',
    );
    final length = _length(format, plane);
    check(
      plane.bytes.length >= length,
      '${plane.bytes.length} bytes, not $length',
    );
  }
  if (format == ZxPixelFormat.nv12 || format == ZxPixelFormat.nv21) {
    if (planes[1].bytesPerRow != planes[2].bytesPerRow) {
      throw ArgumentError.value(planes, 'planes', 'U and V are not alike');
    }
  }
}

/// Images as the core takes and gives them.
extension ImageRequestNative on ImageRequest {
  /// The options of the core.
  Pointer<zxc_image_options> toNative(Allocator allocator) {
    final options = allocator<zxc_image_options>();
    options.ref
      ..format = _formats[format]!
      ..width = width ?? 0
      ..height = height ?? 0
      ..upright = upright ? 1 : 0
      ..left = crop.left
      ..top = crop.top
      ..right = crop.right
      ..bottom = crop.bottom;
    return options;
  }
}

/// The image of a result, which shows the pixels of [part], upright if they
/// were turned.
ZxImage imageOfNative(
  zxc_result result,
  ZxFrameGeometry part, {
  required bool upright,
}) => ZxImage(
  format: _formatsOfNative[result.format]!,
  geometry: (upright ? part.upright() : part).scaled(
    result.width,
    result.height,
  ),
  bytes: bytesOfNative(result),
  bytesPerRow: result.row_stride,
  colorMatrix: _matrixOfNative(result.color_matrix),
  fullRange: result.full_range != 0,
  time: durationOfNative(result.time_ns),
  sequence: result.sequence,
);

/// The data of a result, which Dart owns from here on.
Uint8List bytesOfNative(zxc_result result) => result.data == nullptr
    ? Uint8List(0)
    : result.data.asTypedList(
        result.size,
        finalizer: addresses.zxc_free.cast(),
      );

/// The memory conversions need, kept for the next one in this isolate.
final _converter = _Converter();

final class _Converter implements Finalizable {
  _Converter() : _pointer = zxc_converter_create() {
    if (_pointer == nullptr) {
      throw const OutOfMemoryError();
    }
    _finalizer.attach(this, _pointer.cast());
  }

  static final NativeFinalizer _finalizer = NativeFinalizer(
    addresses.zxc_converter_free.cast(),
  );

  final Pointer<zxc_converter> _pointer;

  bool convert(
    Pointer<zxc_frame> frame,
    Pointer<zxc_image_options> options,
    Pointer<zxc_result> out,
  ) => zxc_convert(_pointer, frame, options, out);
}
