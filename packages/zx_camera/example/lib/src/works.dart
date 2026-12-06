// The work the comparison does on every frame: native/works.c, the same code
// for both camera plugins.
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:zx_camera/ffi.dart';

/// The kinds of work: on pixels, or a task with a result on the screen.
enum WorkGroup {
  real(
    'Real tasks',
    'Faces, codes, document, objects, motion, tracking, '
        'markers, sharpness, color',
  ),
  pixel('Pixel work', 'Preview, frames, brightness, edges, blur, RGBA, Canny');

  const WorkGroup(this.label, this.description);

  /// Its name.
  final String label;

  /// Its works, in words.
  final String description;

  /// Its works.
  List<Work> get works => [
    for (final work in Work.values)
      if (work.group == this) work,
  ];
}

/// What is done with every frame.
enum Work {
  none('None', 'Preview only, no frames'),
  frames('Frames', 'Get every frame, do nothing with it'),
  brightness('Brightness', 'Mean brightness, every pixel, in C'),
  edges('Edges', 'Sobel, every pixel, in C'),
  blur('Blur', 'Gaussian 3×3, every pixel, in C'),
  rgba('Color RGBA', 'YUV to RGBA, every pixel, in C'),
  opencv('Canny', 'Canny edges with OpenCV', 'OpenCV'),
  faces('Faces', 'Faces, their eyes, nose and mouth', 'OpenCV · YuNet'),
  codes('QR codes', 'Finds and reads QR codes', 'OpenCV · WeChat QR'),
  document('Document', 'The page, its corners, straightened', 'OpenCV'),
  objects('Objects', '80 kinds of things, named', 'OpenCV · NanoDet'),
  motion('Motion', 'What moves against the background', 'OpenCV · MOG2'),
  tracking(
    'Tracking',
    'Points followed from frame to frame',
    'OpenCV · optical flow',
  ),
  markers('Markers', 'Printed markers, their ids', 'OpenCV · ArUco'),
  sharpness('Sharpness', 'Whether the picture is in focus', 'OpenCV'),
  color('Color', 'The largest patch of one color', 'OpenCV');

  const Work(this.label, this.description, [this.engine = '']);

  /// A short name, for a button.
  final String label;

  /// What it does.
  final String description;

  /// What does it, for a real task.
  final String engine;

  /// Its kind.
  WorkGroup get group =>
      index >= faces.index ? WorkGroup.real : WorkGroup.pixel;

  /// Whether it is a real task: OpenCV with a result drawn over the preview.
  bool get isReal => group == WorkGroup.real;

  /// Whether the frames go to the app.
  bool get takesFrames => this != none;

  /// Its number in works.c, for the work in C.
  int get code => switch (this) {
    brightness => 1,
    edges => 2,
    blur => 3,
    rgba => 4,
    _ => 0,
  };

  /// Whether works.c does it, rather than OpenCV.
  bool get inC => this != opencv && !isReal;

  /// Whether it needs the colors of the frame, not only Y.
  bool get needsColor =>
      this == rgba || this == faces || this == objects || this == color;

  /// Whether it gives a number of every frame.
  bool get hasResult => this != none && this != frames;

  /// Its [result] of a frame, in words: the pixel works.
  String describe(double result) {
    final percent = (result * 100).toStringAsFixed(result < 0.1 ? 1 : 0);
    return switch (this) {
      brightness => 'mean brightness $percent %',
      edges => 'strong edges at $percent % of the pixels',
      blur => 'mean brightness after blur $percent %',
      rgba => 'middle pixel $percent % bright',
      opencv => 'edges at $percent % of the pixels',
      _ => '',
    };
  }
}

/// A YUV 4:2:0 picture for works.c.
final class WorksImage extends Struct {
  external Pointer<Uint8> y;
  external Pointer<Uint8> u;
  external Pointer<Uint8> v;
  @Int32()
  external int width;
  @Int32()
  external int height;
  @Int32()
  external int yStride;
  @Int32()
  external int uvStride;
  @Int32()
  external int uvStep;
}

/// Where works.c writes its pixels.
final class WorksBuffer extends Struct {
  external Pointer<Uint8> data;
  @Size()
  external int size;
}

@Native<Double Function(Int32, Pointer<WorksImage>, Pointer<WorksBuffer>)>(
  symbol: 'works_run',
  isLeaf: true,
)
external double _run(
  int work,
  Pointer<WorksImage> image,
  Pointer<WorksBuffer> buffer,
);

