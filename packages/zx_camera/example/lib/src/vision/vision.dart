// The real tasks: OpenCV on a frame, the same code for both plugins. Each
// returns what it found as shapes in fractions of the picture on the screen.
import 'dart:ffi' as ffi;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'package:dartcv4/dartcv.dart' as cv;

import '../works.dart';
import 'models.dart';
import 'picture.dart';
import 'seen.dart';

/// A real task, made in the isolate that runs it.
abstract class Vision {
  /// The task of [work], with its models at [models].
  static Vision create(Work work, Models models) => switch (work) {
    Work.faces => Faces(models),
    Work.codes => Codes(models),
    Work.document => Document(),
    Work.objects => Objects(models),
    Work.motion => Motion(),
    Work.tracking => Tracking(),
    Work.markers => Markers(),
    Work.sharpness => Sharpness(),
    Work.color => ColorPatch(),
    _ => throw ArgumentError.value(work, 'work', 'is not a real task'),
  };

  /// What it finds in [picture].
  Seen run(Picture picture);

  /// A message of the app: the color to find.
  void receive(Object? message) {}

  /// Frees OpenCV's memory.
  void dispose() {}
}

/// The floats of a Mat of 32-bit floats.
Float32List _floats(cv.Mat mat) =>
    mat.dataPtr.cast<ffi.Float>().asTypedList(mat.total * mat.channels);

/// The points of [vector] as places in the picture, by [place].
List<Offset> _places(
  Iterable<cv.Point2f> vector,
  Offset Function(double x, double y) place,
) => [for (final p in vector) place(p.x, p.y)];

String _count(int n, String one, [String? many]) =>
    n == 1 ? '1 $one' : '$n ${many ?? '${one}s'}';

/// Faces with YuNet, on a small upright color picture.
class Faces extends Vision {
  Faces(Models models)
    : _detector = cv.FaceDetectorYN.fromFile(
        models.path(Model.faces),
        '',
        (_width, _width),
        scoreThreshold: 0.75,
      );

  static const _width = 320;
  final cv.FaceDetectorYN _detector;
  final Upright _upright = Upright();

  @override
  Seen run(Picture picture) {
    final image = _upright.of(picture, _width, color: true);
    final w = image.cols, h = image.rows;
    _detector.setInputSize((w, h));
    final faces = _detector.detect(image);
    image.dispose();
    final marks = <Mark>[];
    if (!faces.isEmpty) {
      final values = _floats(faces);
      for (var i = 0; i + 15 <= values.length; i += 15) {
        Offset at(double x, double y) => picture.uprightToPicture(x, y, w, h);
        final x = values[i], y = values[i + 1];
        final fw = values[i + 2], fh = values[i + 3];
        marks.add(
          Outline(
            [at(x, y), at(x + fw, y), at(x + fw, y + fh), at(x, y + fh)],
            label: values[i + 14].toStringAsFixed(2),
            dots: [
              for (var j = 4; j < 14; j += 2)
                at(values[i + j], values[i + j + 1]),
            ],
          ),
        );
      }
    }
    faces.dispose();
    return Seen(
      marks.isEmpty ? 'no face' : _count(marks.length, 'face'),
      marks: marks,
    );
  }

  @override
  void dispose() {
    _detector.dispose();
    _upright.dispose();
  }
}

/// QR codes with WeChat's detector, on Y at half its size.
class Codes extends Vision {
  Codes(Models models)
    : _reader = cv.WeChatQRCode(
        models.path(Model.qrDetector),
        models.path(Model.qrDetectorWeights),
        models.path(Model.qrScale),
        models.path(Model.qrScaleWeights),
      );

  final cv.WeChatQRCode _reader;
  final cv.Mat _half = cv.Mat.empty();

  @override
  Seen run(Picture picture) {
    final gray = picture.gray();
    cv.resize(
      gray,
      (picture.width ~/ 2, picture.height ~/ 2),
      dst: _half,
      interpolation: cv.INTER_AREA,
    );
    gray.dispose();
    final (texts, points) = _reader.detectAndDecode(_half);
    final marks = <Mark>[];
    for (var i = 0; i < texts.length && i < points.length; i++) {
      final corners = _floats(points[i]);
      marks.add(
        Outline([
          for (var j = 0; j + 1 < corners.length && j < 8; j += 2)
            picture.toPicture(corners[j], corners[j + 1], 2),
        ]),
      );
    }
    points.dispose();
    final text = texts.isEmpty ? null : texts.first;
    return Seen(
      texts.isEmpty
          ? 'no code'
          : texts.length == 1
          ? '1 code: $text'
          : '${texts.length} codes: ${texts.join(', ')}',
      marks: marks,
      text: text,
    );
  }

