// The neural networks of the real tasks. `make camera-models` downloads them
// into assets/models/; the app copies them into its own folder, where OpenCV
// reads them by their paths, also in another isolate.
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../works.dart';

/// A file of a network.
enum Model {
  faces('face_detection_yunet_2023mar.onnx'),
  objects('object_detection_nanodet_2022nov.onnx'),
  qrDetector('detect.prototxt'),
  qrDetectorWeights('detect.caffemodel'),
  qrScale('sr.prototxt'),
  qrScaleWeights('sr.caffemodel');

  const Model(this.file);

  /// Its name in assets/models/.
  final String file;

  /// The files [work] needs.
  static List<Model> of(Work work) => switch (work) {
    Work.faces => const [faces],
    Work.objects => const [objects],
    Work.codes => const [
      qrDetector,
      qrDetectorWeights,
      qrScale,
      qrScaleWeights,
    ],
    _ => const [],
  };
}

/// The models a task needs, where OpenCV finds them.
class Models {
  const Models._(this._folder);

  /// The models in [folder], as they are: for the tests.
  @visibleForTesting
  const Models.at(String folder) : _folder = folder;

  /// No models: for the tasks that need none.
  static const none = Models._('');

  final String _folder;

  /// The path of [model].
  String path(Model model) => '$_folder/${model.file}';

  /// The models of [work], copied out of the app where they are not yet.
  /// Throws a [StateError] that says what to do if the app has none.
  static Future<Models> of(Work work) async {
    final needed = Model.of(work);
    if (needed.isEmpty) return none;
    final folder = Directory(
      '${(await getApplicationSupportDirectory()).path}/models',
    );
    await folder.create(recursive: true);
    for (final model in needed) {
      final ByteData data;
      try {
        data = await rootBundle.load('assets/models/${model.file}');
      } on Object {
        throw StateError(
          '${work.label} needs ${model.file}: run make camera-models, then '
          'build the app again.',
        );
      }
      final file = File('${folder.path}/${model.file}');
      if (!file.existsSync() || file.lengthSync() != data.lengthInBytes) {
        await file.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          flush: true,
        );
      }
    }
    return Models._(folder.path);
  }
}
