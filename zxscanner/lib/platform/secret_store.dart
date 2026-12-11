import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The system's store for secrets: the Keychain on iOS and macOS, a key of
/// the Android Keystore, data protection (DPAPI) on Windows, the Secret
/// Service (libsecret) on Linux. Tests replace it with a store in memory.
abstract interface class SecretStore {
  /// The secret under [key], or `null` when there is none. Throws
  /// [SecretStoreException] when the store cannot be used.
  Future<String?> read(String key);

  /// Keeps [value] under [key]; `null` removes it. Throws
  /// [SecretStoreException] when the store cannot be used.
  Future<void> write(String key, String? value);
}

/// The system's store could not be used: no keyring on Linux, a keychain
/// that refused, a key the system lost.
class SecretStoreException implements Exception {
  const SecretStoreException(this.detail);

  /// What failed, for logs; never holds a secret.
  final String detail;

  @override
  String toString() => 'SecretStoreException($detail)';
}

/// [SecretStore] through `flutter_secure_storage`.
class SystemSecretStore implements SecretStore {
  const SystemSecretStore();

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accountName: _service),
    // The file-based keychain of the login: the data protection keychain
    // needs a keychain-access-groups entitlement, and so a provisioning
    // profile of the team.
    mOptions: MacOsOptions(
      accountName: _service,
      usesDataProtectionKeychain: false,
    ),
  );

  /// The service the Keychain lists the items under.
  static const String _service = 'ZXScanner';

  @override
  Future<String?> read(String key) =>
      _guard('read', () => _storage.read(key: key));

  @override
  Future<void> write(String key, String? value) => _guard(
    'write',
    () => value == null
        ? _storage.delete(key: key)
        : _storage.write(key: key, value: value),
  );

  static Future<T> _guard<T>(String what, Future<T> Function() run) async {
    try {
      return await run();
    } on PlatformException catch (e) {
      // The code only: a message may quote what the system was given.
      throw SecretStoreException('$what: ${e.code}');
    } on MissingPluginException {
      throw SecretStoreException('$what: no plugin');
    } on Object catch (e) {
      throw SecretStoreException('$what: ${e.runtimeType}');
    }
  }
}

/// The secret store of this system; tests override it.
final Provider<SecretStore> secretStoreProvider = Provider<SecretStore>(
  (Ref ref) => const SystemSecretStore(),
);