  @override
  void dispose() {
    _reader.dispose();
    _half.dispose();
  }
}

/// A page: the largest outline with four corners, then the page straightened.
class Document extends Vision {
  static const _width = 480;
  static const _pageWidth = 124;
  static const _pageHeight = 176;
  final cv.Mat _small = cv.Mat.empty();
  final cv.Mat _kernel = cv.getStructuringElement(cv.MORPH_RECT, (3, 3));

  @override
  Seen run(Picture picture) {
    final gray = picture.gray();
    final scale = picture.width / _width;
    final height = (picture.height / scale).round();
    cv.resize(
      gray,
      (_width, height),
      dst: _small,
      interpolation: cv.INTER_AREA,
    );
    final blurred = cv.gaussianBlur(_small, (5, 5), 0);
    final edges = cv.canny(blurred, 40, 120);
    final thick = cv.dilate(edges, _kernel);
    final (contours, hierarchy) = cv.findContours(
      thick,
      cv.RETR_EXTERNAL,
      cv.CHAIN_APPROX_SIMPLE,
    );
    blurred.dispose();
    edges.dispose();
    thick.dispose();
    hierarchy.dispose();

    List<cv.Point>? best;
    var bestArea = _width * height * 0.12;
    for (final contour in contours) {
      final area = cv.contourArea(contour);
      if (area < bestArea) continue;
      final corners = cv.approxPolyDP(
        contour,
        0.02 * cv.arcLength(contour, true),
        true,
      );
      if (corners.length == 4 && cv.isContourConvex(corners)) {
        best = corners.toList();
        bestArea = area;
      }
      corners.dispose();
    }
    contours.dispose();
    if (best == null) {
      gray.dispose();
      return const Seen('no page');
    }

    // The corners in the order the screen shows them: from the top left,
    // clockwise.
    final pixels = [
      for (final p in best) Offset(p.x * scale, p.y * scale),
    ];
    final places = [for (final p in pixels) picture.toPicture(p.dx, p.dy)];
    final middle = places.reduce((a, b) => a + b) / 4;
    final order = List.generate(4, (i) => i)
      ..sort((a, b) {
        double angle(int i) {
          final d = places[i] - middle;
          return (math.atan2(d.dy, d.dx) + 2.5 * math.pi) % (2 * math.pi);
        }

        return angle(a).compareTo(angle(b));
      });
    // atan2 from the top left corner, which is at about -135°.
    final start = order.indexWhere(
      (i) => places[i].dx <= middle.dx && places[i].dy <= middle.dy,
    );
    final ordered = [
      for (var k = 0; k < 4; k++) order[(math.max(start, 0) + k) % 4],
    ];

    final source = cv.VecPoint2f.fromList([
      for (final i in ordered) cv.Point2f(pixels[i].dx, pixels[i].dy),
    ]);
    final target = cv.VecPoint2f.fromList([
      cv.Point2f(0, 0),
      cv.Point2f(_pageWidth.toDouble(), 0),
      cv.Point2f(_pageWidth.toDouble(), _pageHeight.toDouble()),
      cv.Point2f(0, _pageHeight.toDouble()),
    ]);
    final transform = cv.getPerspectiveTransform2f(source, target);
    final page = cv.warpPerspective(gray, transform, (_pageWidth, _pageHeight));
    final pixelsOfPage = Uint8List.fromList(page.data);
    gray.dispose();
    source.dispose();
    target.dispose();
    transform.dispose();
    page.dispose();

    final corners = [for (final i in ordered) places[i]];
    return Seen(
      'a page, 4 corners, straightened',
      marks: [Outline(corners, dots: corners)],
      page: Gray(_pageWidth, _pageHeight, pixelsOfPage),
    );
  }

  @override
  void dispose() {
    _small.dispose();
    _kernel.dispose();
  }
}

/// Things of 80 kinds with NanoDet, on an upright color picture 416 high.
class Objects extends Vision {
  Objects(Models models)
    : _net = cv.Net.fromFile(models.path(Model.objects)) {
    _outputs = _net.getUnconnectedOutLayersNames();
  }

