import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/entry_links.dart';
import 'shared_files.dart';

/// The app's links (`zxscanner://…`) the system hands over where Flutter
/// does not route them itself. Android and iOS pass them to the router
/// (Flutter's deep linking), and the web has its address: there this gives
/// none.
abstract interface class EntryLinks {
  /// The link the app was started with, once; `null` for none.
  Future<Uri?> initial();

  /// The links opened while the app runs.
  Stream<Uri> get links;
}

/// No links of its own: the system routes them, or has none.
class NoEntryLinks implements EntryLinks {
  const NoEntryLinks();

  @override
  Future<Uri?> initial() async => null;

  @override
  Stream<Uri> get links => const Stream<Uri>.empty();
}

/// macOS: the runner keeps the links the system opens the app with
/// (`macos/Runner/AppDelegate.swift`) until this asks for them, and sends
/// the later ones over `zxscanner/entry`.
class ChannelEntryLinks implements EntryLinks {
  ChannelEntryLinks() {
    _channel.setMethodCallHandler(_handle);
  }

  static const MethodChannel _channel = MethodChannel('zxscanner/entry');

  final StreamController<Uri> _links = StreamController<Uri>.broadcast();

  Future<Object?> _handle(MethodCall call) async {
    if (call.method == 'open') {
      if (_parse(call.arguments) case final Uri link) {
        _links.add(link);
      }
    }
    return null;
  }

  @override
  Future<Uri?> initial() async {
    try {
      final List<Object?>? pending = await _channel.invokeListMethod<Object?>(
        'take',
      );
      // The last one is what the user opened last.
      for (final Object? link in (pending ?? const <Object?>[]).reversed) {
        if (_parse(link) case final Uri uri) {
          return uri;
        }
      }
    } on MissingPluginException {
      // A runner without the channel.
    } on PlatformException {
      // Nothing to open.
    }
    return null;
  }

  @override
  Stream<Uri> get links => _links.stream;
}

/// Windows and Linux: the system starts the app with the link as an
/// argument (`zxscanner.exe "zxscanner://scan"`), or with the pictures and
/// PDFs opened with it, which lead to [sharedLink].
class ArgumentEntryLinks implements EntryLinks {
  const ArgumentEntryLinks(this.arguments);

  /// The command line, without the program.
  final List<String> arguments;

  @override
  Future<Uri?> initial() async {
    for (final String argument in arguments) {
      if (_parse(argument) case final Uri uri) {
        return uri;
      }
    }
    if (sharedArgumentPaths(arguments).isNotEmpty) {
      return Uri.parse(sharedLink);
    }
    return null;
  }

  @override
  Stream<Uri> get links => const Stream<Uri>.empty();
}

/// [value] as one of the app's links; `null` for anything else.
Uri? _parse(Object? value) {
  if (value is! String) {
    return null;
  }
  final Uri? uri = Uri.tryParse(value.trim());
  return uri != null && uri.isScheme(linkScheme) ? uri : null;
}

/// The command line the app was started with; `main` fills it in.
final Provider<List<String>> launchArgumentsProvider = Provider<List<String>>(
  (Ref ref) => const <String>[],
);

/// The links of this system; tests put a fake in its place.
final Provider<EntryLinks> entryLinksProvider = Provider<EntryLinks>((Ref ref) {
  if (kIsWeb) {
    return const NoEntryLinks();
  }
  return switch (defaultTargetPlatform) {
    TargetPlatform.macOS => ChannelEntryLinks(),
    TargetPlatform.windows || TargetPlatform.linux => ArgumentEntryLinks(
      ref.watch(launchArgumentsProvider),
    ),
    _ => const NoEntryLinks(),
  };
});
