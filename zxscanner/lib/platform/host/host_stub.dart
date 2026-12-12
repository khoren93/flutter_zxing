import 'dart:typed_data';

import 'host_types.dart';

/// Hands a file to the system: nowhere to hand it here.
Future<bool> handFile(
  Uint8List bytes,
  String name,
  String mimeType, {
  bool view = false,
}) async => false;

/// Writes a temporary file: no files here.
Future<String?> writeTempFile(String name, Uint8List bytes) async => null;

/// Runs a program: no programs here.
Future<CommandRun?> runCommand(String program, List<String> arguments) async =>
    null;

/// The value of an environment variable: none here.
String? environmentValue(String name) => null;