  static const _size = 416;
  static const _strides = [8, 16, 32, 64];
  static const _threshold = 0.4;
  final cv.Net _net;
  late final List<String> _outputs;
  final Upright _upright = Upright();

  @override
  Seen run(Picture picture) {
    final upright = picture.uprightSize;
    final width = (_size * upright.width / upright.height).round().clamp(
      1,
      _size,
    );
    final image = _upright.of(picture, width, color: true);
    final h = image.rows;
    final square = cv.copyMakeBorder(
      image,
      0,
      _size - h,
      0,
      _size - width,
      cv.BORDER_CONSTANT,
    );
    image.dispose();
    final blob = cv.blobFromImage(
      square,
      scalefactor: 1 / 57.63,
      mean: cv.Scalar(103.53, 116.28, 123.675),
    );
    square.dispose();
    _net.setInput(blob);
    final outs = _net.forwardLayers(_outputs);
    blob.dispose();

    // Scores and boxes of each stride, told apart by their sizes.
    final scores = <int, Float32List>{};
    final boxes = <int, Float32List>{};
    for (final out in outs) {
      final values = _floats(out);
      if (values.length % 80 == 0 && values.length ~/ 80 > 0 &&
          !_isBoxes(values.length)) {
        scores[values.length ~/ 80] = values;
      } else {
        boxes[values.length ~/ 32] = values;
      }
    }
    final found = <_Thing>[];
    for (final stride in _strides) {
      final side = _size ~/ stride;
      final n = side * side;
      final score = scores[n], box = boxes[n];
      if (score == null || box == null) continue;
      for (var a = 0; a < n; a++) {
        var best = 0, bestScore = 0.0;
        for (var c = 0; c < 80; c++) {
          final s = score[a * 80 + c];
          if (s > bestScore) {
            bestScore = s;
            best = c;
          }
        }
        if (bestScore < _threshold) continue;
        final cx = (a % side) * stride + 0.5 * (stride - 1);
        final cy = (a ~/ side) * stride + 0.5 * (stride - 1);
        final d = List<double>.generate(4, (k) {
          // A distribution over 8 distances: its mean.
          var sum = 0.0, mean = 0.0, top = double.negativeInfinity;
          for (var j = 0; j < 8; j++) {
            top = math.max(top, box[a * 32 + k * 8 + j]);
          }
          for (var j = 0; j < 8; j++) {
            final e = math.exp(box[a * 32 + k * 8 + j] - top);
            sum += e;
            mean += e * j;
          }
          return mean / sum * stride;
        });
        found.add(
          _Thing(
            best,
            bestScore,
            math.max(0, cx - d[0]),
            math.max(0, cy - d[1]),
            math.min(width.toDouble(), cx + d[2]),
            math.min(h.toDouble(), cy + d[3]),
          ),
        );
      }
    }
    outs.dispose();
    final kept = _suppress(found);
    return Seen(
      kept.isEmpty
          ? 'nothing known'
          : {for (final t in kept) _coco[t.kind]}.join(', '),
      marks: [
        for (final t in kept)
          Outline(
            [
              picture.uprightToPicture(t.left, t.top, width, h),
              picture.uprightToPicture(t.right, t.top, width, h),
              picture.uprightToPicture(t.right, t.bottom, width, h),
              picture.uprightToPicture(t.left, t.bottom, width, h),
            ],
            label: '${_coco[t.kind]} ${t.score.toStringAsFixed(2)}',
          ),
      ],
    );
  }

  bool _isBoxes(int length) {
    for (final stride in _strides) {
      final side = _size ~/ stride;
      if (length == side * side * 32) return true;
    }
    return false;
  }

  /// The best of the boxes that overlap by more than 0.6.
  static List<_Thing> _suppress(List<_Thing> things) {
    things.sort((a, b) => b.score.compareTo(a.score));
    final kept = <_Thing>[];
    for (final t in things) {
      if (kept.every((k) => k.overlap(t) <= 0.6)) kept.add(t);
      if (kept.length == 20) break;
    }
    return kept;
  }

  @override
  void dispose() {
    _net.dispose();
    _upright.dispose();
  }
}

class _Thing {
  _Thing(this.kind, this.score, this.left, this.top, this.right, this.bottom);

  final int kind;
  final double score;
  final double left, top, right, bottom;

  double get area => (right - left) * (bottom - top);

