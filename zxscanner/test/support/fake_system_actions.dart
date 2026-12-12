import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/content.dart';
import 'package:zxscanner/platform/scan_sounds.dart';
import 'package:zxscanner/platform/system_actions.dart';

/// [SystemActions] that only record what was asked.
class FakeSystemActions implements SystemActions {
  FakeSystemActions({
    this.canJoinWifi = false,
    this.wifiJoins = true,
    this.wifiJoin,
    this.canAddEsim = false,
    this.esimAdd = EsimAdd.opened,
    this.opens = true,
    this.adds = SystemOutcome.done,
  });

  /// Whether joining a network is offered.
  @override
  bool canJoinWifi;

  /// Whether [joinWifi] joins; [wifiJoin] says more when set.
  bool wifiJoins;

  /// What [joinWifi] answers, over [wifiJoins].
  WifiJoin? wifiJoin;

  /// Whether adding an eSIM is offered.
  @override
  bool canAddEsim;

  /// What [addEsim] answers.
  EsimAdd esimAdd;

  /// Whether [openLink] finds an app.
  bool opens;

  /// What [addContact] and [addEvent] answer.
  SystemOutcome adds;

  /// The networks joined.
  final List<WifiContent> joined = <WifiContent>[];

  /// The eSIM activation codes added.
  final List<String> esims = <String>[];

  /// The files shared, by name.
  final Map<String, Uint8List> files = <String, Uint8List>{};

  /// The contact cards added.
  final List<String> contacts = <String>[];

  /// The events added.
  final List<String> events = <String>[];

  /// The texts put on the clipboard.
  final List<String> copied = <String>[];

  /// The links opened, or tried where [opens] is false.
  final List<Uri> opened = <Uri>[];

  /// The texts shared.
  final List<String> shared = <String>[];

  /// The sounds played.
  final List<ScanSound> sounds = <ScanSound>[];

  @override
  Future<void> prepare() async {}

  @override
  Future<void> copy(String text) async => copied.add(text);

  @override
  Future<bool> openLink(Uri url) async {
    opened.add(url);
    return opens;
  }

  @override
  Future<void> share(String text) async => shared.add(text);

  @override
  Future<void> shareFile(
    Uint8List bytes, {
    required String name,
    required String mimeType,
  }) async => files[name] = bytes;

  @override
  Future<SystemOutcome> addContact(ContactContent contact, String vCard) async {
    contacts.add(vCard);
    return adds;
  }

  @override
  Future<SystemOutcome> addEvent(EventContent event, String iCalendar) async {
    events.add(iCalendar);
    return adds;
  }

  @override
  Future<WifiJoin> joinWifi(WifiContent wifi) async {
    joined.add(wifi);
    return wifiJoin ?? (wifiJoins ? WifiJoin.joined : WifiJoin.failed);
  }

  @override
  Future<EsimAdd> addEsim(String activationCode) async {
    esims.add(activationCode);
    return esimAdd;
  }

  @override
  void scanSound(ScanSound sound) => sounds.add(sound);
}
