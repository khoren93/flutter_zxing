import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../data/sync/sync_format.dart';
import '../../data/sync/sync_store.dart';

/// Gives an OAuth access token for the Drive scope; [renew] asks for a new
/// one after the old one was refused. Throws [SyncException] with
/// [SyncProblem.signedOut] when the user must sign in again.
typedef DriveToken = Future<String> Function({bool renew});

/// Google Drive's hidden app folder (`appDataFolder`) over the Drive v3
/// REST API. Only this app's OAuth client can see the folder, and the
/// `drive.appdata` scope reaches nothing else of the user's Drive.
class DriveSyncStore implements SyncStore {
  DriveSyncStore({required this.token, http.Client? client})
    : _client = client ?? http.Client();

  /// The only scope sync asks for.
  static const String scope = 'https://www.googleapis.com/auth/drive.appdata';

  static const String _api = 'www.googleapis.com';
  static const Duration _timeout = Duration(seconds: 30);
  static const Map<String, String> _agent = <String, String>{
    'User-Agent': 'ZXScanner/2.0 (+https://github.com/khoren93/flutter_zxing)',
  };

  /// Where the access token comes from.
  final DriveToken token;
  final http.Client _client;

  @override
  Future<List<SyncFile>> list() async {
    final List<SyncFile> files = <SyncFile>[];
    String? page;
    do {
      final http.Response response = await _send(
        'GET',
        Uri.https(_api, '/drive/v3/files', <String, String>{
          'spaces': 'appDataFolder',
          'q': "name contains 'zxs1.' and trashed = false",
          'fields': 'nextPageToken,files(id,name,modifiedTime)',
          'pageSize': '1000',
          'pageToken': ?page,
        }),
      );
      final Object? json = jsonDecode(response.body);
      if (json is! Map<String, Object?>) {
        throw const SyncException(SyncProblem.failed, 'list: not JSON');
      }
      for (final Object? f
          in (json['files'] as List<Object?>?) ?? <Object?>[]) {
        if (f case final Map<String, Object?> file
            when file['id'] is String && file['name'] is String) {
          final Object? modified = file['modifiedTime'];
          final String id = file['id']! as String;
          final String name = file['name']! as String;
          files.add(
            SyncFile(
              id: id,
              name: name,
              modified: modified is String
                  ? DateTime.tryParse(modified)?.toUtc()
                  : null,
            ),
          );
        }
      }
      page = json['nextPageToken'] as String?;
    } while (page != null);
    return files;
  }

  @override
  Future<String> read(SyncFile file) async {
    final http.Response response = await _send(
      'GET',
      Uri.https(_api, '/drive/v3/files/${file.id}', <String, String>{
        'alt': 'media',
      }),
      gone: file.name,
    );
    return utf8.decode(response.bodyBytes);
  }

  @override
  Future<void> write(String name, String text) async {
    // One multipart request: the file's metadata, then its content.
    const String boundary = 'zxscanner-sync-boundary';
    final String body =
        '--$boundary\r\n'
        'Content-Type: application/json; charset=UTF-8\r\n\r\n'
        '${jsonEncode(<String, Object?>{
          'name': name,
          'parents': <String>['appDataFolder'],
          'mimeType': 'application/json',
        })}\r\n'
        '--$boundary\r\n'
        'Content-Type: application/json; charset=UTF-8\r\n\r\n'
        '$text\r\n'
        '--$boundary--\r\n';
    await _send(
      'POST',
      Uri.https(_api, '/upload/drive/v3/files', <String, String>{
        'uploadType': 'multipart',
        'fields': 'id',
      }),
      contentType: 'multipart/related; boundary=$boundary',
      body: utf8.encode(body),
    );
  }

  @override
  Future<void> remove(SyncFile file) async {
    try {
      await _send(
        'DELETE',
        Uri.https(_api, '/drive/v3/files/${file.id}'),
        gone: file.name,
      );
    } on SyncFileGone {
      return;
    }
  }

  /// The address of the signed-in account, if Drive tells it; for the
  /// Sync page only.
  Future<String?> account() async {
    try {
      final http.Response response = await _send(
        'GET',
        Uri.https(_api, '/drive/v3/about', <String, String>{
          'fields': 'user(emailAddress)',
        }),
      );
      final Object? json = jsonDecode(response.body);
      if (json case {'user': {'emailAddress': final String email}}) {
        return email;
      }
    } on Object {
      return null;
    }
    return null;
  }

  /// Sends a request with the token; a refused token is renewed once.
  /// Maps failures to [SyncException]s, and a missing file named [gone] to
  /// [SyncFileGone].
  Future<http.Response> _send(
    String method,
    Uri url, {
    String? contentType,
    List<int>? body,
    String? gone,
  }) async {
    for (int attempt = 0; ; attempt++) {
      final String bearer = await token(renew: attempt > 0);
      final http.Request request = http.Request(method, url)
        ..headers.addAll(_agent)
        ..headers['Authorization'] = 'Bearer $bearer';
      if (contentType != null) {
        request.headers['Content-Type'] = contentType;
      }
      if (body != null) {
        request.bodyBytes = body;
      }
      final http.Response response;
      try {
        response = await http.Response.fromStream(
          await _client.send(request).timeout(_timeout),
        ).timeout(_timeout);
      } on Object catch (e) {
        throw SyncException(SyncProblem.offline, '$e');
      }
      final int status = response.statusCode;
      if (status >= 200 && status < 300) {
        return response;
      }
      if (status == 401 && attempt == 0) {
        continue;
      }
      if (status == 404 && gone != null) {
        throw SyncFileGone(gone);
      }
      throw SyncException(_problem(status, response.body), '$method $status');
    }
  }

  static SyncProblem _problem(int status, String body) {
    if (status == 401) {
      return SyncProblem.signedOut;
    }
    if (status == 403) {
      final String reason = _reason(body);
      if (reason == 'storageQuotaExceeded') {
        return SyncProblem.full;
      }
      if (reason == 'insufficientPermissions' ||
          reason == 'insufficientFilePermissions' ||
          reason == 'authError') {
        return SyncProblem.signedOut;
      }
      // Rate limits are 403 too.
      return SyncProblem.offline;
    }
    if (status == 429 || status >= 500) {
      return SyncProblem.offline;
    }
    return SyncProblem.failed;
  }

  /// The `reason` of the first error in a Google API error body.
  static String _reason(String body) {
    try {
      final Object? json = jsonDecode(body);
      if (json case {
        'error': {'errors': [{'reason': final String reason}, ...]},
      }) {
        return reason;
      }
    } on FormatException {
      return '';
    }
    return '';
  }
}
