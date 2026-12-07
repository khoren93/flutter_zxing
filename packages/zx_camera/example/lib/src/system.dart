// What the app measures of itself: natively the system's numbers, on the web
// what a browser tells.
export 'web/system_web.dart' if (dart.library.ffi) 'native/system_native.dart';
