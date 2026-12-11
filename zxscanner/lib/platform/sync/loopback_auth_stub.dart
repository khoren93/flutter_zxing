import 'package:http/http.dart' as http;

import 'google_auth.dart';

/// Browsers sign in with `google_sign_in`; the loopback flow needs a
/// server socket.
GoogleAuth createLoopbackAuth({
  required String clientId,
  required String clientSecret,
  required TokenVault vault,
  required Future<void> Function(Uri url) openBrowser,
  http.Client? client,
}) => const NoGoogleAuth();
