import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/src/web/sensor_turn.dart';

void main() {
  // As Safari on an iPhone 17 Pro Max gives them: frames 1920x1080 whatever
  // the screen, the video 1080x1920 upright and 1920x1080 lying.
  int? turn({
    required bool front,
    required int angle,
    int frameWidth = 1920,
    int frameHeight = 1080,
    required bool videoUpright,
  }) => sensorTurn(
    front: front,
    screenAngle: angle,
    frameWidth: frameWidth,
    frameHeight: frameHeight,
    videoWidth: videoUpright ? 1080 : 1920,
    videoHeight: videoUpright ? 1920 : 1080,
  );

  test('the back camera turns as measured on an iPhone', () {
    expect(turn(front: false, angle: 0, videoUpright: true), 90);
    expect(turn(front: false, angle: 90, videoUpright: false), 0);
    expect(turn(front: false, angle: 270, videoUpright: false), 180);
    expect(turn(front: false, angle: 180, videoUpright: true), 270);
  });

  test('the front camera turns the other way', () {
    expect(turn(front: true, angle: 0, videoUpright: true), 90);
    expect(turn(front: true, angle: 270, videoUpright: false), 0);
    expect(turn(front: true, angle: 90, videoUpright: false), 180);
    expect(turn(front: true, angle: 180, videoUpright: true), 270);
  });

  test('an angle below zero is the same angle', () {
    expect(turn(front: false, angle: -90, videoUpright: false), 180);
  });

  test('no turn while the video has not turned with the screen yet', () {
    // Seen while the phone turned: the screen upright, the video lying.
    expect(turn(front: false, angle: 0, videoUpright: false), isNull);
    expect(turn(front: false, angle: 270, videoUpright: true), isNull);
    expect(turn(front: true, angle: 90, videoUpright: true), isNull);
  });

  test('a frame upright already is not turned', () {
    expect(
      turn(
        front: false,
        angle: 0,
        frameWidth: 1080,
        frameHeight: 1920,
        videoUpright: true,
      ),
      0,
    );
  });

  test('a video without a size yet does not hold the frame back', () {
    expect(
      sensorTurn(
        front: false,
        screenAngle: 0,
        frameWidth: 1920,
        frameHeight: 1080,
        videoWidth: 0,
        videoHeight: 0,
      ),
      90,
    );
  });
}
