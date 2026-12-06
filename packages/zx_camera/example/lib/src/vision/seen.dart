// What a real task found in a frame: shapes in fractions of the picture as
// the screen shows it, and a line of words. It crosses isolates as it is.
import 'dart:typed_data';
import 'dart:ui' show Offset;

/// A shape drawn over the preview.
sealed class Mark {
  const Mark();
}

/// A closed outline through [points], such as a box or a page, with a
/// [label] at its first point.
final class Outline extends Mark {
  const Outline(this.points, {this.label, this.dots = const []});

  /// Its corners, in order.
  final List<Offset> points;

  /// Its name, if it has one.
  final String? label;

  /// Points inside it: the eyes of a face, the corners of a page.
  final List<Offset> dots;
}

/// Lines from where points were to where they are.
final class Tracks extends Mark {
  const Tracks(this.from, this.to);

  /// Where they were, and where they are, in the same order.
  final List<Offset> from;
  final List<Offset> to;
}

/// A circle around a place, [radius] a fraction of the picture's width.
final class Ring extends Mark {
  const Ring(this.center, this.radius, {this.label});

  final Offset center;
  final double radius;
  final String? label;
}

/// Cells of a grid that are lit: where the picture moves. [columns] by
/// [rows] cells over the whole picture, [lit] row by row.
final class Cells extends Mark {
  const Cells(this.columns, this.rows, this.lit);

  final int columns;
  final int rows;
  final Uint8List lit;
}

/// A small gray picture, [width] by [height]: the straightened page.
final class Gray {
  const Gray(this.width, this.height, this.pixels);

  final int width;
  final int height;
  final Uint8List pixels;
}

/// What a task found in one frame.
final class Seen {
  const Seen(
    this.summary, {
    this.marks = const [],
    this.text,
    this.page,
    this.level,
    this.direction,
  });

  /// Nothing found yet.
  static const nothing = Seen('nothing yet');

  /// In words, for the line under the numbers.
  final String summary;

  /// What to draw over the preview.
  final List<Mark> marks;

  /// What a code says.
  final String? text;

  /// The page, straightened.
  final Gray? page;

  /// A measure from 0 up: how sharp the picture is.
  final double? level;

  /// Where the points move, in fractions of the picture a frame.
  final Offset? direction;
}
