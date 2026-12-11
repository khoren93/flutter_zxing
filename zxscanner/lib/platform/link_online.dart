import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// Where a short link leads: the address it ends at, and how many times
/// it was sent on.
typedef LinkTarget = ({Uri url, int hops});

/// What Google Safe Browsing knows about an address: the threats it is
/// listed for, none when it is not listed.
typedef SafeBrowsingVerdict = ({List<String> threats});

/// A service on the internet could not be asked.
class LinkCheckUnavailable implements Exception {
  const LinkCheckUnavailable();
}

/// The online checks of a link (C2-03). Each sends the address away, so
/// the app calls them only for a feature the user turned on.
abstract class LinkOnline {
  /// Follows the redirects of [url] without opening the page: only the
  /// headers are asked for, up to 8 hops.
  Future<LinkTarget> resolve(Uri url);

  /// Whether Safe Browsing can be asked in this build: it needs an API
  /// key, given at build time.
  bool get canCheckSafeBrowsing;

  /// Asks Google Safe Browsing about [url].
  Future<SafeBrowsingVerdict> safeBrowsing(Uri url);
}

/// [LinkOnline] over HTTPS.
class HttpLinkOnline implements LinkOnline {
  HttpLinkOnline({http.Client? client, String? safeBrowsingKey})
    : _client = client ?? http.Client(),
      _key = safeBrowsingKey ?? _buildKey;

  /// The key of the build: `--dart-define=ZXS_SAFE_BROWSING_KEY=…`. It is
  /// never kept in the source.
  static const String _buildKey = String.fromEnvironment(
    'ZXS_SAFE_BROWSING_KEY',
  );

  final http.Client _client;
  final String _key;

  static const Map<String, String> _headers = <String, String>{
    'User-Agent': 'ZXScanner/2.0 (+https://github.com/khoren93/flutter_zxing)',
  };

  @override
  Future<LinkTarget> resolve(Uri url) async {
    Uri at = url;
    for (int hop = 0; hop < 8; hop++) {
      final http.StreamedResponse response;
      try {
        final http.Request request = http.Request('HEAD', at)
          ..followRedirects = false
          ..headers.addAll(_headers);
        response = await _client
            .send(request)
            .timeout(const Duration(seconds: 8));
        await response.stream.drain<void>();
      } on Object {
        throw const LinkCheckUnavailable();
      }
      final String? location = response.headers['location'];
      if (response.statusCode < 300 ||
          response.statusCode >= 400 ||
          location == null) {
        return (url: at, hops: hop);
      }
      final Uri? next = Uri.tryParse(location);
      if (next == null) {
        return (url: at, hops: hop);
      }
      at = at.resolveUri(next);
    }
    return (url: at, hops: 8);
  }

  @override
  bool get canCheckSafeBrowsing => _key.isNotEmpty;

  @override
  Future<SafeBrowsingVerdict> safeBrowsing(Uri url) async {
    if (!canCheckSafeBrowsing) {
      throw const LinkCheckUnavailable();
    }
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.https(
              'safebrowsing.googleapis.com',
              '/v4/threatMatches:find',
              <String, String>{'key': _key},
            ),
            headers: <String, String>{
              ..._headers,
              'Content-Type': 'application/json',
            },
            body: jsonEncode(<String, Object?>{
              'client': <String, String>{
                'clientId': 'zxscanner',
                'clientVersion': '2.0',
              },
              'threatInfo': <String, Object?>{
                'threatTypes': <String>[
                  'MALWARE',
                  'SOCIAL_ENGINEERING',
                  'UNWANTED_SOFTWARE',
                  'POTENTIALLY_HARMFUL_APPLICATION',
                ],
                'platformTypes': <String>['ANY_PLATFORM'],
                'threatEntryTypes': <String>['URL'],
                'threatEntries': <Object?>[
                  <String, String>{'url': url.toString()},
                ],
              },
            }),
          )
          .timeout(const Duration(seconds: 8));
    } on Object {
      throw const LinkCheckUnavailable();
    }
    if (response.statusCode != 200) {
      throw const LinkCheckUnavailable();
    }
    final Object? json = jsonDecode(response.body);
    final Object? matches = json is Map ? json['matches'] : null;
    return (
      threats: <String>{
        if (matches is List)
          for (final Object? m in matches)
            if (m is Map && m['threatType'] is String)
              m['threatType'] as String,
      }.toList(),
    );
  }
}

/// The online checks; tests replace them with a fake.
final Provider<LinkOnline> linkOnlineProvider = Provider<LinkOnline>(
  (Ref ref) => HttpLinkOnline(),
);
