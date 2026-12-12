import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/content.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'host/host.dart' as host;
import 'scan_sound_player.dart';
import 'scan_sounds.dart';
import 'system_channel.dart';

/// How an action handed to the system ended.
enum SystemOutcome {
  /// Done, or the system's own screen took over.
  done,

  /// The user closed the system's screen without doing it.
  cancelled,

  /// Nothing here could do it.
  failed,
}

/// How joining a Wi‑Fi network ended.
enum WifiJoin {
  /// Joined.
  joined,

  /// Saved: the system joins once the user allows it (Android 10).
  saved,

  /// The user said no.
  cancelled,

  /// It could not be joined.
  failed,
}

/// How adding an eSIM ended.
enum EsimAdd {
  /// The system's eSIM setup opened with the code.
  opened,

  /// The eSIM settings opened and the code is on the clipboard, to paste
  /// there (Android).
  pasteCode,

  /// Nothing here adds an eSIM.
  failed,
}

/// Opens [url] in the way [mode] says; `false` when nothing took it.
typedef UrlLauncher = Future<bool> Function(Uri url, LaunchMode mode);

/// Hands a file to the system's app for it; see [host.handFile].
typedef FileHandler = Future<bool> Function(
  Uint8List bytes,
  String name,
  String mimeType, {
  bool view,
});

/// Runs a program; see [host.runCommand].
typedef CommandRunner = Future<host.CommandRun?> Function(
  String program,
  List<String> arguments,
);

Future<bool> _launch(Uri url, LaunchMode mode) async {
  try {
    return await launchUrl(url, mode: mode);
  } on PlatformException {
    return false;
  }
}

/// What the app asks of the system: copy, share, open a link, add a
/// contact or an event, join a network, add an eSIM, play a sound. Phones
/// use their own screens for these (through [systemChannel]); computers and
/// browsers get a file for the app that takes it. Tests put a recorder in
/// its place.
class SystemActions {
  SystemActions({
    TargetPlatform? platform,
    this._isWeb = kIsWeb,
    this._channel = systemChannel,
    UrlLauncher launch = _launch,
    this._handFile = host.handFile,
    this._runCommand = host.runCommand,
  }) : _platform = platform ?? defaultTargetPlatform,
       _launchUrl = launch;

  final TargetPlatform _platform;
  final bool _isWeb;
  final MethodChannel _channel;
  final UrlLauncher _launchUrl;
  final FileHandler _handFile;
  final CommandRunner _runCommand;
  late final ScanSoundPlayer _sounds = ScanSoundPlayer(
    platform: _platform,
    isWeb: _isWeb,
    channel: _channel,
    runCommand: _runCommand,
  );

  bool _canJoinWifi = false;
  bool _canAddEsim = false;

  bool get _android => !_isWeb && _platform == TargetPlatform.android;
  bool get _ios => !_isWeb && _platform == TargetPlatform.iOS;
  bool get _linux => !_isWeb && _platform == TargetPlatform.linux;
  bool get _windows => !_isWeb && _platform == TargetPlatform.windows;

  /// Asks the system once, before the first screen, what it can do here.
  Future<void> prepare() async {
    // Ready before the first scan, without holding up the first screen.
    unawaited(_sounds.prepare());
    if (_isWeb) {
      return;
    }
    if (_linux) {
      // NetworkManager joins networks; without it, the password is copied.
      final host.CommandRun? run = await _runCommand('nmcli', <String>[
        '-t',
        '-f',
        'RUNNING',
        'general',
      ]);
      _canJoinWifi = run?.exitCode == 0 && run!.output.trim() == 'running';
      return;
    }
    if (!_android && !_ios && !_windows) {
      return;
    }
    try {
      final Map<String, Object?>? abilities = await _channel
          .invokeMapMethod<String, Object?>('abilities');
      _canJoinWifi = abilities?['wifi'] == true;
      _canAddEsim = abilities?['esim'] == true;
    } on Exception {
      // An older runner: the fallbacks stay.
    }
  }

