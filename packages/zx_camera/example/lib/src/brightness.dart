// The brightness of the Processors tab: a native processor where there is C,
// a Dart one on the web.
export 'web/brightness_web.dart'
    if (dart.library.ffi) 'native/brightness_native.dart';
