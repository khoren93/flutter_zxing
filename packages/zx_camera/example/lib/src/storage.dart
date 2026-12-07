// Where the app keeps the last report: a file natively, the page's storage on
// the web.
export 'web/storage_web.dart'
    if (dart.library.ffi) 'native/storage_native.dart';
