// Every integration test of the example, in one launch of the app: each launch
// is a build, an install and a start of its own (about two minutes on the iOS
// simulator in CI), and a desktop app cannot be started twice in one
// `flutter test` run.
//
//   flutter test integration_test/app_test.dart -d <device>
//   flutter test integration_test/app_test.dart -d macos --plain-name corpus
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'corpus.dart' as corpus;
import 'ffi.dart' as ffi;
import 'reader_ui.dart' as reader_ui;
import 'reader_widget.dart' as reader_widget;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('corpus', corpus.main);
  group('ffi', ffi.main);
  group('reader UI', reader_ui.main);
  // Last: it puts a fake camera in place of the real one.
  group('reader widget', reader_widget.main);
}