  /// Puts [text] on the clipboard.
  Future<void> copy(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  /// Opens [url]: a web page in the app it belongs to (WhatsApp, Maps…),
  /// else in a browser tab inside the app on phones, in the browser
  /// elsewhere; any other link in its app. `false` when nothing opened it.
  Future<bool> openLink(Uri url) async {
    final bool web = url.scheme == 'http' || url.scheme == 'https';
    if (web && (_android || _ios)) {
      if (await _launchUrl(url, LaunchMode.externalNonBrowserApplication)) {
        return true;
      }
      return _launchUrl(url, LaunchMode.inAppBrowserView);
    }
    return _launchUrl(url, LaunchMode.externalApplication);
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

  /// Opens [contact] in the system's new-contact screen for a last look
  /// before saving: Contacts on phones; elsewhere the card [vCard] as a
  /// `.vcf` file for the app that takes it.
  Future<SystemOutcome> addContact(ContactContent contact, String vCard) {
    if (_android) {
      return _call('addContact', contactFields(contact));
    }
    if (_ios) {
      return _call('addContact', <String, Object?>{'vCard': vCard});
    }
    return _file(vCard, 'contact.vcf', 'text/vcard');
  }

  /// Opens [event] in the system's new-event screen: the calendar on
  /// phones; elsewhere [iCalendar] as an `.ics` file for the calendar app.
  Future<SystemOutcome> addEvent(EventContent event, String iCalendar) {
    if (_android || _ios) {
      return _call('addEvent', eventFields(event, android: _android));
    }
    return _file(iCalendar, 'event.ics', 'text/calendar');
  }

  /// Whether the app can join a Wi‑Fi network itself: Android, iOS with
  /// the Hotspot Configuration capability, Windows with a Wi‑Fi adapter,
  /// Linux with NetworkManager. Not macOS (joining needs Location access
  /// and leaves the sandbox) nor browsers.
  bool get canJoinWifi => _canJoinWifi;

  /// Joins [wifi] through the system.
  Future<WifiJoin> joinWifi(WifiContent wifi) async {
    if (!_canJoinWifi || !wifiJoinable(wifi)) {
      return WifiJoin.failed;
    }
    if (_linux) {
      return _nmcli(wifi);
    }
    try {
      final String? answer = await _channel.invokeMethod<String>(
        'joinWifi',
        <String, Object?>{
          'ssid': wifi.ssid,
          'password': wifi.password ?? '',
          'security': wifi.security.name,
          'hidden': wifi.hidden,
        },
      );
      return WifiJoin.values.asNameMap()[answer] ?? WifiJoin.failed;
    } on Exception {
      return WifiJoin.failed;
    }
  }

  /// Joins through NetworkManager; it asks for a password of the system
  /// when its rules want one.
  Future<WifiJoin> _nmcli(WifiContent wifi) async {
    final String password = wifi.password ?? '';
    final host.CommandRun? run = await _runCommand(
      'nmcli',
      nmcliJoinArguments(wifi.ssid, password, wifi.security, wifi.hidden),
    );
    return run?.exitCode == 0 ? WifiJoin.joined : WifiJoin.failed;
  }

  /// Whether the system adds an eSIM from its code: iOS 17.4 and later,
  /// Android phones with an eSIM.
  bool get canAddEsim => _canAddEsim;

  /// Adds the eSIM of [activationCode] (`LPA:1$…`): Apple's eSIM setup on
  /// iOS; on Android the eSIM settings, with the code on the clipboard.
  Future<EsimAdd> addEsim(String activationCode) async {
    if (!_canAddEsim) {
      return EsimAdd.failed;
    }
    if (_ios) {
      return await _launchUrl(
            esimSetupUri(activationCode),
            LaunchMode.externalApplication,
          )
          ? EsimAdd.opened
          : EsimAdd.failed;
    }
    await copy(activationCode);
    final SystemOutcome outcome = await _call('addEsim', <String, Object?>{
      'code': activationCode,
    });
    return outcome == SystemOutcome.failed ? EsimAdd.failed : EsimAdd.pasteCode;
  }

  /// Plays [sound] at once: a code taken or refused, or a preview in
  /// Settings.
  void scanSound(ScanSound sound) => _sounds.play(sound);

  Future<SystemOutcome> _call(String method, Map<String, Object?> args) async {
    try {
      final String? answer = await _channel.invokeMethod<String>(method, args);
      return SystemOutcome.values.asNameMap()[answer] ?? SystemOutcome.failed;
    } on Exception {
      return SystemOutcome.failed;
    }
  }

  Future<SystemOutcome> _file(String text, String name, String mime) async =>
      await _handFile(Uint8List.fromList(utf8.encode(text)), name, mime)
      ? SystemOutcome.done
      : SystemOutcome.failed;
}

/// Whether [wifi] is a network the system joins from a password: not an
/// enterprise (EAP) one, which needs a user name and certificates.
bool wifiJoinable(WifiContent wifi) =>
    wifi.ssid.isNotEmpty &&
    wifi.security != WifiSecurity.enterprise &&
    wifi.security != WifiSecurity.unknown;

/// The `nmcli` arguments that join a network and wait for it.
List<String> nmcliJoinArguments(
  String ssid,
  String password,
  WifiSecurity security,
  bool hidden,
) => <String>[
  '--wait',
  '30',
  'device',
  'wifi',
  'connect',
  ssid,
  if (security != WifiSecurity.none && password.isNotEmpty) ...<String>[
    if (security == WifiSecurity.wep) ...<String>['wep-key-type', 'key'],
    'password',
    password,
  ],
  if (hidden) ...<String>['hidden', 'yes'],
];

/// Apple's eSIM setup link for an activation code (iOS 17.4 and later).
Uri esimSetupUri(String activationCode) => Uri.https(
  'esimsetup.apple.com',
  '/esim_qrcode_provisioning',
  <String, String>{'carddata': activationCode.trim()},
);

/// The fields of [c] for Android's new-contact screen.
Map<String, Object?> contactFields(ContactContent c) {
  String two(int n) => n.toString().padLeft(2, '0');
  return <String, Object?>{
    'name': ?c.name,
    'organization': ?c.organization,
    'title': ?c.title,
    'note': ?c.note,
    'phones': c.phones,
    'emails': c.emails,
    'urls': <String>[for (final Uri u in c.urls) '$u'],
    'addresses': c.addresses,
    if (c.birthDate case final DateTime d)
      'birthday':
          '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-'
          '${two(d.day)}',
  };
}

/// The fields of [e] for the system's new-event screen, times in
/// milliseconds. An all-day event goes by its days: Android counts them
/// from midnight UTC and ends on the day after, iOS from local midnight and
/// ends on its last day.
Map<String, Object?> eventFields(EventContent e, {required bool android}) {
  int day(DateTime d) => android
      ? DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch
      : DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
  final int start;
  final int end;
  if (e.allDay) {
    start = day(e.start);
    // iCalendar ends an all-day event on the day after the last one.
    final DateTime after = e.end ?? e.start.add(const Duration(days: 1));
    end = android ? day(after) : day(after) - 1000;
  } else {
    start = e.start.millisecondsSinceEpoch;
    end =
        (e.end ?? e.start.add(const Duration(hours: 1))).millisecondsSinceEpoch;
  }
  return <String, Object?>{
    'title': e.summary,
    'start': start,
    'end': end,
    'allDay': e.allDay,
    'location': ?e.location,
    'notes': ?e.description,
  };
}

/// The app's [SystemActions]; tests override it.
final Provider<SystemActions> systemActionsProvider = Provider<SystemActions>(
  (Ref ref) => SystemActions(),
);
