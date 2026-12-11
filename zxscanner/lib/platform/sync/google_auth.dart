import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';

import '../../data/sync/sync_format.dart';
import 'drive_store.dart';
import 'token_vault.dart';

/// Where the desktop flow keeps its refresh token between launches: the
/// system's secret store ([GoogleTokenVault]). Both throw [SyncException]
/// with [SyncProblem.secretStore] when the store cannot be used.
typedef TokenVault = ({
  Future<String?> Function() read,
  Future<void> Function(String?) write,
});

/// The user closed the sign-in, or said no.
class SignInCanceled implements Exception {
  const SignInCanceled();
}

/// Signing in to Google for sync, and the access token for Drive.
///
/// Why two ways:
/// - Android, iOS and the web use `google_sign_in`, Google's own package:
///   Credential Manager on Android, the GoogleSignIn SDK on iOS (SwiftPM),
///   Google Identity Services in browsers. These systems refuse or discourage
///   other OAuth redirects for new clients.
/// - macOS, Windows and Linux use the "installed app" flow with a loopback
///   redirect and PKCE ([createLoopbackAuth]): no package covers Windows and
///   Linux, and the SDK on macOS would need a keychain-sharing entitlement.
///   Its refresh token is kept in the system's secret store: the Keychain,
///   Windows data protection, the Secret Service.
///
/// Both ask only for `drive.appdata` (plus `email` on desktops, to show the
/// account), so the app never sees the rest of the user's Drive.
abstract interface class GoogleAuth {
  /// Whether this build has the client id this system needs.
  bool get configured;

  /// Signs in, showing Google's pages; returns the account's address when
  /// it is known. Throws [SignInCanceled] or [SyncException].
  Future<String?> signIn();

  /// An access token for [DriveSyncStore.scope]. [renew] drops the one
  /// held; [interactive] lets it show Google's pages (the web asks again
  /// after an hour). Throws [SyncException] with [SyncProblem.signedOut]
  /// when it cannot.
  Future<String> token({bool renew = false, bool interactive = false});

  /// Forgets the account and revokes the app's access.
  Future<void> signOut();
}

/// The OAuth client ids of the build, from `--dart-define`; none are kept
/// in the source. Without them Sync says "Not set up in this build" and
/// sends nothing.
abstract final class GoogleClientIds {
  /// The "Web application" client: used by the web, and by Android as its
  /// server client id (Android's own client is matched by package name
  /// and signing certificate, not by id).
  static const String web = String.fromEnvironment('ZXS_GOOGLE_CLIENT_ID_WEB');

  /// The "iOS" client.
  static const String ios = String.fromEnvironment('ZXS_GOOGLE_CLIENT_ID_IOS');

  /// The "Desktop app" client of macOS, Windows and Linux, with its secret,
  /// which Google gives desktop clients and does not treat as confidential.
  static const String desktop = String.fromEnvironment(
    'ZXS_GOOGLE_CLIENT_ID_DESKTOP',
  );
  static const String desktopSecret = String.fromEnvironment(
    'ZXS_GOOGLE_CLIENT_SECRET_DESKTOP',
  );
}

/// A [GoogleAuth] for a build without a client id.
class NoGoogleAuth implements GoogleAuth {
  const NoGoogleAuth();

  @override
  bool get configured => false;

  @override
  Future<String?> signIn() =>
      Future<String?>.error(const SyncException(SyncProblem.notSetUp));

  @override
  Future<String> token({bool renew = false, bool interactive = false}) =>
      Future<String>.error(const SyncException(SyncProblem.notSetUp));

  @override
  Future<void> signOut() async {}
}

/// [GoogleAuth] through `google_sign_in`: Android, iOS and the web.
class PluginGoogleAuth implements GoogleAuth {
  PluginGoogleAuth({this.clientId, this.serverClientId});

  /// The client of iOS or the web.
  final String? clientId;

  /// The web client, which Android needs.
  final String? serverClientId;

  static const List<String> _scopes = <String>[DriveSyncStore.scope];

  Future<void>? _init;
  String? _access;

  GoogleSignIn get _google => GoogleSignIn.instance;

  @override
  bool get configured =>
      (clientId ?? '').isNotEmpty || (serverClientId ?? '').isNotEmpty;

  Future<void> _ready() => _init ??= _google.initialize(
    clientId: (clientId ?? '').isEmpty ? null : clientId,
    serverClientId: (serverClientId ?? '').isEmpty ? null : serverClientId,
  );

  @override
  Future<String?> signIn() => _guard(() async {
    await _ready();
    if (_google.supportsAuthenticate()) {
      final GoogleSignInAccount account = await _google.authenticate(
        scopeHint: _scopes,
      );
      _access = (await account.authorizationClient.authorizeScopes(_scopes))
          .accessToken;
      return account.email;
    }
    // The web signs in with the authorization itself; Drive tells the
    // address afterwards.
    _access = (await _google.authorizationClient.authorizeScopes(_scopes))
        .accessToken;
    return null;
  });

  @override
  Future<String> token({bool renew = false, bool interactive = false}) =>
      _guard(() async {
        await _ready();
        final String? held = _access;
        if (held != null && !renew) {
          return held;
        }
        if (held != null) {
          _access = null;
          await _google.authorizationClient.clearAuthorizationToken(
            accessToken: held,
          );
        }
        final GoogleSignInAccount? account =
            await (_google.attemptLightweightAuthentication() ??
                Future<GoogleSignInAccount?>.value());
        final GoogleSignInAuthorizationClient client =
            account?.authorizationClient ?? _google.authorizationClient;
        final GoogleSignInClientAuthorization? auth =
            await client.authorizationForScopes(_scopes) ??
            (interactive ? await client.authorizeScopes(_scopes) : null);
        if (auth == null) {
          throw const SyncException(SyncProblem.signedOut);
        }
        return _access = auth.accessToken;
      });

  @override
  Future<void> signOut() async {
    _access = null;
    try {
      await _ready();
      await _google.disconnect();
    } on Object {
      // Signed out here at least.
      await _google.signOut().catchError((Object _) {});
    }
  }

  static Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on GoogleSignInException catch (e) {
      switch (e.code) {
        case GoogleSignInExceptionCode.canceled:
        case GoogleSignInExceptionCode.interrupted:
          throw const SignInCanceled();
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          throw SyncException(SyncProblem.notSetUp, e.description);
        case GoogleSignInExceptionCode.uiUnavailable:
        case GoogleSignInExceptionCode.userMismatch:
          throw SyncException(SyncProblem.signedOut, e.description);
        case GoogleSignInExceptionCode.unknownError:
          throw SyncException(SyncProblem.failed, e.description);
      }
    }
  }
}
