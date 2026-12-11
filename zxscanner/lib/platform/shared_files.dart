import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/import/import_models.dart';
import 'entry_links.dart';
import 'shared/shared_files.dart' as shared;
import 'system_channel.dart';

/// Takes the files and text shared to the app from another one, each
/// once. On the web they come through the service worker (Web Share
/// Target); on Android, iOS and macOS the runner keeps them
/// ([ChannelSharedFiles]); on Windows and Linux they are on the command
/// line ([ArgumentSharedFiles]).
typedef TakeShared = Future<List<ImportFile>> Function();

/// The files shared to the app or opened with it, as the runner keeps
/// them until asked (`takeShared` over `zxscanner/system`): a list of
/// `{path, name, mime, temporary}`. Android copies what another app shares
/// into its cache, iOS and macOS take it from the share extension's App
/// Group folder; those copies are temporary and deleted once read. Files
/// the Mac opens the app with are the user's own and stay.
class ChannelSharedFiles {
  const ChannelSharedFiles([this._channel = systemChannel]);

  final MethodChannel _channel;

  Future<List<ImportFile>> take() async {
    final List<Object?> entries;
    try {
      entries =
          await _channel.invokeListMethod<Object?>('takeShared') ??
          const <Object?>[];
    } on MissingPluginException {
      return const <ImportFile>[];
    } on PlatformException {
      return const <ImportFile>[];
    }
    final List<ImportFile> files = <ImportFile>[];
    for (final Object? entry in entries) {
      if (entry is! Map || entry['path'] is! String) {
        continue;
      }
      final ImportFile? file = await shared.readSharedFile(
        entry['path'] as String,
        name: entry['name'] as String?,
        mime: entry['mime'] as String?,
        temporary: entry['temporary'] == true,
      );
      if (file != null) {
        files.add(file);
      }
    }
    return files;
  }
}

/// Windows and Linux: "Open with" starts the app with the files as
/// arguments, or hands them to the running app ([LaterLaunches]). Each is
/// read once.
class ArgumentSharedFiles {
  ArgumentSharedFiles(this.arguments, [this.later]);

  /// The command line, without the program.
  final List<String> arguments;

  /// The launches after the first one, whose files come later.
  final LaterLaunches? later;

  bool _taken = false;

  Future<List<ImportFile>> take() async {
    final List<String> paths = <String>[
      if (!_taken) ...sharedArgumentPaths(arguments),
      ...?later?.takeFiles(),
    ];
    _taken = true;
    final List<ImportFile> files = <ImportFile>[];
    for (final String path in paths) {
      if (await shared.readSharedFile(path) case final ImportFile file) {
        files.add(file);
      }
    }
    return files;
  }
}

/// The pictures and PDFs among [arguments]: paths, or `file:` URIs as some
/// Linux file managers pass them. Flags and links are left out.
List<String> sharedArgumentPaths(List<String> arguments) {
  final List<String> paths = <String>[];
  for (final String argument in arguments) {
    final String value = argument.trim();
    if (value.isEmpty || value.startsWith('-')) {
      continue;
    }
    String path = value;
    if (value.startsWith('file:')) {
      try {
        path = Uri.parse(value).toFilePath();
      } on Object {
        continue;
      }
    } else if (RegExp('^[a-zA-Z][a-zA-Z0-9+.-]+://').hasMatch(value)) {
      continue;
    }
    if (importKindOf(path) != null) {
      paths.add(path);
    }
  }
  return paths;
}

/// The system's shared files; tests put a fake in its place.
final Provider<TakeShared> sharedFilesProvider = Provider<TakeShared>((
  Ref ref,
) {
  if (kIsWeb) {
    return shared.takeSharedFiles;
  }
  return switch (defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.macOS => const ChannelSharedFiles().take,
    TargetPlatform.windows || TargetPlatform.linux => ArgumentSharedFiles(
      ref.watch(launchArgumentsProvider),
      ref.watch(laterLaunchesProvider),
    ).take,
    _ => () async => const <ImportFile>[],
  };
});
