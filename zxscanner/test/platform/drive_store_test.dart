import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/sync/sync_engine.dart';
import 'package:zxscanner/data/sync/sync_format.dart';
import 'package:zxscanner/data/sync/sync_store.dart';
import 'package:zxscanner/platform/sync/drive_store.dart';

/// The parts of Drive v3 that sync uses, over a map, with a page size of
/// two files so listing pages.
class _FakeDrive {
  final Map<String, (String, String, DateTime)> files =
      <String, (String, String, DateTime)>{};
  final List<http.Request> requests = <http.Request>[];
  int _ids = 0;

  /// Answers with these statuses first, one a request.
  final List<int> failWith = <int>[];
  String failBody = '';

  late final MockClient client = MockClient((http.Request r) async {
    requests.add(r);
    if (failWith.isNotEmpty) {
      return http.Response(failBody, failWith.removeAt(0));
    }
    final String path = r.url.path;
    if (r.method == 'GET' && path == '/drive/v3/files') {
      expect(r.url.queryParameters['spaces'], 'appDataFolder');
      final List<String> ids = files.keys.toList();
      final int from = int.parse(r.url.queryParameters['pageToken'] ?? '0');
      final int to = from + 2 < ids.length ? from + 2 : ids.length;
      return http.Response(
        jsonEncode(<String, Object?>{
          'files': <Object?>[
            for (final String id in ids.sublist(from, to))
              <String, Object?>{
                'id': id,
                'name': files[id]!.$1,
                'modifiedTime': files[id]!.$3.toIso8601String(),
              },
          ],
          if (to < ids.length) 'nextPageToken': '$to',
        }),
        200,
      );
    }
    if (r.method == 'POST' && path == '/upload/drive/v3/files') {
      expect(r.url.queryParameters['uploadType'], 'multipart');
      final String boundary = r.headers['Content-Type']!.split('boundary=')[1];
      final List<String> parts = r.body.split('--$boundary');
      final Map<String, Object?> meta = jsonDecode(
        parts[1].split('\r\n\r\n')[1].trim(),
      ) as Map<String, Object?>;
      expect(meta['parents'], <String>['appDataFolder']);
      final String text = parts[2].split('\r\n\r\n')[1];
      final String id = 'f${++_ids}';
      files[id] = (
        meta['name']! as String,
        text.substring(0, text.length - 2),
        DateTime.utc(2026, 12, 11, 9, _ids),
      );
      return http.Response(jsonEncode(<String, String>{'id': id}), 200);
    }
    final String id = path.split('/').last;
    if (r.method == 'GET' && path.startsWith('/drive/v3/files/')) {
      expect(r.url.queryParameters['alt'], 'media');
      final (String, String, DateTime)? f = files[id];
      return f == null
          ? http.Response('{"error":{"code":404}}', 404)
          : http.Response.bytes(utf8.encode(f.$2), 200);
    }
    if (r.method == 'DELETE') {
      return http.Response('', files.remove(id) == null ? 404 : 204);
    }
    if (path == '/drive/v3/about') {
      return http.Response('{"user":{"emailAddress":"user@example.com"}}', 200);
    }
    return http.Response('not here', 400);
  });
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late _FakeDrive drive;
  late List<bool> renewals;

  DriveSyncStore store() => DriveSyncStore(
    client: drive.client,
    token: ({bool renew = false}) async {
      renewals.add(renew);
      return renew ? 'fresh' : 'stale';
    },
  );

  setUp(() {
    drive = _FakeDrive();
    renewals = <bool>[];
  });

  test('writes, lists over pages, reads and removes files', () async {
    final DriveSyncStore s = store();
    for (int i = 1; i <= 3; i++) {
      await s.write('zxs1.d.0000000$i.delta.web.json', '{"n":$i,"ü":"✓"}');
    }
    final List<SyncFile> files = await s.list();
    expect(files.map((SyncFile f) => f.name), <String>[
      'zxs1.d.00000001.delta.web.json',
      'zxs1.d.00000002.delta.web.json',
      'zxs1.d.00000003.delta.web.json',
    ]);
    expect(files.first.modified, DateTime.utc(2026, 12, 11, 9, 1));
    expect(await s.read(files[1]), '{"n":2,"ü":"✓"}');

    await s.remove(files[1]);
    await s.remove(files[1]);
    await expectLater(s.read(files[1]), throwsA(isA<SyncFileGone>()));
    expect(await s.account(), 'user@example.com');

    final http.Request first = drive.requests.first;
    expect(first.headers['Authorization'], 'Bearer stale');
    expect(first.headers['User-Agent'], startsWith('ZXScanner/2.0 (+https://'));
    // Only the hidden app folder, and only this app's files.
    expect(
      drive.requests
          .where((http.Request r) => r.url.path == '/drive/v3/files')
          .every(
            (http.Request r) =>
                r.url.queryParameters['q']!.contains("name contains 'zxs1.'"),
          ),
      isTrue,
    );
  });

  test('a refused token is renewed once', () async {
    drive.failWith.add(401);
    expect(await store().list(), isEmpty);
    expect(renewals, <bool>[false, true]);
    expect(drive.requests.last.headers['Authorization'], 'Bearer fresh');

    drive.failWith.addAll(<int>[401, 401]);
    await expectLater(store().list(), _problem(SyncProblem.signedOut));
  });

  test('errors become problems the Sync page can name', () async {
    drive
      ..failWith.add(403)
      ..failBody = jsonEncode(<String, Object?>{
        'error': <String, Object?>{
          'errors': <Object?>[
            <String, String>{'reason': 'storageQuotaExceeded'},
          ],
        },
      });
    await expectLater(store().write('x', '{}'), _problem(SyncProblem.full));

    drive.failWith.add(503);
    await expectLater(store().list(), _problem(SyncProblem.offline));

    drive.failWith.add(400);
    await expectLater(store().list(), _problem(SyncProblem.failed));

    final DriveSyncStore down = DriveSyncStore(
      client: MockClient(
        (http.Request r) async => throw http.ClientException('no network'),
      ),
      token: ({bool renew = false}) async => 't',
    );
    await expectLater(down.list(), _problem(SyncProblem.offline));
  });

  test('two devices sync through Drive', () async {
    AppDatabase device(String name) {
      int ids = 0;
      DateTime time = DateTime.utc(2026, 12, 11, 9);
      return AppDatabase(
        NativeDatabase.memory(),
        clock: () => time = time.add(const Duration(seconds: 1)),
        newId: () => '$name-${++ids}',
      );
    }

    final AppDatabase a = device('a');
    final AppDatabase b = device('b');
    addTearDown(a.close);
    addTearDown(b.close);
    final CodeRow code = await HistoryRepository(a).add(
      const NewCode(
        origin: CodeOrigin.camera,
        format: 'qrCode',
        payload: 'hello',
      ),
    );

    final SyncOutcome sent = await SyncEngine(
      a,
      device: 'a',
      platform: 'ios',
    ).run(store(), const SyncJournal());
    final SyncOutcome got = await SyncEngine(
      b,
      device: 'b',
      platform: 'web',
    ).run(store(), const SyncJournal());

    expect(sent.sent, 1);
    expect(got.received, 1);
    expect((await HistoryRepository(b).byId(code.id))!.payload, 'hello');
    expect(got.peers.last.platform, 'ios');
  });
}

Matcher _problem(SyncProblem problem) => throwsA(
  isA<SyncException>().having(
    (SyncException e) => e.problem,
    'problem',
    problem,
  ),
);
