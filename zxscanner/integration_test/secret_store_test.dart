import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zxscanner/platform/secret_store.dart';

/// The system's secret store on a real device: the Keychain, the Android
/// Keystore, data protection on Windows, the Secret Service on Linux.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const SystemSecretStore store = SystemSecretStore();
  const String key = 'zxscanner-integration-test';

  testWidgets('keeps, gives and forgets a secret', (WidgetTester tester) async {
    addTearDown(() => store.write(key, null));
    await store.write(key, null);
    expect(await store.read(key), isNull);
    await store.write(key, 'first');
    await store.write(key, 'second');
    expect(await store.read(key), 'second');
    await store.write(key, null);
    expect(await store.read(key), isNull);
  });
}
