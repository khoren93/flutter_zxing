import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zxscanner/data/sync/sync_format.dart';
import 'package:zxscanner/platform/sync/drive_store.dart';
import 'package:zxscanner/platform/sync/google_auth.dart';
import 'package:zxscanner/platform/sync/loopback_auth.dart';

/// An ID token whose claims hold [email]; unsigned, as the app only reads
/// the address.
String _idToken(String email) =>
    'e30.${base64Url.encode(utf8.encode('{"email":"$email"}'))}.sig';

void main() {
  late String? saved;
  late List<Map<String, String>> posts;
  late Map<String, String> asked;

  TokenVault vault() =>
      (read: () async => saved, write: (String? t) async => saved = t);

  setUp(() {
    saved = null;
    posts = <Map<String, String>>[];
    asked = <String, String>{};
  });

  /// Google's token endpoint: checks PKCE, then answers.
  MockClient google({String error = ''}) => MockClient((http.Request r) async {
    posts.add(r.bodyFields);
    if (r.url.path == '/revoke') {
      return http.Response('', 200);
    }
    if (error.isNotEmpty) {
      return http.Response(jsonEncode(<String, String>{'error': error}), 400);
    }
    final Map<String, String> form = r.bodyFields;
    if (form['grant_type'] == 'authorization_code') {
      final String challenge = base64Url
          .encode(sha256.convert(ascii.encode(form['code_verifier']!)).bytes)
          .replaceAll('=', '');
      expect(challenge, asked['code_challenge']);
      expect(form['code'], 'the-code');
      expect(form['redirect_uri'], asked['redirect_uri']);
    }
    return http.Response(
      jsonEncode(<String, Object?>{
        'access_token': 'access-${posts.length}',
        'expires_in': 3600,
        if (form['grant_type'] == 'authorization_code') ...<String, Object?>{
          'refresh_token': 'refresh',
          'id_token': _idToken('user@example.com'),
        },
      }),
      200,
    );
  });

  /// The browser: the user agrees, and Google sends it back to the app.
  Future<void> browser(Uri url, {bool agree = true}) async {
    asked = url.queryParameters;
    final Uri back = Uri.parse(asked['redirect_uri']!).replace(
      queryParameters: agree
          ? <String, String>{'code': 'the-code', 'state': asked['state']!}
          : <String, String>{'error': 'access_denied'},
    );
    final HttpClient client = HttpClient();
    // A favicon first, as browsers do.
    await (await client.getUrl(
      Uri.parse(asked['redirect_uri']!).replace(path: '/favicon.ico'),
    )).close();
    final HttpClientResponse response = await (await client.getUrl(back))
        .close();
    expect(await response.transform(utf8.decoder).join(), contains('close'));
    client.close();
  }

  test('signs in through the browser with PKCE and keeps the refresh '
      'token', () async {
    final LoopbackGoogleAuth auth = LoopbackGoogleAuth(
      clientId: 'id',
      clientSecret: 'secret',
      vault: vault(),
      openBrowser: browser,
      client: google(),
    );
    expect(auth.configured, isTrue);
    expect(await auth.signIn(), 'user@example.com');
    expect(asked['redirect_uri'], startsWith('http://127.0.0.1:'));
    expect(asked['code_challenge_method'], 'S256');
    expect(asked['scope'], contains(DriveSyncStore.scope));
    expect(saved, 'refresh');
    expect(await auth.token(), 'access-1');

    // A refused token is renewed with the refresh token.
    expect(await auth.token(renew: true), 'access-2');
    expect(posts.last['grant_type'], 'refresh_token');

    await auth.signOut();
    expect(saved, isNull);
    expect(posts.last['token'], 'refresh');
    await expectLater(
      auth.token(),
      throwsA(
        isA<SyncException>().having(
          (SyncException e) => e.problem,
          'problem',
          SyncProblem.signedOut,
        ),
      ),
    );
  });

  test('a refusal in the browser cancels the sign-in', () async {
    final LoopbackGoogleAuth auth = LoopbackGoogleAuth(
      clientId: 'id',
      clientSecret: 'secret',
      vault: vault(),
      openBrowser: (Uri url) => browser(url, agree: false),
      client: google(),
    );
    await expectLater(auth.signIn(), throwsA(isA<SignInCanceled>()));
    expect(saved, isNull);
  });

  test('a revoked refresh token asks to sign in again', () async {
    saved = 'old';
    final LoopbackGoogleAuth auth = LoopbackGoogleAuth(
      clientId: 'id',
      clientSecret: 'secret',
      vault: vault(),
      openBrowser: browser,
      client: google(error: 'invalid_grant'),
    );
    await expectLater(
      auth.token(),
      throwsA(
        isA<SyncException>().having(
          (SyncException e) => e.problem,
          'problem',
          SyncProblem.signedOut,
        ),
      ),
    );
    expect(saved, isNull);
  });

  test(
    'a sign-in the secret store cannot keep fails and is not used',
    () async {
      const SyncException broken = SyncException(SyncProblem.secretStore);
      final LoopbackGoogleAuth auth = LoopbackGoogleAuth(
        clientId: 'id',
        clientSecret: 'secret',
        vault: (
          read: () async => throw broken,
          write: (String? _) async => throw broken,
        ),
        openBrowser: browser,
        client: google(),
      );
      Matcher secretStore() => throwsA(
        isA<SyncException>().having(
          (SyncException e) => e.problem,
          'problem',
          SyncProblem.secretStore,
        ),
      );
      await expectLater(auth.signIn(), secretStore());
      // Not the access token of that sign-in either.
      await expectLater(auth.token(), secretStore());
      // Signing out still revokes nothing it cannot read, and does not fail.
      await auth.signOut();
    },
  );

  test('a build without the desktop client is not set up', () {
    expect(
      LoopbackGoogleAuth(
        clientId: '',
        clientSecret: '',
        vault: vault(),
        openBrowser: (Uri url) async {},
      ).configured,
      isFalse,
    );
    expect(const NoGoogleAuth().configured, isFalse);
  });
}