@Native<
  Void Function(Pointer<WorksImage>, Int32, Int32, Pointer<Uint8>, Int32, Int32)
>(symbol: 'works_upright', isLeaf: true)
external void worksUpright(
  Pointer<WorksImage> image,
  int rotation,
  int channels,
  Pointer<Uint8> out,
  int width,
  int height,
);

@Native<Double Function(Int32)>(symbol: 'works_last', isLeaf: true)
external double _last(int work);

/// The last result of [work] in C, on either side; null before the first.
double? lastResult(Work work) {
  final result = _last(work.code);
  return result < 0 ? null : result;
}

@Native<Void Function(Pointer<WorksBuffer>)>(
  symbol: 'works_buffer_free',
  isLeaf: true,
)
external void _bufferFree(Pointer<WorksBuffer> buffer);

@Native<Pointer<ZxcProcessor> Function(Int32)>(symbol: 'works_processor_create')
external Pointer<ZxcProcessor> worksProcessor(int work);

@Native<Double Function()>(symbol: 'works_cpu_seconds', isLeaf: true)
external double _cpuSeconds();

@Native<Int32 Function(Pointer<Utf8>, Int32)>(
  symbol: 'works_device_model',
  isLeaf: true,
)
external int _deviceModel(Pointer<Utf8> out, int size);

@Native<Void Function()>(symbol: 'works_trim', isLeaf: true)
external void _trim();

/// Gives the free memory of the C heap back to the system, where it can.
void trimMemory() => _trim();

@Native<Double Function()>(symbol: 'works_energy_joules', isLeaf: true)
external double _energyJoules();

/// The energy the app has used so far, as the system counts it, in joules;
/// null where it does not (it does on iPhone, iPad and Mac with Apple chips).
double? energyJoules() {
  final joules = _energyJoules();
  return joules < 0 ? null : joules;
}

/// Whether [energyJoules] counts here.
final bool energyCounted = energyJoules() != null;

/// The CPU time the app has used so far, all its threads, in seconds.
double cpuSeconds() => _cpuSeconds();

/// The model of the phone, such as "Google Pixel 4a" or "iPhone18,2".
String deviceModel() {
  final out = malloc<Uint8>(128);
  try {
    final length = _deviceModel(out.cast(), 128);
    return length == 0 ? '' : out.cast<Utf8>().toDartString(length: length);
  } finally {
    malloc.free(out);
  }
}

/// Runs works.c on pictures given by their bytes in Dart: the camera plugin's
/// way. Copies them to native memory first, as calling C needs.
class CopyingWorker {
  final Pointer<WorksImage> _image = calloc<WorksImage>();
  final Pointer<WorksBuffer> _buffer = calloc<WorksBuffer>();
  final List<Pointer<Uint8>> _planes = [nullptr, nullptr, nullptr];
  final List<int> _sizes = [0, 0, 0];

  /// A plane's bytes in native memory, kept from frame to frame.
  Pointer<Uint8> copy(int plane, List<int> bytes) {
    if (_sizes[plane] < bytes.length) {
      if (_planes[plane] != nullptr) malloc.free(_planes[plane]);
      _planes[plane] = malloc<Uint8>(bytes.length);
      _sizes[plane] = bytes.length;
    }
    _planes[plane].asTypedList(bytes.length).setAll(0, bytes);
    return _planes[plane];
  }

  /// Does [work] on the picture whose planes were just copied.
  double run(
    Work work, {
    required Pointer<Uint8> y,
    Pointer<Uint8>? u,
    Pointer<Uint8>? v,
    required int width,
    required int height,
    required int yStride,
    int uvStride = 0,
    int uvStep = 0,
  }) {
    _image.ref
      ..y = y
      ..u = u ?? nullptr
      ..v = v ?? nullptr
      ..width = width
      ..height = height
      ..yStride = yStride
      ..uvStride = uvStride
      ..uvStep = uvStep;
    return _run(work.code, _image, _buffer);
  }

  /// Frees the native memory.
  void dispose() {
    for (final plane in _planes) {
      if (plane != nullptr) malloc.free(plane);
    }
    _bufferFree(_buffer);
    calloc
      ..free(_buffer)
      ..free(_image);
  }
}
