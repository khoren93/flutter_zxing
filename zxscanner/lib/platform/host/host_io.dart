import 'dart:io';
import 'dart:typed_data';

import 'package:url_launcher/url_launcher.dart';

import 'host_types.dart';

/// The folder of the last file handed on: removed with the next one, so
/// contact cards and events do not pile up in the temporary folder.
Directory? _last;

/// Writes [bytes] to a temporary file called [name] and opens it with the
/// system's default app for it: Contacts for a `.vcf`, the calendar for an
/// `.ics`, a PDF viewer that prints. `false` when no app took it.
Future<bool> handFile(
  Uint8List bytes,
  String name,
  String mimeType, {
  bool view = false,
}) async {
  try {
    final Directory? previous = _last;
    if (previous != null && previous.existsSync()) {
      await previous.delete(recursive: true);
    }
    final Directory dir = await Directory.systemTemp.createTemp('zxscanner');
    _last = dir;
    final File file = File('${dir.path}${Platform.pathSeparator}$name');
    await file.writeAsBytes(bytes, flush: true);
    return await launchUrl(Uri.file(file.path));
  } on Exception {
    return false;
  }
}

/// The folder of [writeTempFile], made once.
Directory? _temp;

/// Writes [bytes] to a temporary file called [name], kept for the app's
/// run; its path, `null` when it could not be written.
Future<String?> writeTempFile(String name, Uint8List bytes) async {
  try {
    final Directory dir = _temp ??= await Directory.systemTemp.createTemp(
      'zxscanner',
    );
    final File file = File('${dir.path}${Platform.pathSeparator}$name');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  } on Exception {
    return null;
  }
}

/// Runs [program] with [arguments]; `null` when it is not there.
Future<CommandRun?> runCommand(String program, List<String> arguments) async {
  try {
    final ProcessResult r = await Process.run(program, arguments);
    return (exitCode: r.exitCode, output: '${r.stdout}');
  } on ProcessException {
    return null;
  }
}

/// The value of the environment variable [name], `null` when it is not set.
String? environmentValue(String name) => Platform.environment[name];
