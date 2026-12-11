import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../data/settings.dart';
import '../../data/sync/sync_format.dart';
import '../../data/sync/sync_store.dart';
import 'drive_store.dart';
import 'google_auth.dart';
import 'icloud_store.dart';
import 'loopback_auth_stub.dart' if (dart.library.io) 'loopback_auth.dart';

/// Where History syncs to.
enum SyncPlace {
  /// iCloud: iPhone, iPad and Mac.
  iCloud,

  /// The hidden app folder of the user's Google Drive: every system.
  drive,
}

/// What sync can use on this system; tests replace it.
abstract interface class SyncServices {
  /// The places offered here, in the order shown: iCloud first on Apple
  /// systems, then Google Drive.
  List<SyncPlace> get places;

  /// Whether this build can use [place]: it has the client id or the
  /// container.
  bool isSetUp(SyncPlace place);

  /// Signs in to [place] when it needs an account: returns the account's
  /// address when known. Throws [SignInCanceled] or [SyncException].
  Future<String?> signIn(SyncPlace place);

  /// Forgets the account of [place].
  Future<void> signOut(SyncPlace place);

  /// The storage of [place]; [interactive] lets it ask the user to sign
  /// in again (a tap on Sync now, not a sync at launch).
  SyncStore store(SyncPlace place, {required bool interactive});

  /// The kind of system, written into sync file names: `ios`, `android`,
  /// `macos`, `windows`, `linux` or `web`.
  String get platform;
}

/// [SyncServices] of the system the app runs on.
class SystemSyncServices implements SyncServices {
  SystemSyncServices({
    required this.target,
    required this.isWeb,
    required TokenVault vault,
    ICloudSyncStore? iCloud,
  }) : google = _google(target, isWeb, vault),
       iCloud = iCloud ?? ICloudSyncStore();

  final TargetPlatform target;
  final bool isWeb;
  final GoogleAuth google;
  final ICloudSyncStore iCloud;
  final http.Client _http = http.Client();

  static GoogleAuth _google(TargetPlatform t, bool web, TokenVault vault) {
    if (web) {
      return PluginGoogleAuth(clientId: GoogleClientIds.web);
    }
    return switch (t) {
      TargetPlatform.android => PluginGoogleAuth(
        serverClientId: GoogleClientIds.web,
      ),
      TargetPlatform.iOS => PluginGoogleAuth(clientId: GoogleClientIds.ios),
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => createLoopbackAuth(
        clientId: GoogleClientIds.desktop,
        clientSecret: GoogleClientIds.desktopSecret,
        vault: vault,
        openBrowser: (Uri url) async {
          if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
            throw const SyncException(SyncProblem.failed, 'no browser');
          }
        },
      ),
      TargetPlatform.fuchsia => const NoGoogleAuth(),
    };
  }

  /// Asks the native side what this build has: the iCloud container on
  /// Apple systems. Answers whether that changed [isSetUp].
  Future<bool> load() async => _apple && await iCloud.load();

  bool get _apple =>
      !isWeb &&
      (target == TargetPlatform.iOS || target == TargetPlatform.macOS);

  @override
  List<SyncPlace> get places => <SyncPlace>[
    if (_apple) SyncPlace.iCloud,
    SyncPlace.drive,
  ];

  @override
  bool isSetUp(SyncPlace place) => switch (place) {
    SyncPlace.iCloud => _apple && iCloud.configured,
    SyncPlace.drive => google.configured,
  };

  @override
  Future<String?> signIn(SyncPlace place) async {
    switch (place) {
      case SyncPlace.iCloud:
        if (!_apple || !await iCloud.load()) {
          throw const SyncException(SyncProblem.notSetUp);
        }
        if (!await iCloud.available()) {
          throw const SyncException(SyncProblem.signedOut);
        }
        return null;
      case SyncPlace.drive:
        final String? email = await google.signIn();
        return email ?? await _drive(interactive: false).account();
    }
  }

  @override
  Future<void> signOut(SyncPlace place) async {
    if (place == SyncPlace.drive) {
      await google.signOut();
    }
  }

  @override
  SyncStore store(SyncPlace place, {required bool interactive}) =>
      switch (place) {
        SyncPlace.iCloud => iCloud,
        SyncPlace.drive => _drive(interactive: interactive),
      };

  DriveSyncStore _drive({required bool interactive}) => DriveSyncStore(
    client: _http,
    token: ({bool renew = false}) =>
        google.token(renew: renew, interactive: interactive),
  );

  @override
  String get platform => isWeb ? 'web' : target.name.toLowerCase();
}

/// What sync can use here. The desktop refresh token lives in the settings
/// table under `sync.google`. Those watching hear again once the native
/// side has named the build's iCloud container.
final Provider<SyncServices> syncServicesProvider = Provider<SyncServices>((
  Ref ref,
) {
  final SettingsStore store = ref.watch(settingsStoreProvider);
  final SystemSyncServices services = SystemSyncServices(
    target: defaultTargetPlatform,
    isWeb: kIsWeb,
    vault: (
      read: () => switch (store['sync.google']) {
        final String token when token.isNotEmpty => token,
        _ => null,
      },
      write: (String? token) => store.write('sync.google', token),
    ),
  );
  unawaited(
    services.load().then((bool changed) {
      if (changed && ref.mounted) {
        ref.notifyListeners();
      }
    }),
  );
  return services;
});
