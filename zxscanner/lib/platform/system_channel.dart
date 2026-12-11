import 'package:flutter/services.dart';

/// The channel to the app's own code in the runners (Kotlin in
/// `android/app`, Swift in `ios/Runner` and `macos/Runner`, C++ in
/// `windows/runner`): the system's screens for contacts, events, Wi‑Fi,
/// eSIM, printing, the photo library and the screen's brightness; on
/// Android also the phone's biometric sensors, for the History lock.
const MethodChannel systemChannel = MethodChannel('zxscanner/system');
