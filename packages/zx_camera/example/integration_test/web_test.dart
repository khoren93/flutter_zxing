// The web tests in one page, built once with dart2js and once with dart2wasm,
// in Chrome and Firefox with their fake cameras:
//
//   make web-test
@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'web_camera.dart' as camera;
import 'web_example.dart' as example;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('camera', camera.main);
  group('example', example.main);
}
