import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/content.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zxscanner/platform/code_files.dart';
import 'package:zxscanner/platform/host/host.dart';
import 'package:zxscanner/platform/screen_brightness.dart';
import 'package:zxscanner/platform/system_actions.dart';
import 'package:zxscanner/platform/system_channel.dart';

/// What a test system did: the runner's calls, the links and the files.
class _System {
  _System({this.answers = const <String, Object?>{}, this.opens = true}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(systemChannel, (MethodCall call) async {
        calls.add(call);
        return answers[call.method];
      })
      ..setMockMethodCallHandler(SystemChannels.platform, (
        MethodCall call,
      ) async {
        if (call.method == 'Clipboard.setData') {
          copied.add(
            (call.arguments as Map<Object?, Object?>)['text']! as String,
          );
        }
        return null;
      });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(systemChannel, null)
        ..setMockMethodCallHandler(SystemChannels.platform, null),
    );
  }

  final Map<String, Object?> answers;
  bool opens;
  final List<MethodCall> calls = <MethodCall>[];
  final List<(Uri, LaunchMode)> launched = <(Uri, LaunchMode)>[];
  final List<(String, String, bool)> files = <(String, String, bool)>[];
  final List<Uint8List> bytes = <Uint8List>[];
  final List<(String, List<String>)> commands = <(String, List<String>)>[];
  final List<String> copied = <String>[];
  CommandRun? command;
  bool hands = true;

  SystemActions actions(TargetPlatform platform, {bool web = false}) =>
      SystemActions(
        platform: platform,
        isWeb: web,
        launch: (Uri url, LaunchMode mode) async {
          launched.add((url, mode));
          return opens;
        },
        handFile: _hand,
        runCommand: (String program, List<String> arguments) async {
          commands.add((program, arguments));
          return command;
        },
      );

  SystemCodeFiles codeFiles(TargetPlatform platform, {bool web = false}) =>
      SystemCodeFiles(platform: platform, isWeb: web, handFile: _hand);

  Future<bool> _hand(
    Uint8List data,
    String name,
    String mimeType, {
    bool view = false,
  }) async {
    files.add((name, mimeType, view));
    bytes.add(data);
    return hands;
  }
}

const ContactContent _ann = ContactContent(
  name: 'Ann Lee',
  organization: 'Lumen',
  phones: <String>['+15551234567'],
  emails: <String>['ann@example.com'],
);

