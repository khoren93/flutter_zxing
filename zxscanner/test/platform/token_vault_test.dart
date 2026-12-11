import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/settings.dart';
import 'package:zxscanner/data/sync/sync_format.dart';
import 'package:zxscanner/platform/secret_store.dart';
import 'package:zxscanner/platform/sync/token_vault.dart';

import '../data/support.dart';
import '../support/memory_secret_store.dart';

Matcher _problem(SyncProblem problem) => throwsA(
  isA<SyncException>().having(
    (SyncException e) => e.problem,
    'problem',
    problem,
  ),
);

void main() {
  // A database in a file beside the one of each test.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late MemorySecretStore secrets;

  setUp(() {
    db = testDatabase();
    secrets = MemorySecretStore();
  });
  tearDown(() => db.close());

  /// The settings of a launch: what the database holds now.
  Future<SettingsStore> launch() async {
    final SettingsStore store = SettingsStore(db);
    await store.load();
    return store;
  }

  /// The settings table's rows, as text, from the database itself.
  Future<String> rows() async => <String>[
    for (final QueryRow r
        in await db.customSelect('SELECT key, value FROM settings').get())
      '${r.read<String>('key')}=${r.read<String>('value')}',
  ].join('\n');

  /// The settings of an older version, which kept the token in the table.
  Future<SettingsStore> older({Object? token = 'refresh-old'}) async {
    final SettingsStore before = await launch();
    before
      ..write(GoogleTokenVault.legacyKey, token)
      ..write('theme', 'dark');
    await before.flush();
    return launch();
  }

  /// Errors reported while [run] runs, kept from the test's output.
  Future<List<FlutterErrorDetails>> reported(
    Future<void> Function() run,
  ) async {
    final List<FlutterErrorDetails> errors = <FlutterErrorDetails>[];
    final FlutterExceptionHandler? was = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      await run();
    } finally {
      FlutterError.onError = was;
    }
    return errors;
  }

  test('moves the token of an older version into the secret store and wipes '
      'it from the database', () async {
    final SettingsStore settings = await older();
    expect(await rows(), contains('refresh-old'));
    final GoogleTokenVault vault = GoogleTokenVault(settings, secrets);

    expect(await vault.read(), 'refresh-old');
    await settings.flush();
    expect(secrets.secrets, <String, String>{
      GoogleTokenVault.key: 'refresh-old',
    });
    expect(settings[GoogleTokenVault.legacyKey], isNull);
    expect(await rows(), isNot(contains('refresh-old')));
    expect(await rows(), isNot(contains(GoogleTokenVault.legacyKey)));
    // Other settings stay.
    expect((await launch())['theme'], 'dark');
  });

  test('moves it once, before the first read or write', () async {
    final SettingsStore settings = await older();
    final GoogleTokenVault vault = GoogleTokenVault(settings, secrets);

    // At launch and from sync at the same time.
    final Future<void> launching = vault.migrate();
    final Future<String?> reading = vault.read();
    await launching;
    expect(await reading, 'refresh-old');

    // A later sign-in is not undone by a second move.
    await vault.write('refresh-new');
    await vault.migrate();
    expect(await vault.read(), 'refresh-new');

    // A new launch finds nothing left to move.
    final GoogleTokenVault next = GoogleTokenVault(await launch(), secrets);
    expect(await next.read(), 'refresh-new');
  });

  test('without an old token the secret store is not touched', () async {
    final GoogleTokenVault vault = GoogleTokenVault(
      await launch(),
      MemorySecretStore(broken: true),
    );
    expect(await reported(vault.migrate), isEmpty);
  });

  test('keeps, gives and forgets the token', () async {
    final GoogleTokenVault vault = GoogleTokenVault(await launch(), secrets);
    expect(await vault.read(), isNull);
    await vault.write('refresh');
    expect(await vault.read(), 'refresh');
    expect(await rows(), isNot(contains('refresh')));
    await vault.write(null);
    expect(await vault.read(), isNull);
    expect(secrets.secrets, isEmpty);
  });

  test('a store that fails wipes the old token all the same and asks to sign '
      'in again', () async {
    final SettingsStore settings = await older();
    secrets.broken = true;
    final GoogleTokenVault vault = GoogleTokenVault(settings, secrets);

    final List<FlutterErrorDetails> errors = await reported(vault.migrate);
    await settings.flush();
    // Never kept as plain text instead.
    expect(await rows(), isNot(contains('refresh-old')));
    expect(settings[GoogleTokenVault.legacyKey], isNull);
    // What was reported names the failure, not the token.
    expect(errors, hasLength(1));
    expect(errors.single.exception, isA<SecretStoreException>());
    expect('${errors.single.exception}', isNot(contains('refresh-old')));

    await expectLater(vault.read(), _problem(SyncProblem.secretStore));
    await expectLater(
      vault.write('refresh-new'),
      _problem(SyncProblem.secretStore),
    );

    // Once the keyring works, the user signs in again.
    secrets.broken = false;
    expect(await vault.read(), isNull);
  });

  test('an empty old value is only wiped', () async {
    final SettingsStore settings = await older(token: '');
    final GoogleTokenVault vault = GoogleTokenVault(settings, secrets);
    expect(await vault.read(), isNull);
    await settings.flush();
    expect(secrets.secrets, isEmpty);
    expect(await rows(), isNot(contains(GoogleTokenVault.legacyKey)));
  });

  test('the moved token leaves no bytes in the database file', () async {
    final Directory dir = await Directory.systemTemp.createTemp('zxs-vault');
    addTearDown(() => dir.delete(recursive: true));
    final File file = File('${dir.path}/zxscanner.sqlite');
    const String token = '1//refresh-token-that-must-go';
    bool inFile() => latin1.decode(file.readAsBytesSync()).contains(token);

    AppDatabase open() => testDatabase(NativeDatabase(file));
    final AppDatabase before = open();
    final SettingsStore old = SettingsStore(before);
    await old.load();
    old
      ..write(GoogleTokenVault.legacyKey, token)
      ..write('theme', 'dark');
    await old.flush();
    await before.close();
    expect(inFile(), isTrue);

    final AppDatabase now = open();
    final SettingsStore settings = SettingsStore(now);
    await settings.load();
    expect(await GoogleTokenVault(settings, secrets).read(), token);
    await settings.flush();
    await now.close();
    expect(inFile(), isFalse);
  });

  test('the in-memory store fails as a missing keyring does', () async {
    final MemorySecretStore broken = MemorySecretStore(broken: true);
    await expectLater(broken.read('k'), throwsA(isA<SecretStoreException>()));
    await expectLater(
      broken.write('k', 'v'),
      throwsA(isA<SecretStoreException>()),
    );
    broken.broken = false;
    await broken.write('k', 'v');
    expect(await broken.read('k'), 'v');
    await broken.write('k', null);
    expect(await broken.read('k'), isNull);
  });
}
