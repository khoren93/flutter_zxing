import 'package:pigeon/pigeon.dart';

// This file is where you define the interface between Dart code and host
// platform code. After editing this file, run, in tool/,
//   dart run pigeon --input messages.dart
// to re-generate all of the output files.
//
// If you add new platforms to your plugin, add the corresponding output
// options in the PigeonOptions below.
//
// To learn more about Pigeon, see https://pub.dev/packages/pigeon.

@ConfigurePigeon(
  PigeonOptions(
    basePath: '..',
    dartPackageName: 'zx_camera',
    dartOut: 'lib/src/messages.g.dart',
    cppHeaderOut: 'windows/messages.g.h',
    cppSourceOut: 'windows/messages.g.cpp',
    cppOptions: CppOptions(namespace: 'zx_camera'),
    gobjectHeaderOut: 'linux/messages.g.h',
    gobjectSourceOut: 'linux/messages.g.cc',
    kotlinOut: 'android/src/main/kotlin/com/markosyan/zx_camera/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.markosyan.zx_camera'),
    swiftOut: 'darwin/zx_camera/Sources/zx_camera/Messages.g.swift',
  ),
)
@HostApi()
abstract class ZxCameraPluginApi {
  /// Returns the system version of the host platform.
  String getPlatformVersion();
}