final EventContent _launch = EventContent(
  summary: 'Launch',
  start: DateTime(2026, 12, 20, 10),
  end: DateTime(2026, 12, 20, 11),
  location: 'Hall B',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('links', () {
    test(
      'a web page on a phone tries its app, then a tab in the app',
      () async {
        final _System s = _System(opens: false);
        final Uri url = Uri.parse('https://example.com');
        expect(await s.actions(TargetPlatform.iOS).openLink(url), isFalse);
        expect(s.launched, <(Uri, LaunchMode)>[
          (url, LaunchMode.externalNonBrowserApplication),
          (url, LaunchMode.inAppBrowserView),
        ]);
      },
    );

    test('an app that takes the page opens it at once', () async {
      final _System s = _System();
      final Uri url = Uri.parse('https://wa.me/15551234567');
      expect(await s.actions(TargetPlatform.android).openLink(url), isTrue);
      expect(s.launched.single.$2, LaunchMode.externalNonBrowserApplication);
    });

    test('computers, browsers and other links go out of the app', () async {
      final _System s = _System();
      await s.actions(TargetPlatform.macOS).openLink(Uri.parse('https://a.b'));
      await s
          .actions(TargetPlatform.android, web: true)
          .openLink(Uri.parse('https://a.b'));
      await s.actions(TargetPlatform.iOS).openLink(Uri.parse('tel:+1555'));
      expect(<LaunchMode>[
        for (final (Uri _, LaunchMode m) in s.launched) m,
      ], List<LaunchMode>.filled(3, LaunchMode.externalApplication));
    });
  });

  group('contacts and events', () {
    test('Android gets the fields for its new-contact screen', () async {
      final _System s = _System(
        answers: <String, Object?>{'addContact': 'done'},
      );
      final SystemOutcome outcome = await s
          .actions(TargetPlatform.android)
          .addContact(_ann, 'BEGIN:VCARD');
      expect(outcome, SystemOutcome.done);
      final Map<Object?, Object?> args =
          s.calls.single.arguments as Map<Object?, Object?>;
      expect(args['name'], 'Ann Lee');
      expect(args['organization'], 'Lumen');
      expect(args['phones'], <String>['+15551234567']);
      expect(args.containsKey('title'), isFalse);
    });

    test('iOS gets the vCard, which Contacts reads itself', () async {
      final _System s = _System(
        answers: <String, Object?>{'addContact': 'cancelled'},
      );
      final SystemOutcome outcome = await s
          .actions(TargetPlatform.iOS)
          .addContact(_ann, 'BEGIN:VCARD');
      expect(outcome, SystemOutcome.cancelled);
      expect(s.calls.single.arguments, <String, Object?>{
        'vCard': 'BEGIN:VCARD',
      });
    });

    test('computers and browsers get a .vcf and an .ics file', () async {
      final _System s = _System();
      for (final (TargetPlatform p, bool web) in <(TargetPlatform, bool)>[
        (TargetPlatform.macOS, false),
        (TargetPlatform.windows, false),
        (TargetPlatform.linux, false),
        (TargetPlatform.iOS, true),
      ]) {
        final SystemActions a = s.actions(p, web: web);
        expect(await a.addContact(_ann, 'BEGIN:VCARD'), SystemOutcome.done);
        expect(
          await a.addEvent(_launch, 'BEGIN:VCALENDAR'),
          SystemOutcome.done,
        );
      }
      expect(s.calls, isEmpty);
      expect(s.files.take(2), <(String, String, bool)>[
        ('contact.vcf', 'text/vcard', false),
        ('event.ics', 'text/calendar', false),
      ]);
      expect(utf8.decode(s.bytes.first), 'BEGIN:VCARD');
    });

    test('a file no app takes fails', () async {
      final _System s = _System()..hands = false;
      expect(
        await s.actions(TargetPlatform.linux).addContact(_ann, 'BEGIN:VCARD'),
        SystemOutcome.failed,
      );
    });

    test('a runner without the method fails', () async {
      final _System s = _System();
      expect(
        await s.actions(TargetPlatform.android).addEvent(_launch, ''),
        SystemOutcome.failed,
      );
    });

    test('an event goes by its times', () {
      final Map<String, Object?> f = eventFields(_launch, android: true);
      expect(f['title'], 'Launch');
      expect(f['start'], DateTime(2026, 12, 20, 10).millisecondsSinceEpoch);
      expect(f['end'], DateTime(2026, 12, 20, 11).millisecondsSinceEpoch);
      expect(f['location'], 'Hall B');
      expect(f.containsKey('notes'), isFalse);
      // Without an end it takes an hour.
      final Map<String, Object?> open = eventFields(
        EventContent(summary: '', start: DateTime(2026, 1, 1, 9)),
        android: false,
      );
      expect(open['end'], DateTime(2026, 1, 1, 10).millisecondsSinceEpoch);
    });

    test('an all-day event goes by its days', () {
      final EventContent day = EventContent(
        summary: 'Holiday',
        start: DateTime(2026, 12, 24),
        end: DateTime(2026, 12, 26),
        allDay: true,
      );
      final Map<String, Object?> android = eventFields(day, android: true);
      expect(
        android['start'],
        DateTime.utc(2026, 12, 24).millisecondsSinceEpoch,
      );
      expect(android['end'], DateTime.utc(2026, 12, 26).millisecondsSinceEpoch);
      expect(android['allDay'], isTrue);
      final Map<String, Object?> ios = eventFields(day, android: false);
      expect(ios['start'], DateTime(2026, 12, 24).millisecondsSinceEpoch);
      expect(
        ios['end'],
        DateTime(2026, 12, 25, 23, 59, 59).millisecondsSinceEpoch,
      );
    });

    test('a birthday is written as a date', () {
      final Map<String, Object?> f = contactFields(
        ContactContent(name: 'A', birthDate: DateTime(1990, 3, 7)),
      );
      expect(f['birthday'], '1990-03-07');
    });
  });

  group('Wi‑Fi', () {
    const WifiContent home = WifiContent(ssid: 'Home', password: 'secret123');

    test('the runner says whether it joins networks', () async {
      final _System s = _System(
        answers: <String, Object?>{
          'abilities': <String, Object?>{'wifi': true, 'esim': false},
          'joinWifi': 'joined',
        },
      );
      final SystemActions a = s.actions(TargetPlatform.iOS);
      expect(a.canJoinWifi, isFalse);
      await a.prepare();
      expect(a.canJoinWifi, isTrue);
      expect(a.canAddEsim, isFalse);
      expect(await a.joinWifi(home), WifiJoin.joined);
      expect(s.calls.last.arguments, <String, Object?>{
        'ssid': 'Home',
        'password': 'secret123',
        'security': 'wpa',
        'hidden': false,
      });
    });

    test('Android 10 saves a network for later', () async {
      final _System s = _System(
        answers: <String, Object?>{
          'abilities': <String, Object?>{'wifi': true},
          'joinWifi': 'saved',
        },
      );
      final SystemActions a = s.actions(TargetPlatform.android);
      await a.prepare();
      expect(await a.joinWifi(home), WifiJoin.saved);
    });

    test('macOS and browsers do not join networks', () async {
      final _System s = _System(
        answers: <String, Object?>{
          'abilities': <String, Object?>{'wifi': true},
        },
      );
      for (final SystemActions a in <SystemActions>[
        s.actions(TargetPlatform.macOS),
        s.actions(TargetPlatform.android, web: true),
      ]) {
        await a.prepare();
        expect(a.canJoinWifi, isFalse);
        expect(await a.joinWifi(home), WifiJoin.failed);
      }
      // Only the scan sounds, handed to the Mac ahead of the first scan.
      expect(s.calls.map((MethodCall c) => c.method), <String>['loadSounds']);
    });

    test('an older runner leaves joining off', () async {
      final SystemActions a = _System().actions(TargetPlatform.windows);
      await a.prepare();
      expect(a.canJoinWifi, isFalse);
    });

    test('Linux joins with NetworkManager when it runs', () async {
      final _System s = _System()..command = (exitCode: 0, output: 'running\n');
      final SystemActions a = s.actions(TargetPlatform.linux);
      await a.prepare();
      expect(a.canJoinWifi, isTrue);
      expect(await a.joinWifi(home), WifiJoin.joined);
      expect(s.commands.last.$1, 'nmcli');
      expect(s.commands.last.$2, <String>[
        '--wait',
        '30',
        'device',
        'wifi',
        'connect',
        'Home',
        'password',
        'secret123',
      ]);
      s.command = (exitCode: 4, output: '');
      expect(await a.joinWifi(home), WifiJoin.failed);
    });

    test('Linux without NetworkManager copies the password', () async {
      final _System s = _System();
      final SystemActions a = s.actions(TargetPlatform.linux);
      await a.prepare();
      expect(a.canJoinWifi, isFalse);
      s.command = (exitCode: 0, output: 'asleep');
      await a.prepare();
      expect(a.canJoinWifi, isFalse);
    });

    test('nmcli gets WEP keys, open and hidden networks', () {
      expect(
        nmcliJoinArguments('Old', 'abcde', WifiSecurity.wep, false).skip(6),
        <String>['wep-key-type', 'key', 'password', 'abcde'],
      );
      expect(
        nmcliJoinArguments('Cafe', '', WifiSecurity.none, true).skip(6),
        <String>['hidden', 'yes'],
      );
    });

    test('enterprise networks are not joined from a code', () {
      expect(wifiJoinable(home), isTrue);
      expect(
        wifiJoinable(
          const WifiContent(
            ssid: 'Office',
            password: 'x',
            security: WifiSecurity.enterprise,
          ),
        ),
        isFalse,
      );
      expect(wifiJoinable(const WifiContent(ssid: '')), isFalse);
    });
  });

  group('eSIM', () {
    const String lpa = r'LPA:1$rsp.example.com$QRF-1';

    test('iOS opens Apple’s eSIM setup with the code', () async {
      final _System s = _System(
        answers: <String, Object?>{
          'abilities': <String, Object?>{'esim': true},
        },
      );
      final SystemActions a = s.actions(TargetPlatform.iOS);
      await a.prepare();
      expect(await a.addEsim(lpa), EsimAdd.opened);
      final (Uri url, LaunchMode mode) = s.launched.single;
      expect(url.host, 'esimsetup.apple.com');
      expect(url.queryParameters['carddata'], lpa);
      expect(mode, LaunchMode.externalApplication);
    });

    test('Android copies the code and opens the eSIM settings', () async {
      final _System s = _System(
        answers: <String, Object?>{
          'abilities': <String, Object?>{'esim': true},
          'addEsim': 'done',
        },
      );
      final SystemActions a = s.actions(TargetPlatform.android);
      await a.prepare();
      expect(await a.addEsim(lpa), EsimAdd.pasteCode);
      expect(s.copied, <String>[lpa]);
      expect(s.calls.last.method, 'addEsim');
    });

    test('elsewhere there is no eSIM to add', () async {
      final _System s = _System();
      final SystemActions a = s.actions(TargetPlatform.windows);
      await a.prepare();
      expect(a.canAddEsim, isFalse);
      expect(await a.addEsim(lpa), EsimAdd.failed);
      expect(s.launched, isEmpty);
    });
  });

  group('code files', () {
    final Uint8List png = Uint8List.fromList(<int>[1, 2, 3]);

    test('the photo library answers saved or refused', () async {
      final _System s = _System(
        answers: <String, Object?>{'saveToPhotos': 'done'},
      );
      expect(
        await s.codeFiles(TargetPlatform.iOS).saveToPhotos(png, 'a.png'),
        isTrue,
      );
      expect(s.calls.single.arguments, <String, Object?>{
        'bytes': png,
        'name': 'a.png',
      });
      final _System refused = _System(
        answers: <String, Object?>{'saveToPhotos': 'denied'},
      );
      expect(
        await refused
            .codeFiles(TargetPlatform.android)
            .saveToPhotos(png, 'a.png'),
        isFalse,
      );
    });

    test('phones and Macs print in the system dialog', () async {
      for (final TargetPlatform p in <TargetPlatform>[
        TargetPlatform.iOS,
        TargetPlatform.android,
        TargetPlatform.macOS,
      ]) {
        final _System s = _System(
          answers: <String, Object?>{'printPdf': 'done'},
        );
        await s.codeFiles(p).printPdf(png, 'a.pdf');
        expect(s.calls.single.method, 'printPdf', reason: '$p');
        expect(s.files, isEmpty);
      }
    });

    test('Windows, Linux and browsers open the PDF to print', () async {
      for (final (TargetPlatform p, bool web) in <(TargetPlatform, bool)>[
        (TargetPlatform.windows, false),
        (TargetPlatform.linux, false),
        (TargetPlatform.macOS, true),
      ]) {
        final _System s = _System();
        await s.codeFiles(p, web: web).printPdf(png, 'a.pdf');
        expect(s.files.single, ('a.pdf', 'application/pdf', true));
        expect(s.calls, isEmpty);
      }
      final _System none = _System()..hands = false;
      await expectLater(
        none.codeFiles(TargetPlatform.linux).printPdf(png, 'a.pdf'),
        throwsStateError,
      );
    });
  });

  group('screen brightness', () {
    test('only phones and tablets raise it', () {
      expect(
        screenBrightnessFor(TargetPlatform.iOS, isWeb: false).canRaise,
        isTrue,
      );
      expect(
        screenBrightnessFor(TargetPlatform.android, isWeb: false).canRaise,
        isTrue,
      );
      expect(
        screenBrightnessFor(TargetPlatform.android, isWeb: true).canRaise,
        isFalse,
      );
      expect(
        screenBrightnessFor(TargetPlatform.macOS, isWeb: false).canRaise,
        isFalse,
      );
    });

    test('the runner raises it and gives it back', () async {
      final _System s = _System();
      const SystemScreenBrightness brightness = SystemScreenBrightness();
      await brightness.raise();
      await brightness.restore();
      expect(
        <Object?>[for (final MethodCall c in s.calls) c.arguments],
        <Object?>[
          <String, Object?>{'raise': true},
          <String, Object?>{'raise': false},
        ],
      );
    });
  });
}
