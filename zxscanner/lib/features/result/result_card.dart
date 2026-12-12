import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/scanner.dart';

import '../../platform/online_facts.dart';
import '../../ui/icons.dart';
import 'link_check.dart';

/// How a check, a row of a check or a field reads: passed, needs care,
/// failed, says nothing either way, or was not done.
enum ResultTone { ok, warn, bad, neutral, off }

/// What an action does; the page carries it out with the system's help.
@immutable
sealed class ResultIntent {
  const ResultIntent();
}

/// Puts [text] on the clipboard.
final class CopyIntent extends ResultIntent {
  const CopyIntent(this.text);

  final String text;
}

/// Opens [uri] in the browser or the app it belongs to. Where no app opens
/// it, [orCopy] goes on the clipboard instead, with [copiedNote] or a
/// general notice.
final class OpenIntent extends ResultIntent {
  const OpenIntent(this.uri, {this.orCopy, this.copiedNote});

  final Uri uri;
  final String? orCopy;
  final String? copiedNote;
}

/// Shares [text].
final class ShareIntent extends ResultIntent {
  const ShareIntent(this.text);

  final String text;
}

/// Hands [contact], written as the vCard [vCard], to the system's
/// contacts.
final class AddContactIntent extends ResultIntent {
  const AddContactIntent(this.contact, this.vCard);

  final ContactContent contact;
  final String vCard;
}

/// Hands [event], written as the iCalendar [iCalendar], to the system's
/// calendar.
final class AddEventIntent extends ResultIntent {
  const AddEventIntent(this.event, this.iCalendar);

  final EventContent event;
  final String iCalendar;
}

/// Adds the eSIM of [activationCode] through the system.
final class AddEsimIntent extends ResultIntent {
  const AddEsimIntent(this.activationCode);

  final String activationCode;
}

/// Saves [bytes] as a file called [name].
final class SaveFileIntent extends ResultIntent {
  const SaveFileIntent(this.bytes, this.name);

  final Uint8List bytes;
  final String name;
}

/// Joins the Wi‑Fi network [wifi].
final class JoinWifiIntent extends ResultIntent {
  const JoinWifiIntent(this.wifi);

  final WifiContent wifi;
}

/// Shows the code large, to be scanned from the screen.
final class ShowCodeIntent extends ResultIntent {
  const ShowCodeIntent();
}

/// Opens Create with the content of the History row [rowId] filled in, as
/// a new code of [kind] (the name of its `CreateKind`).
final class EditCopyIntent extends ResultIntent {
  const EditCopyIntent(this.kind, this.rowId);

  final String kind;
  final String rowId;
}

/// Shows the fields kept hidden until asked: a driver's license.
final class RevealIntent extends ResultIntent {
  const RevealIntent();
}

/// A button of the result: its words, icon and what it does.
@immutable
final class ResultAction {
  const ResultAction(this.label, this.intent, {this.icon});

  final String label;
  final ScannerIconData? icon;

  /// `null` shows the button disabled, as "Connected" after joining.
  final ResultIntent? intent;
}

/// One line of a check: a finding with its explanation.
@immutable
final class ResultCheckRow {
  const ResultCheckRow({
    required this.tone,
    required this.icon,
    required this.title,
    this.detail,
    this.online = false,
    this.live,
  });

  /// The online check this row stands for, with the address it would send;
  /// the page runs it once the user turns it on.
  final (LiveLinkCheck, Uri)? live;

  final ResultTone tone;
  final ScannerIconData icon;
  final String title;
  final String? detail;

  /// A check that would send something away: marked "online" and not done
  /// unless the user turns it on.
  final bool online;
}

/// The online checks of a link (C2-03), off until the user turns them on.
enum LiveLinkCheck {
  /// Where a short link leads, asked of its host without opening the page.
  unshorten,

  /// Google Safe Browsing.
  safeBrowsing,
}

/// The check of a link or a payment: a headline and its findings.
@immutable
final class ResultCheck {
  const ResultCheck({
    required this.tone,
    required this.icon,
    required this.title,
    this.rows = const <ResultCheckRow>[],
  });

  final ResultTone tone;
  final ScannerIconData icon;
  final String title;
  final List<ResultCheckRow> rows;
}

