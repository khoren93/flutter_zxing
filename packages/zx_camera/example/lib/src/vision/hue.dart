// What the real tasks look for, for their overlays too.

/// The level of a sharp picture: the variance of its Laplacian.
const sharpLevel = 100.0;

/// The colors the color task finds: hue ranges of OpenCV (0–180).
enum Hue {
  red('red', [(0, 10), (170, 180)]),
  green('green', [(40, 85)]),
  blue('blue', [(95, 130)]),
  yellow('yellow', [(18, 35)]);

  const Hue(this.label, this.ranges);

  final String label;
  final List<(int, int)> ranges;
}
