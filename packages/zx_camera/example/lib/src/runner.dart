// The work on the frames of both camera plugins: works.c and OpenCV natively,
// the same pixel work in Dart on the web.
export 'web/runner_web.dart' if (dart.library.ffi) 'native/runner_native.dart';