  double overlap(_Thing other) {
    final w = math.min(right, other.right) - math.max(left, other.left);
    final h = math.min(bottom, other.bottom) - math.max(top, other.top);
    if (w <= 0 || h <= 0) return 0;
    return w * h / (area + other.area - w * h);
  }
}

/// What moves against the background, with MOG2 on a small upright picture.
class Motion extends Vision {
  static const _width = 180;
  static const _columns = 9;
  final cv.BackgroundSubtractorMOG2 _background =
      cv.BackgroundSubtractorMOG2.create(detectShadows: false);
  final cv.Mat _kernel = cv.getStructuringElement(cv.MORPH_RECT, (3, 3));
  final Upright _upright = Upright();

  @override
  Seen run(Picture picture) {
    final image = _upright.of(picture, _width);
    final w = image.cols, h = image.rows;
    final mask = _background.apply(image);
    image.dispose();
    final clean = cv.morphologyEx(mask, cv.MORPH_OPEN, _kernel);
    mask.dispose();
    final share = cv.countNonZero(clean) / (w * h);

    // Cells of 20 × 20 pixels with some motion in them.
    final cell = w ~/ _columns;
    final rows = h ~/ cell;
    final lit = Uint8List(_columns * rows);
    final data = clean.data;
    for (var y = 0; y < rows * cell; y++) {
      for (var x = 0; x < _columns * cell; x++) {
        if (data[y * w + x] != 0) {
          final column = picture.geometry.mirrored
              ? _columns - 1 - x ~/ cell
              : x ~/ cell;
          lit[(y ~/ cell) * _columns + column]++;
        }
      }
    }
    for (var i = 0; i < lit.length; i++) {
      lit[i] = lit[i] > cell * cell ~/ 8 ? 1 : 0;
    }

    final marks = <Mark>[Cells(_columns, rows, lit)];
    final (contours, hierarchy) = cv.findContours(
      clean,
      cv.RETR_EXTERNAL,
      cv.CHAIN_APPROX_SIMPLE,
    );
    cv.Rect? largest;
    var largestArea = w * h * 0.01;
    for (final contour in contours) {
      final box = cv.boundingRect(contour);
      final area = box.width * box.height;
      if (area > largestArea) {
        largest = box;
        largestArea = area.toDouble();
      }
    }
    contours.dispose();
    hierarchy.dispose();
    clean.dispose();
    if (largest != null) {
      Offset at(num x, num y) =>
          picture.uprightToPicture(x.toDouble(), y.toDouble(), w, h);
      final r = largest;
      marks.add(
        Outline([
          at(r.x, r.y),
          at(r.x + r.width, r.y),
          at(r.x + r.width, r.y + r.height),
          at(r.x, r.y + r.height),
        ], label: 'moving'),
      );
    }
    final percent = (share * 100).round();
    return Seen(
      percent == 0 ? 'nothing moves' : '$percent % of the picture moves',
      marks: marks,
    );
  }

  @override
  void dispose() {
    _background.dispose();
    _kernel.dispose();
    _upright.dispose();
  }
}

/// Points followed from frame to frame with Lucas–Kanade optical flow.
class Tracking extends Vision {
  static const _width = 360;
  static const _fewest = 40;
  final Upright _upright = Upright();
  cv.Mat? _last;
  cv.VecPoint2f? _points;

  @override
  Seen run(Picture picture) {
    final image = _upright.of(picture, _width).clone();
    final w = image.cols, h = image.rows;
    Offset at(double x, double y) => picture.uprightToPicture(x, y, w, h);
    final last = _last, points = _points;
    var from = <Offset>[], to = <Offset>[];
    var keep = <cv.Point2f>[];
    var dx = 0.0, dy = 0.0;
    if (last != null && points != null && points.isNotEmpty) {
      final (next, status, _) = cv.calcOpticalFlowPyrLK(
        last,
        image,
        points,
        cv.VecPoint2f.fromList(const []),
        winSize: (15, 15),
        maxLevel: 2,
      );
      final ok = status!.toList();
      final before = points.toList(), after = next.toList();
      for (var i = 0; i < after.length && i < ok.length; i++) {
        if (ok[i] == 0) continue;
        final a = before[i], b = after[i];
        if (b.x < 0 || b.y < 0 || b.x >= w || b.y >= h) continue;
        from.add(at(a.x, a.y));
        to.add(at(b.x, b.y));
        keep.add(b);
        dx += b.x - a.x;
        dy += b.y - a.y;
      }
      next.dispose();
      status.dispose();
    }
    if (keep.length < _fewest) {
      final found = cv.goodFeaturesToTrack(image, 80, 0.01, 10);
      keep = found.toList();
      found.dispose();
      from = [];
      to = [];
      dx = dy = 0;
    }
    _points?.dispose();
    _points = cv.VecPoint2f.fromList(keep);
    _last?.dispose();
    _last = image;

    final n = from.length;
    if (n == 0) {
      return Seen(
        keep.isEmpty ? 'nothing to follow' : 'found ${keep.length} points',
        marks: [Tracks(const [], [for (final p in keep) at(p.x, p.y)])],
      );
    }
    // In pixels of the picture as large as the frame.
    final full = picture.uprightSize.width / w;
    var mx = dx / n * full, my = dy / n * full;
    if (picture.geometry.mirrored) mx = -mx;
    final speed = math.sqrt(mx * mx + my * my);
    final where = speed < 1
        ? 'still'
        : 'moving ${_direction(mx, my)} ${speed.round()} px a frame';
    return Seen(
      '$n points, $where',
      marks: [Tracks(from, to)],
      direction: Offset(mx / picture.uprightSize.width, my /
          picture.uprightSize.height),
    );
  }

