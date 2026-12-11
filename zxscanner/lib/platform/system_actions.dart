import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/content.dart';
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

  /// Opens the system share sheet with a file of [bytes] called [name],
  /// such as a contact card: the user picks the app that takes it.
  Future<void> shareFile(
    Uint8List bytes, {
    required String name,
    required String mimeType,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile.fromData(bytes, name: name, mimeType: mimeType)],
        fileNameOverrides: <String>[name],
      ),
    );
  }

  /// Hands the contact card [vCard] to the system's contacts. Until the
  /// native step (C2-02) it goes through the share sheet as a `.vcf` file,
  /// which Contacts opens for a last look before saving.
  Future<void> addContact(String vCard) => shareFile(
    Uint8List.fromList(utf8.encode(vCard)),
    name: 'contact.vcf',
    mimeType: 'text/vcard',
  );

  /// Hands the event [iCalendar] to the system's calendar, as an `.ics`
  /// file through the share sheet until C2-02.
  Future<void> addEvent(String iCalendar) => shareFile(
    Uint8List.fromList(utf8.encode(iCalendar)),
    name: 'event.ics',
    mimeType: 'text/calendar',
  );

  /// Whether the app can join a Wi‑Fi network itself. Not yet anywhere:
  /// joining needs the native step of C2-02.
  bool get canJoinWifi => false;

  /// Joins [wifi]; `false` when it could not.
  Future<bool> joinWifi(WifiContent wifi) async => false;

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
