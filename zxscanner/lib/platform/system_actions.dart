import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'tone.dart';

/// What the app asks of the system: copy, share, open a link, play a
/// sound. Tests put a recorder in its place.
class SystemActions {
  const SystemActions();

  /// Puts [text] on the clipboard.
  Future<void> copy(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  /// Opens [url] in the browser or the app it belongs to.
  Future<void> openLink(Uri url) async {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  /// Opens the system share sheet with [text].
  Future<void> share(String text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  }

  /// The scan sound where the scanner has none of its own: a tone in
  /// browsers, the system's alert sound on computers.
  void scanSound({required bool good}) {
    if (kIsWeb) {
      playTone(good: good);
    } else {
      unawaited(SystemSound.play(SystemSoundType.alert));
    }
  }
}

/// The app's [SystemActions]; tests override it.
final Provider<SystemActions> systemActionsProvider = Provider<SystemActions>(
  (Ref ref) => const SystemActions(),
);