  static String _direction(double x, double y) {
    if (x.abs() > 2 * y.abs()) return x > 0 ? 'right' : 'left';
    if (y.abs() > 2 * x.abs()) return y > 0 ? 'down' : 'up';
    return '${y > 0 ? 'down' : 'up'} and ${x > 0 ? 'right' : 'left'}';
  }

  @override
  void dispose() {
    _upright.dispose();
    _last?.dispose();
    _points?.dispose();
  }
}

/// ArUco markers of 4 × 4 bits, on Y at half its size.
class Markers extends Vision {
  Markers()
    : _detector = cv.ArucoDetector.create(
        cv.ArucoDictionary.predefined(cv.PredefinedDictionaryType.DICT_4X4_50),
        cv.ArucoDetectorParameters.empty(),
      );

  final cv.ArucoDetector _detector;
  final cv.Mat _half = cv.Mat.empty();

  @override
  Seen run(Picture picture) {
    final gray = picture.gray();
    cv.resize(
      gray,
      (picture.width ~/ 2, picture.height ~/ 2),
      dst: _half,
      interpolation: cv.INTER_AREA,
    );
    gray.dispose();
    final (corners, ids, rejected) = _detector.detectMarkers(_half);
    final names = ids.toList();
    final marks = <Mark>[
      for (var i = 0; i < corners.length && i < names.length; i++)
        Outline(
          _places(corners[i], (x, y) => picture.toPicture(x, y, 2)),
          label: 'id ${names[i]}',
        ),
    ];
    corners.dispose();
    ids.dispose();
    rejected.dispose();
    final sorted = [...names]..sort();
    return Seen(
      names.isEmpty
          ? 'no marker'
          : '${_count(names.length, 'marker')}: ${sorted.join(', ')}',
      marks: marks,
    );
  }

  @override
  void dispose() {
    _detector.dispose();
    _half.dispose();
  }
}

/// How sharp the middle of the picture is: the variance of its Laplacian.
class Sharpness extends Vision {
  /// The level above which a picture is sharp.
  static const sharp = 100.0;

  @override
  Seen run(Picture picture) {
    final gray = picture.gray();
    final w = picture.width ~/ 2, h = picture.height ~/ 2;
    final x = picture.width ~/ 4, y = picture.height ~/ 4;
    final middle = gray.region(cv.Rect(x, y, w, h));
    final laplacian = cv.laplacian(middle, cv.MatType.CV_16S);
    final (_, deviation) = cv.meanStdDev(laplacian);
    final level = deviation.val1 * deviation.val1;
    laplacian.dispose();
    middle.dispose();
    gray.dispose();
    final corners = [
      picture.toPicture(x.toDouble(), y.toDouble()),
      picture.toPicture((x + w).toDouble(), y.toDouble()),
      picture.toPicture((x + w).toDouble(), (y + h).toDouble()),
      picture.toPicture(x.toDouble(), (y + h).toDouble()),
    ];
    return Seen(
      '${level >= sharp ? 'in focus' : 'blurred'}: ${level.round()}, sharp '
      'from ${sharp.round()}',
      marks: [Outline(corners)],
      level: level,
    );
  }
}