/// A labelled value of the result.
@immutable
final class ResultField {
  const ResultField(
    this.label,
    this.value, {
    this.detail,
    this.mono = false,
    this.copy,
    this.secret = false,
    this.tone,
  });

  final String label;
  final String value;

  /// A quieter line under the value.
  final String? detail;

  /// Written in mono: account numbers, codes, addresses.
  final bool mono;

  /// What its copy button copies; `null` for none.
  final String? copy;

  /// Hidden behind dots until shown: a password, a secret.
  final bool secret;

  /// A value that warns, such as an expiry date that has passed.
  final ResultTone? tone;
}

/// A quiet remark under the fields.
@immutable
final class ResultNote {
  const ResultNote(this.icon, this.text);

  final ScannerIconData icon;
  final String text;
}

/// Details a service on the internet could add (product, book, vehicle):
/// off until the user turns them on (C2-04).
@immutable
final class ResultOnline {
  const ResultOnline({
    required this.label,
    required this.service,
    required this.title,
    required this.detail,
    required this.query,
  });

  /// The number to look up.
  final FactsQuery query;

  /// What the details are: "Product".
  final String label;

  /// Who would be asked: "Open Food Facts".
  final String service;
  final String title;
  final String detail;
}

/// Everything the result page shows for one code, in the order of the
/// design (D-04): what it is, the check, one main action, the fields, how
/// it was read; History's part is added by the page.
@immutable
final class ResultCard {
  const ResultCard({
    required this.icon,
    required this.kind,
    required this.title,
    this.titleMono = false,
    this.subtitle,
    this.link,
    this.check,
    this.primary,
    this.primaryInk = false,
    this.secondary,
    this.quick = const <ResultAction>[],
    this.chips = const <ResultAction>[],
    this.online,
    this.fields = const <ResultField>[],
    this.notes = const <ResultNote>[],
    this.asRead,
    this.asReadLabel,
    this.copyText,
  });

  /// The kind's icon.
  final ScannerIconData icon;

  /// What it is, above the title: "Link", "Payment · SEPA".
  final String kind;
  final String title;

  /// The title is a code a person types: a VIN, a setup code.
  final bool titleMono;
  final String? subtitle;

  /// The check of a link, for its full address.
  final LinkCheck? link;
  final ResultCheck? check;

  /// The one main action.
  final ResultAction? primary;

  /// The main action is the careful one (copy an address that deceives):
  /// ink, not mint.
  final bool primaryInk;
  final ResultAction? secondary;

  /// Large buttons in a row: call, message, email, website.
  final List<ResultAction> quick;

  /// Smaller actions after the main ones.
  final List<ResultAction> chips;
  final ResultOnline? online;
  final List<ResultField> fields;
  final List<ResultNote> notes;

  /// The text as read, when the fields do not show all of it.
  final String? asRead;

  /// A label for [asRead] other than "As read".
  final String? asReadLabel;

  /// What ⌘C copies on a computer; `null` for nothing (a secret).
  final String? copyText;

  /// The same card with the smaller actions [chips].
  ResultCard withChips(List<ResultAction> chips) => ResultCard(
    icon: icon,
    kind: kind,
    title: title,
    titleMono: titleMono,
    subtitle: subtitle,
    link: link,
    check: check,
    primary: primary,
    primaryInk: primaryInk,
    secondary: secondary,
    quick: quick,
    chips: chips,
    online: online,
    fields: fields,
    notes: notes,
    asRead: asRead,
    asReadLabel: asReadLabel,
    copyText: copyText,
  );
}

/// Where the result is shown: what the system can do there.
@immutable
final class ResultPlatform {
  const ResultPlatform({
    required this.platform,
    required this.isWeb,
    required this.canShare,
    required this.canJoinWifi,
    this.canAddEsim = false,
  });

  final TargetPlatform platform;
  final bool isWeb;

  /// Whether there is a share sheet: also how a file of bytes is saved.
  final bool canShare;
  final bool canJoinWifi;
  final bool canAddEsim;

  bool get apple =>
      !isWeb &&
      (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS);

  bool get android => !isWeb && platform == TargetPlatform.android;
}

/// The search the app hands a text to: a private search engine, opened
/// only on the user's tap.
Uri searchUri(String query) =>
    Uri.https('duckduckgo.com', '/', <String, String>{'q': query});

