import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:image_picker/image_picker.dart';

/// Whether the photo picker is open: a second tap meanwhile is ignored.
bool _picking = false;

/// The scanner's photo buttons in the demo and the showcase: picks a photo
/// from the gallery and reads it with [controller], which shows the codes
/// found or says there is none.
void pickPhoto(ScannerController controller) => unawaited(_pick(controller));

Future<void> _pick(ScannerController controller) async {
  if (_picking) {
    return;
  }
  _picking = true;
  final XFile? file;
  try {
    file = await ImagePicker().pickImage(source: ImageSource.gallery);
  } on PlatformException {
    // No access to the photos.
    return;
  } finally {
    _picking = false;
  }
  if (file == null) {
    return;
  }
  try {
    await controller.readImage(await file.readAsBytes());
  } on ImageDecodeException {
    // Not an image.
  } on EngineException {
    // The next read starts the engine again.
  }
}