/// The colors [ColorPatch] finds: hue ranges of OpenCV (0–180).
enum Hue {
  red('red', [(0, 10), (170, 180)]),
  green('green', [(40, 85)]),
  blue('blue', [(95, 130)]),
  yellow('yellow', [(18, 35)]);

  const Hue(this.label, this.ranges);

  final String label;
  final List<(int, int)> ranges;
}

/// The largest patch of one color, on a small upright picture.
class ColorPatch extends Vision {
  static const _width = 160;
  Hue _hue = Hue.red;
  final Upright _upright = Upright();
  final cv.Mat _kernel = cv.getStructuringElement(cv.MORPH_ELLIPSE, (5, 5));

  @override
  void receive(Object? message) {
    if (message is String) _hue = Hue.values.byName(message);
  }

  @override
  Seen run(Picture picture) {
    final image = _upright.of(picture, _width, color: true);
    final w = image.cols, h = image.rows;
    final hsv = cv.cvtColor(image, cv.COLOR_BGR2HSV);
    image.dispose();
    cv.Mat? mask;
    for (final (low, high) in _hue.ranges) {
      final part = cv.inRangebyScalar(
        hsv,
        cv.Scalar(low.toDouble(), 110, 60),
        cv.Scalar(high.toDouble(), 255, 255),
      );
      if (mask == null) {
        mask = part;
      } else {
        final both = cv.bitwiseOR(mask, part);
        mask.dispose();
        part.dispose();
        mask = both;
      }
    }
    hsv.dispose();
    final clean = cv.morphologyEx(mask!, cv.MORPH_OPEN, _kernel);
    mask.dispose();
    final (contours, hierarchy) = cv.findContours(
      clean,
      cv.RETR_EXTERNAL,
      cv.CHAIN_APPROX_SIMPLE,
    );
    clean.dispose();
    hierarchy.dispose();
    cv.VecPoint? largest;
    var largestArea = w * h * 0.002;
    for (final contour in contours) {
      final area = cv.contourArea(contour);
      if (area > largestArea) {
        largest = contour;
        largestArea = area;
      }
    }
    if (largest == null) {
      contours.dispose();
      return Seen('no ${_hue.label}');
    }
    final (center, radius) = cv.minEnclosingCircle(largest);
    contours.dispose();
    final percent = largestArea / (w * h) * 100;
    final share = percent < 10
        ? percent.toStringAsFixed(1)
        : percent.round().toString();
    final place = picture.uprightToPicture(center.x, center.y, w, h);
    final label = '${_hue.label} · $share %';
    return Seen(
      '${_hue.label}, $share % of the picture, ${_where(place)}',
      marks: [Ring(place, radius / w, label: label)],
    );
  }

  static String _where(Offset p) {
    final row = p.dy < 1 / 3
        ? 'top'
        : p.dy < 2 / 3
        ? 'middle'
        : 'low';
    final column = p.dx < 1 / 3
        ? 'left'
        : p.dx < 2 / 3
        ? 'center'
        : 'right';
    return row == 'middle' && column == 'center' ? 'in the middle' : '$row $column';
  }

  @override
  void dispose() {
    _upright.dispose();
    _kernel.dispose();
  }
}

const _coco = [
  'person', 'bicycle', 'car', 'motorcycle', 'airplane', 'bus', 'train', //
  'truck', 'boat', 'traffic light', 'fire hydrant', 'stop sign', //
  'parking meter', 'bench', 'bird', 'cat', 'dog', 'horse', 'sheep', 'cow', //
  'elephant', 'bear', 'zebra', 'giraffe', 'backpack', 'umbrella', 'handbag', //
  'tie', 'suitcase', 'frisbee', 'skis', 'snowboard', 'sports ball', 'kite', //
  'baseball bat', 'baseball glove', 'skateboard', 'surfboard', //
  'tennis racket', 'bottle', 'wine glass', 'cup', 'fork', 'knife', 'spoon', //
  'bowl', 'banana', 'apple', 'sandwich', 'orange', 'broccoli', 'carrot', //
  'hot dog', 'pizza', 'donut', 'cake', 'chair', 'couch', 'potted plant', //
  'bed', 'dining table', 'toilet', 'tv', 'laptop', 'mouse', 'remote', //
  'keyboard', 'cell phone', 'microwave', 'oven', 'toaster', 'sink', //
  'refrigerator', 'book', 'clock', 'vase', 'scissors', 'teddy bear', //
  'hair drier', 'toothbrush',
];
