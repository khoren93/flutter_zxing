import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../../data/sync/sync_format.dart';
import 'drive_store.dart';
import 'google_auth.dart';

/// The desktop [GoogleAuth]: OAuth for installed apps with a loopback
/// redirect and PKCE (RFC 8252). The browser comes back to a one-time
/// server on 127.0.0.1, which takes the code and closes.
GoogleAuth createLoopbackAuth({
  required String clientId,
  required String clientSecret,
  required TokenVault vault,
  required Future<void> Function(Uri url) openBrowser,
  http.Client? client,
}) => LoopbackGoogleAuth(
  clientId: clientId,
  clientSecret: clientSecret,
  vault: vault,
  openBrowser: openBrowser,
  client: client,
);

class LoopbackGoogleAuth implements GoogleAuth {
  LoopbackGoogleAuth({
    required this.clientId,
    required this.clientSecret,
    required this.vault,
    required this.openBrowser,
    http.Client? client,
    this.wait = const Duration(minutes: 5),
  }) : _client = client ?? http.Client();

  final String clientId;
  final String clientSecret;
  final TokenVault vault;
  final Future<void> Function(Uri url) openBrowser;

  /// How long the browser has to come back.
  final Duration wait;

  final http.Client _client;
  String? _access;
  DateTime? _expires;

  static const String _page =
      '<!doctype html><meta charset="utf-8"><title>ZXScanner</title> '
      '<body style="font:16px system-ui;margin:3em;text-align:center"> '
      '<p>ZXScanner: you can close this tab and go back to the app.</p>';

  static final Uri _tokenUrl = Uri.https('oauth2.googleapis.com', '/token');
  static const Map<String, String> _agent = <String, String>{
    'User-Agent': 'ZXScanner/2.0 (+https://github.com/khoren93/flutter_zxing)',
  };

  @override
  bool get configured => clientId.isNotEmpty && clientSecret.isNotEmpty;

  @override
  Future<String?> signIn() async {
    final HttpServer server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    try {
      final String redirect = 'http://127.0.0.1:${server.port}';
      final String verifier = _random(64);
      final String state = _random(24);
      final String challenge = base64Url
          .encode(sha256.convert(ascii.encode(verifier)).bytes)
          .replaceAll('=', '');
      // Listening before the browser opens: it may come back at once.
      final Future<Map<String, String>> coming = _answer(server);
      try {
        await openBrowser(
          Uri.https(
            'accounts.google.com',
            '/o/oauth2/v2/auth',
            <String, String>{
              'client_id': clientId,
              'redirect_uri': redirect,
              'response_type': 'code',
              'scope': 'openid email ${DriveSyncStore.scope}',
              'code_challenge': challenge,
              'code_challenge_method': 'S256',
              'state': state,
              'access_type': 'offline',
              'prompt': 'consent',
            },
          ),
        );
      } on Object {
        coming.ignore();
        rethrow;
      }
      final Map<String, String> answer = await coming.timeout(
        wait,
        onTimeout: () => throw const SignInCanceled(),
      );
      if (answer['state'] != state || answer['code'] == null) {
        throw const SignInCanceled();
      }
      final Map<String, Object?> tokens = await _post(<String, String>{
        'code': answer['code']!,
        'client_id': clientId,
        'client_secret': clientSecret,
        'redirect_uri': redirect,
        'grant_type': 'authorization_code',
        'code_verifier': verifier,
      });
      _keep(tokens);
      if (tokens['refresh_token'] case final String refresh) {
        try {
          await vault.write(refresh);
        } on Object {
          // Not kept: no sync on the token of this sign-in either, so the
          // user sees the problem now rather than at the next launch.
          _access = null;
          _expires = null;
          rethrow;
        }
      }
      return _email(tokens['id_token']);
    } finally {
      await server.close(force: true);
    }
  }

  /// The query of the first request that carries a code or an error; a
  /// browser may ask for a favicon first.
  Future<Map<String, String>> _answer(HttpServer server) async {
    await for (final HttpRequest request in server) {
      final Map<String, String> query = request.uri.queryParameters;
      final bool done = query.containsKey('code') || query.containsKey('error');
      request.response
        ..statusCode = done ? HttpStatus.ok : HttpStatus.notFound
        ..headers.contentType = ContentType.html;
      if (done) {
        request.response.write(_page);
      }
      await request.response.close();
      if (done) {
        return query;
      }
    }
    throw const SignInCanceled();
  }

  @override
  Future<String> token({bool renew = false, bool interactive = false}) async {
    final String? held = _access;
    final DateTime? until = _expires;
    if (!renew &&
        held != null &&
        until != null &&
        DateTime.now().isBefore(until)) {
      return held;
    }
    final String? refresh = await vault.read();
    if (refresh == null) {
      throw const SyncException(SyncProblem.signedOut);
    }
    final Map<String, Object?> tokens = await _post(<String, String>{
      'refresh_token': refresh,
      'client_id': clientId,
      'client_secret': clientSecret,
      'grant_type': 'refresh_token',
    });
    return _keep(tokens);
  }

  @override
  Future<void> signOut() async {
    _access = null;
    _expires = null;
    String? refresh;
    try {
      refresh = await vault.read();
    } on Object {
      refresh = null;
    }
    try {
      await vault.write(null);
    } on Object {
      // The store cannot be used: there is nothing it could give later.
    }
    if (refresh != null) {
      try {
        await _client
            .post(
              Uri.https('oauth2.googleapis.com', '/revoke'),
              headers: _agent,
              body: <String, String>{'token': refresh},
            )
            .timeout(const Duration(seconds: 10));
      } on Object {
        // The token stays valid at Google until the user removes the app
        // from their account; it is gone from this device anyway.
      }
    }
  }

  String _keep(Map<String, Object?> tokens) {
    final Object? access = tokens['access_token'];
    if (access is! String) {
      throw const SyncException(SyncProblem.failed, 'no access token');
    }
    final int seconds = switch (tokens['expires_in']) {
      final int s => s,
      _ => 3600,
    };
    _access = access;
    // A minute early, so a token never runs out in the middle of a sync.
    _expires = DateTime.now().add(Duration(seconds: seconds - 60));
    return access;
  }

  Future<Map<String, Object?>> _post(Map<String, String> form) async {
    final http.Response response;
    try {
      response = await _client
          .post(_tokenUrl, headers: _agent, body: form)
          .timeout(const Duration(seconds: 20));
    } on Object catch (e) {
      throw SyncException(SyncProblem.offline, '$e');
    }
    final Object? json = _json(response.body);
    if (response.statusCode == 200 && json is Map<String, Object?>) {
      return json;
    }
    if (json case {'error': 'invalid_grant'}) {
      // Revoked or expired: the user must sign in again.
      try {
        await vault.write(null);
      } on Object {
        // Signed out all the same.
      }
      throw const SyncException(SyncProblem.signedOut, 'invalid_grant');
    }
    if (response.statusCode >= 500) {
      throw SyncException(SyncProblem.offline, '${response.statusCode}');
    }
    throw SyncException(SyncProblem.failed, '${response.statusCode}');
  }

  static Object? _json(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  /// The address in an ID token. Only shown on the Sync page, so the
  /// token, which came straight from Google over TLS, is not verified.
  static String? _email(Object? idToken) {
    if (idToken is! String) {
      return null;
    }
    final List<String> parts = idToken.split('.');
    if (parts.length != 3) {
      return null;
    }
    try {
      final Object? claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (claims case {'email': final String email}) {
        return email;
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  static String _random(int length) {
    const String chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    final Random random = Random.secure();
    return String.fromCharCodes(
      List<int>.generate(
        length,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }
}
