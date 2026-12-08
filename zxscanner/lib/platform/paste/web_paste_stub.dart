import '../../features/import/import_models.dart';

/// Calls [onPaste] with what the browser pastes; only browsers have this
/// event (`web_paste_web.dart`). Returns how to stop listening.
void Function() listenToPaste(
  void Function(List<ImportFile> Function(String name) files) onPaste,
) => () {};
