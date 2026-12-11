import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/sync/sync_format.dart';
import 'package:zxscanner/data/sync/sync_store.dart';
import 'package:zxscanner/platform/sync/icloud_store.dart';
import 'package:zxscanner/platform/sync/sync_services.dart';

const MethodChannel _channel = MethodChannel('zxscanner/icloud_sync');

/// The native side of `zxscanner/icloud_sync`: answers each method from
/// [answers]; a [PlatformException] there is thrown instead. Without
/// [native] the channel has no handler, as in a build without it.
class _Native {
  _Native({this.answers = const <String, Object?>{}, bool native = true}) {
    if (native) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (MethodCall call) async {
            calls.add(call);
            final Object? answer = answers[call.method];
            if (answer is PlatformException) {
              throw answer;
            }
            return answer;
          });
    }
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, null),
    );
  }

  Map<String, Object?> answers;
  final List<MethodCall> calls = <MethodCall>[];

  List<String> get methods => <String>[
    for (final MethodCall c in calls) c.method,
  ];
}

const String _container = 'iCloud.com.markosyan.zxscanner';

SyncFile _file(String name) => SyncFile(id: name, name: name);

SystemSyncServices _services(TargetPlatform target) => SystemSyncServices(
  target: target,
  isWeb: false,
  vault: (read: () async => null, write: (String? _) async {}),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ICloudSyncStore', () {
    test('takes the container the build names', () async {
      final _Native native = _Native(
        answers: <String, Object?>{'container': _container},
      );
      final ICloudSyncStore store = ICloudSyncStore();

      expect(store.configured, isFalse);
      expect(await store.load(), isTrue);
      expect(await store.load(), isTrue);
      expect(store.container, _container);
      expect(store.configured, isTrue);
      expect(native.methods, <String>['container'], reason: 'asked once');
    });

    test(
      'a build without a container is not set up and asks nothing more',
      () async {
        final _Native native = _Native();
        final ICloudSyncStore store = ICloudSyncStore();

        expect(await store.load(), isFalse);
        await expectLater(
          store.list(),
          throwsA(
            isA<SyncException>().having(
              (SyncException e) => e.problem,
              'problem',
              SyncProblem.notSetUp,
            ),
          ),
        );
        await expectLater(store.available(), throwsA(isA<SyncException>()));
        expect(native.methods, <String>['container']);
      },
    );

    test('a build without the native side is not set up', () async {
      _Native(native: false);
      final ICloudSyncStore store = ICloudSyncStore();

      expect(await store.load(), isFalse);
      await expectLater(
        store.write('a.json', '{}'),
        throwsA(
          isA<SyncException>().having(
            (SyncException e) => e.problem,
            'problem',
            SyncProblem.notSetUp,
          ),
        ),
      );
    });

    test('lists, reads, writes and removes the files by name', () async {
      final _Native native = _Native(
        answers: <String, Object?>{
          'container': _container,
          'available': true,
          'list': <Object?>[
            <String, Object?>{'name': 'a.json', 'modified': 1700000000000},
            <String, Object?>{'name': 'b.json'},
            <String, Object?>{'modified': 1},
          ],
          'read': '{"v":1}',
        },
      );
      final ICloudSyncStore store = ICloudSyncStore();

      expect(await store.available(), isTrue);
      final List<SyncFile> files = await store.list();
      expect(
        <String>[for (final SyncFile f in files) f.name],
        <String>['a.json', 'b.json'],
      );
      expect(files.first.id, 'a.json');
      expect(
        files.first.modified,
        DateTime.fromMillisecondsSinceEpoch(1700000000000, isUtc: true),
      );
      expect(files.last.modified, isNull);
      expect(await store.read(files.first), '{"v":1}');
      await store.write('c.json', 'text');
      await store.remove(files.last);

      expect(native.methods, <String>[
        'container',
        'available',
        'list',
        'read',
        'write',
        'remove',
      ]);
      expect(native.calls[3].arguments, <String, Object?>{'name': 'a.json'});
      expect(native.calls[4].arguments, <String, Object?>{
        'name': 'c.json',
        'text': 'text',
      });
      expect(native.calls[5].arguments, <String, Object?>{'name': 'b.json'});
    });

    test(
      'a file that is gone throws SyncFileGone, and removing it is fine',
      () async {
        _Native(
          answers: <String, Object?>{
            'container': _container,
            'read': PlatformException(code: 'gone'),
            'remove': PlatformException(code: 'gone'),
          },
        );
        final ICloudSyncStore store = ICloudSyncStore();

        await expectLater(
          store.read(_file('a.json')),
          throwsA(
            isA<SyncFileGone>().having(
              (SyncFileGone e) => e.name,
              'name',
              'a.json',
            ),
          ),
        );
        await store.remove(_file('a.json'));
      },
    );

    for (final (String code, SyncProblem problem) in <(String, SyncProblem)>[
      ('notSetUp', SyncProblem.notSetUp),
      ('signedOut', SyncProblem.signedOut),
      ('offline', SyncProblem.offline),
      ('full', SyncProblem.full),
      ('failed', SyncProblem.failed),
      ('something else', SyncProblem.failed),
    ]) {
      test('the native error $code is ${problem.name}', () async {
        _Native(
          answers: <String, Object?>{
            'container': _container,
            'list': PlatformException(code: code, message: 'detail'),
          },
        );

        await expectLater(
          ICloudSyncStore().list(),
          throwsA(
            isA<SyncException>()
                .having((SyncException e) => e.problem, 'problem', problem)
                .having((SyncException e) => e.detail, 'detail', 'detail'),
          ),
        );
      });
    }
  });

  group('SystemSyncServices and iCloud', () {
    test('iCloud is set up once the native side names the container', () async {
      _Native(answers: <String, Object?>{'container': _container});
      final SystemSyncServices services = _services(TargetPlatform.iOS);

      expect(services.places.first, SyncPlace.iCloud);
      expect(services.isSetUp(SyncPlace.iCloud), isFalse);
      expect(await services.load(), isTrue);
      expect(services.isSetUp(SyncPlace.iCloud), isTrue);
    });

    test('a build without a container says iCloud is not set up', () async {
      _Native();
      final SystemSyncServices services = _services(TargetPlatform.macOS);

      expect(await services.load(), isFalse);
      expect(services.isSetUp(SyncPlace.iCloud), isFalse);
      await expectLater(
        services.signIn(SyncPlace.iCloud),
        throwsA(
          isA<SyncException>().having(
            (SyncException e) => e.problem,
            'problem',
            SyncProblem.notSetUp,
          ),
        ),
      );
    });

    test('signing in while signed out of iCloud asks to sign in', () async {
      _Native(
        answers: <String, Object?>{'container': _container, 'available': false},
      );
      final SystemSyncServices services = _services(TargetPlatform.iOS);

      await expectLater(
        services.signIn(SyncPlace.iCloud),
        throwsA(
          isA<SyncException>().having(
            (SyncException e) => e.problem,
            'problem',
            SyncProblem.signedOut,
          ),
        ),
      );
    });

    test('signing in to iCloud gives no account', () async {
      _Native(
        answers: <String, Object?>{'container': _container, 'available': true},
      );

      expect(
        await _services(TargetPlatform.iOS).signIn(SyncPlace.iCloud),
        null,
      );
    });

    test('other systems neither offer iCloud nor ask for it', () async {
      final _Native native = _Native(
        answers: <String, Object?>{'container': _container},
      );
      final SystemSyncServices services = _services(TargetPlatform.android);

      expect(services.places, <SyncPlace>[SyncPlace.drive]);
      expect(await services.load(), isFalse);
      expect(services.isSetUp(SyncPlace.iCloud), isFalse);
      expect(native.calls, isEmpty);
    });
  });
}