/// A map at [geo]: the system's maps on Apple devices, the `geo:` link
/// Android hands to a map app, OpenStreetMap elsewhere.
Uri mapsUri(GeoContent geo, ResultPlatform where) {
  final String lat = '${geo.latitude}';
  final String lon = '${geo.longitude}';
  if (where.apple) {
    return Uri.https('maps.apple.com', '/', <String, String>{
      'll': '$lat,$lon',
      if (geo.query case final String q) 'q': q,
    });
  }
  if (where.android) {
    return geo.uri ?? Uri.parse('geo:$lat,$lon');
  }
  return Uri.https('www.openstreetmap.org', '/', <String, String>{
    'mlat': lat,
    'mlon': lon,
  }).replace(fragment: 'map=16/$lat/$lon');
}

/// Directions to [geo]: the system's maps on Apple devices, the map app
/// that takes Google's directions link on Android, OpenStreetMap elsewhere.
Uri directionsUri(GeoContent geo, ResultPlatform where) {
  final String point = '${geo.latitude},${geo.longitude}';
  if (where.apple) {
    return Uri.https('maps.apple.com', '/', <String, String>{'daddr': point});
  }
  if (where.android) {
    return Uri.https('www.google.com', '/maps/dir/', <String, String>{
      'api': '1',
      'destination': point,
    });
  }
  return Uri.https('www.openstreetmap.org', '/directions', <String, String>{
    'to': point,
  });
}

/// [value] in groups of four, as IBANs and long references are printed.
String groupedInFours(String value) {
  final String v = value.replaceAll(' ', '');
  return <String>[
    for (int i = 0; i < v.length; i += 4)
      v.substring(i, i + 4 > v.length ? v.length : i + 4),
  ].join(' ');
}

/// [bytes] as hex pairs, at most [max] of them and then "…".
String hexBytes(List<int> bytes, {int? max}) {
  final Iterable<int> shown = max == null ? bytes : bytes.take(max);
  final String hex = shown
      .map((int b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
      .join(' ');
  return max != null && bytes.length > max ? '$hex …' : hex;
}

/// A point as people read it: `40.1772° N, 44.5035° E`.
String coordinates(double latitude, double longitude) {
  String part(double v, String plus, String minus) =>
      '${v.abs().toStringAsFixed(4)}° ${v < 0 ? minus : plus}';
  return '${part(latitude, 'N', 'S')}, ${part(longitude, 'E', 'W')}';
}

/// Whether the check digit of a GTIN (8, 12, 13 or 14 digits) is right.
bool gtinCheckDigitValid(String gtin) {
  if (!RegExp(r'^\d{8,14}$').hasMatch(gtin)) {
    return false;
  }
  int sum = 0;
  for (int i = gtin.length - 2, w = 3; i >= 0; i--, w = 4 - w) {
    sum += (gtin.codeUnitAt(i) - 0x30) * w;
  }
  return (10 - sum % 10) % 10 == gtin.codeUnitAt(gtin.length - 1) - 0x30;
}

/// The icon of a kind of content.
ScannerIconData kindIcon(BarcodeContent content) => switch (content) {
  UrlContent(:final LinkService service)
      when service == LinkService.whatsApp ||
          service == LinkService.telegram ||
          service == LinkService.signal =>
    ZxIcons.msg,
  UrlContent() => ZxIcons.link,
  WifiContent() => ZxIcons.wifi,
  ContactContent() => ZxIcons.user,
  EventContent() => ZxIcons.calendar,
  EmailContent() => ZxIcons.mail,
  PhoneContent() => ZxIcons.phone,
  SmsContent() => ZxIcons.msg,
  GeoContent() => ZxIcons.pin,
  PaymentContent() => ZxIcons.card,
  OtpContent() => ZxIcons.key,
  EsimContent() => ZxIcons.sim,
  CryptoContent() => ZxIcons.coin,
  WifiDppContent() => ZxIcons.device,
  SmartHomeContent() => ZxIcons.home,
  BoardingPassContent() => ZxIcons.plane,
  DriverLicenseContent() => ZxIcons.idcard,
  VinContent() => ZxIcons.car,
  ProductContent(isbn13: null, issn: null) => ZxIcons.box,
  ProductContent() => ZxIcons.book,
  Gs1Content() => ZxIcons.box,
  BinaryContent() => ZxIcons.binary,
  _ => ZxIcons.text,
};
