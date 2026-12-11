import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zxscanner/platform/link_online.dart';

void main() {
  group('resolve', () {
    test('follows redirects by headers only, relative ones too', () async {
      final List<http.BaseRequest> sent = <http.BaseRequest>[];
      final HttpLinkOnline online = HttpLinkOnline(
        client: MockClient((http.Request r) async {
          sent.add(r);
          return switch (r.url.toString()) {
            'https://bit.ly/abc' => http.Response(
              '',
              301,
              headers: <String, String>{'location': 'https://t.co/x'},
            ),
            'https://t.co/x' => http.Response(
              '',
              302,
              headers: <String, String>{'location': '/landing'},
            ),
            _ => http.Response('', 200),
          };
        }),
      );
      final LinkTarget target = await online.resolve(
        Uri.parse('https://bit.ly/abc'),
      );
      expect(target.url, Uri.parse('https://t.co/landing'));
      expect(target.hops, 2);
      expect(sent.map((http.BaseRequest r) => r.method).toSet(), <String>{
        'HEAD',
      });
      expect(sent.first.headers['User-Agent'], startsWith('ZXScanner/'));
    });

    test('a link that is not sent on has no hops', () async {
      final HttpLinkOnline online = HttpLinkOnline(
        client: MockClient((http.Request r) async => http.Response('', 200)),
      );
      final LinkTarget target = await online.resolve(
        Uri.parse('https://example.com/'),
      );
      expect(target.hops, 0);
    });

    test('stops after 8 hops', () async {
      int n = 0;
      final HttpLinkOnline online = HttpLinkOnline(
        client: MockClient(
          (http.Request r) async => http.Response(
            '',
            302,
            headers: <String, String>{'location': '/${n++}'},
          ),
        ),
      );
      final LinkTarget target = await online.resolve(
        Uri.parse('https://loop.example/'),
      );
      expect(target.hops, 8);
    });

    test('never asks this device or its network', () async {
      final List<Uri> asked = <Uri>[];
      final HttpLinkOnline online = HttpLinkOnline(
        client: MockClient((http.Request r) async {
          asked.add(r.url);
          return http.Response(
            '',
            302,
            headers: <String, String>{
              'location': r.url.queryParameters['to'] ?? '',
            },
          );
        }),
      );
      for (final String inside in <String>[
        'http://192.168.1.1/reboot',
        'http://10.0.0.8/',
        'http://172.20.1.1/',
        'http://127.0.0.1:8080/',
        'http://169.254.169.254/latest',
        'http://localhost/',
        'http://printer.local/',
        'http://[::1]/',
        'http://[fd00::1]/',
        'http://[::ffff:192.168.0.1]/',
        'file:///etc/passwd',
      ]) {
        asked.clear();
        final LinkTarget target = await online.resolve(
          Uri.https('bit.ly', '/x', <String, String>{'to': inside}),
        );
        expect(target.url, Uri.parse(inside), reason: inside);
        expect(target.hops, 1, reason: inside);
        expect(asked, hasLength(1), reason: inside);

        asked.clear();
        expect((await online.resolve(Uri.parse(inside))).hops, 0);
        expect(asked, isEmpty, reason: inside);
      }
    });

    test('no network is LinkCheckUnavailable', () async {
      final HttpLinkOnline online = HttpLinkOnline(
        client: MockClient((http.Request r) => throw http.ClientException('')),
      );
      expect(
        online.resolve(Uri.parse('https://bit.ly/abc')),
        throwsA(isA<LinkCheckUnavailable>()),
      );
    });
  });

  group('safeBrowsing', () {
    test('sends the address with the key and reads the threats', () async {
      late http.Request sent;
      final HttpLinkOnline online = HttpLinkOnline(
        safeBrowsingKey: 'k',
        client: MockClient((http.Request r) async {
          sent = r;
          return http.Response(
            jsonEncode(<String, Object?>{
              'matches': <Object?>[
                <String, String>{'threatType': 'MALWARE'},
                <String, String>{'threatType': 'MALWARE'},
              ],
            }),
            200,
          );
        }),
      );
      expect(online.canCheckSafeBrowsing, isTrue);
      final SafeBrowsingVerdict verdict = await online.safeBrowsing(
        Uri.parse('https://bad.example/'),
      );
      expect(verdict.threats, <String>['MALWARE']);
      expect(sent.url.host, 'safebrowsing.googleapis.com');
      expect(sent.url.queryParameters['key'], 'k');
      expect(sent.body, contains('https://bad.example/'));
    });

    test('an empty answer is no threats', () async {
      final HttpLinkOnline online = HttpLinkOnline(
        safeBrowsingKey: 'k',
        client: MockClient((http.Request r) async => http.Response('{}', 200)),
      );
      final SafeBrowsingVerdict verdict = await online.safeBrowsing(
        Uri.parse('https://example.com/'),
      );
      expect(verdict.threats, isEmpty);
    });

    test('without a key nothing is sent', () async {
      bool called = false;
      final HttpLinkOnline online = HttpLinkOnline(
        safeBrowsingKey: '',
        client: MockClient((http.Request r) async {
          called = true;
          return http.Response('{}', 200);
        }),
      );
      expect(online.canCheckSafeBrowsing, isFalse);
      await expectLater(
        online.safeBrowsing(Uri.parse('https://example.com/')),
        throwsA(isA<LinkCheckUnavailable>()),
      );
      expect(called, isFalse);
    });

    test('an error answer is LinkCheckUnavailable', () async {
      final HttpLinkOnline online = HttpLinkOnline(
        safeBrowsingKey: 'k',
        client: MockClient((http.Request r) async => http.Response('', 403)),
      );
      expect(
        online.safeBrowsing(Uri.parse('https://example.com/')),
        throwsA(isA<LinkCheckUnavailable>()),
      );
    });
  });
}
