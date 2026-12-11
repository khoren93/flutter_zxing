import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/settings.dart';
import '../../data/sync/sync_format.dart';
import '../secret_store.dart';
import 'google_auth.dart';

/// Where the desktop sign-in to Google keeps its refresh token: the
/// system's [SecretStore], never the settings table, so the token stays out
/// of the database, its backups and the app's exports.
///
/// Versions before it kept the token in the settings table under
/// [legacyKey]; [migrate] moves it once.
class GoogleTokenVault {
  GoogleTokenVault(this._settings, this._secrets);

  final SettingsStore _settings;
  final SecretStore _secrets;

  /// The settings key older versions kept the token under.
  static const String legacyKey = 'sync.google';

  /// The key of the token in the [SecretStore].
  static const String key = 'google-refresh-token';

  Future<void>? _moved;

  /// Moves a token kept under [legacyKey] into the secret store and wipes
  /// it from the database; once, and before any read or write. Never
  /// throws: a token the store refused is wiped all the same, never kept
  /// as plain text, and sync asks to sign in again.
  Future<void> migrate() => _moved ??= _move();

  Future<void> _move() async {
    final Object? old = _settings[legacyKey];
    if (old == null) {
      return;
    }
    try {
      if (old is String && old.isNotEmpty) {
        await _secrets.write(key, old);
      }
    } on SecretStoreException catch (e, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: e,
          stack: stack,
          library: 'zxscanner sync',
          context: ErrorDescription('while moving the Google sign-in'),
        ),
      );
    } finally {
      await _settings.erase(legacyKey);
    }
  }

  /// The token, or `null` when signed out. Throws [SyncException] with
  /// [SyncProblem.secretStore] when the store cannot be used.
  Future<String?> read() async {
    await migrate();
    final String? token = await _guard(() => _secrets.read(key));
    return token == null || token.isEmpty ? null : token;
  }

  /// Keeps [token]; `null` forgets it. Throws [SyncException] with
  /// [SyncProblem.secretStore] when the store cannot be used.
  Future<void> write(String? token) async {
    await migrate();
    await _guard(() => _secrets.write(key, token));
  }

  /// This vault for [GoogleAuth].
  TokenVault get vault => (read: read, write: write);

  static Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on SecretStoreException catch (e) {
      throw SyncException(SyncProblem.secretStore, e.detail);
    }
  }
}

/// The vault of the desktop sign-in to Google.
final Provider<GoogleTokenVault> googleTokenVaultProvider =
    Provider<GoogleTokenVault>(
      (Ref ref) => GoogleTokenVault(
        ref.watch(settingsStoreProvider),
        ref.watch(secretStoreProvider),
      ),
    );
