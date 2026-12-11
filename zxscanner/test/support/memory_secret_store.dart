import 'package:zxscanner/platform/secret_store.dart';

/// A [SecretStore] in memory; [broken] makes every call fail, as a Linux
/// session without a keyring does.
class MemorySecretStore implements SecretStore {
  MemorySecretStore({this.broken = false});

  final Map<String, String> secrets = <String, String>{};
  bool broken;

  @override
  Future<String?> read(String key) async {
    _check();
    return secrets[key];
  }

  @override
  Future<void> write(String key, String? value) async {
    _check();
    if (value == null) {
      secrets.remove(key);
    } else {
      secrets[key] = value;
    }
  }

  void _check() {
    if (broken) {
      throw const SecretStoreException('no keyring');
    }
  }
}
