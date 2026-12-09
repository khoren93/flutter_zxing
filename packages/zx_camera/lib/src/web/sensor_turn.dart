/// Degrees to turn a frame of the camera of an iPhone or an iPad clockwise to
/// make it upright, where the browser does not say (Safari, and every browser
/// of iOS, which are Safari inside).
///
/// Such a browser hands over the frames as the sensor gives them, landscape,
/// while the video shows them turned with the screen: the back camera by
/// 90 - [screenAngle] degrees, the front one by 90 + [screenAngle] degrees,
/// never mirrored.
///
/// Null for a frame that cannot be placed: the video turns a moment after
/// the screen, and in between the turn does not give the video its shape.
int? sensorTurn({
  required bool front,
  required int screenAngle,
  required int frameWidth,
  required int frameHeight,
  required int videoWidth,
  required int videoHeight,
}) {
  if (frameHeight > frameWidth) {
    // Upright already: the sensor is landscape.
    return 0;
  }
  final angle = screenAngle % 360;
  final turn = (front ? 90 + angle : 450 - angle) % 360;
  if (frameWidth == frameHeight ||
      videoWidth == videoHeight ||
      videoWidth == 0 ||
      videoHeight == 0) {
    return turn;
  }
  final uprightIsWide = turn % 180 == 0;
  final videoIsWide = videoWidth > videoHeight;
  return uprightIsWide == videoIsWide ? turn : null;
}
