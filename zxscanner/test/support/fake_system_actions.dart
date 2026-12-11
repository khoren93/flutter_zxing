import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/content.dart';
import 'package:zxscanner/platform/system_actions.dart';

/// [SystemActions] that only record what was asked.
class FakeSystemActions implements SystemActions {
  FakeSystemActions({this.canJoinWifi = false, this.wifiJoins = true});

  /// Whether joining a network is offered.
  @override
  bool canJoinWifi;

  /// What [joinWifi] answers.
  bool wifiJoins;

  /// The networks joined.
  final List<WifiContent> joined = <WifiContent>[];

  /// The files shared, by name.
  final Map<String, Uint8List> files = <String, Uint8List>{};

  /// The contact cards added.
  final List<String> contacts = <String>[];

  /// The events added.
  final List<String> events = <String>[];

  /// The texts put on the clipboard.
  final List<String> copied = <String>[];

  /// The links opened.
  final List<Uri> opened = <Uri>[];

  /// The texts shared.
  final List<String> shared = <String>[];

  /// The sounds played: `true` for a code taken.
  final List<bool> sounds = <bool>[];

  @override
  Future<void> copy(String text) async => copied.add(text);

  @override
  Future<void> openLink(Uri url) async => opened.add(url);

  @override
  Future<void> share(String text) async => shared.add(text);

  @override
  Future<void> shareFile(
    Uint8List bytes, {
    required String name,
    required String mimeType,
  }) async => files[name] = bytes;

  @override
  Future<void> addContact(String vCard) async => contacts.add(vCard);

  @override
  Future<void> addEvent(String iCalendar) async => events.add(iCalendar);

  @override
  Future<bool> joinWifi(WifiContent wifi) async {
    joined.add(wifi);
    return wifiJoins;
  }

  @override
  void scanSound({required bool good}) => sounds.add(good);
}
