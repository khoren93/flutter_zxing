// The work the comparison does on every frame, the same code for both camera
// plugins: native/works.c, and its twin in Dart on the web.
import 'package:flutter/foundation.dart' show kIsWeb;

/// The kinds of work: on pixels, or a task with a result on the screen.
enum WorkGroup {
  real(
    'Real tasks',
    'Faces, codes, document, objects, motion, tracking, '
        'markers, sharpness, color',
  ),
  pixel('Pixel work', 'Preview, frames, brightness, edges, blur, RGBA, Canny');

  const WorkGroup(this.label, this._description);

  /// Its name.
  final String label;

  final String _description;

  /// Its works, in words.
  String get description => kIsWeb && this == pixel
      ? _description.replaceAll(', Canny', '')
      : _description;

  /// Its works that run here.
  List<Work> get works => [
    for (final work in Work.values)
      if (work.group == this && work.here) work,
  ];

  /// The groups with works that run here.
  static List<WorkGroup> get here => [
    for (final group in values)
      if (group.works.isNotEmpty) group,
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

  const Work(this.label, this._description, [this.engine = '']);

  /// A short name, for a button.
  final String label;

  final String _description;

  /// What it does.
  String get description =>
      kIsWeb ? _description.replaceAll('in C', 'in Dart') : _description;

  /// Whether it runs here: OpenCV is not on the web (yet).
  bool get here => !kIsWeb || (!isReal && this != opencv);

  /// What the pixel works are written in here.
  static const language = kIsWeb ? 'Dart' : 'C';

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

  /// Whether works.c (or its twin in Dart) does it, rather than OpenCV.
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
