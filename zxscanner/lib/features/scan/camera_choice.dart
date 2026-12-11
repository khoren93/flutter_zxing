import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';

import '../../data/settings.dart';

/// The camera last used: the side on phones and tablets, and on computers
/// and the web the webcam and whether its picture is mirrored.
@immutable
final class CameraChoice {
  const CameraChoice({
    this.facing = CameraFacing.back,
    this.webcam,
    this.mirror = PreviewMirror.auto,
  });

  /// The side of the phone's camera.
  final CameraFacing facing;

  /// The id of the webcam chosen; `null` for the system's first. One that
  /// is unplugged gives way to the first.
  final String? webcam;

  /// Whether the webcam's picture is a mirror image.
  final PreviewMirror mirror;

  @override
  bool operator ==(Object other) =>
      other is CameraChoice &&
      other.facing == facing &&
      other.webcam == webcam &&
      other.mirror == mirror;

  @override
  int get hashCode => Object.hash(facing, webcam, mirror);
}

/// The camera last used. Kept between launches.
final NotifierProvider<CameraChoiceNotifier, CameraChoice>
cameraChoiceProvider = NotifierProvider<CameraChoiceNotifier, CameraChoice>(
  CameraChoiceNotifier.new,
);

/// Holds the [CameraChoice].
class CameraChoiceNotifier extends StoredNotifier<CameraChoice> {
  CameraChoiceNotifier() : super('scan.camera', const CameraChoice());

  @override
  CameraChoice decode(Object json) {
    final Map<String, Object?> map = (json as Map<Object?, Object?>)
        .cast<String, Object?>();
    return CameraChoice(
      facing:
          CameraFacing.values.asNameMap()[map['facing']] ?? CameraFacing.back,
      webcam: map['webcam'] as String?,
      mirror:
          PreviewMirror.values.asNameMap()[map['mirror']] ?? PreviewMirror.auto,
    );
  }

  @override
  Object encode(CameraChoice value) => <String, Object?>{
    'facing': value.facing.name,
    'webcam': value.webcam,
    'mirror': value.mirror.name,
  };

  /// The phone's camera turned to [facing].
  void face(CameraFacing facing) {
    if (facing != state.facing) {
      save(
        CameraChoice(
          facing: facing,
          webcam: state.webcam,
          mirror: state.mirror,
        ),
      );
    }
  }

  /// The webcam [id] was chosen.
  void chooseWebcam(String id) => save(
    CameraChoice(facing: state.facing, webcam: id, mirror: state.mirror),
  );

  /// The webcam's picture mirrored or not.
  void setMirror(PreviewMirror mirror) => save(
    CameraChoice(facing: state.facing, webcam: state.webcam, mirror: mirror),
  );
}
