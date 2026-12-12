import 'dart:typed_data';

import 'package:flutter/widgets.dart' show Characters, StringCharacters;
import 'package:flutter_zxing/content.dart';

import 'code_details.dart';
import 'db/database.dart';
import 'history.dart';

/// The History entry of a code read from [origin], or `null` for a code
/// History must not keep (D-04): a driver's licence. A one-time password is
/// kept without its secret: only who it is for, and no picture, which
/// would hold the secret.
///
/// [picture] is the code as scanned (`pictureOf`), when pictures are kept.
/// What the engine told of the code, such as its version, is kept too
/// (`codeDetailsOf`).
NewCode? scannedCode(
  Barcode barcode,
  CodeOrigin origin, {
  String? folderId,
  String? sourceDetail,
  Uint8List? picture,
}) {
  final BarcodeContent content = barcode.content;
  if (content is DriverLicenseContent) {
    return null;
  }
  final bool secret = content is OtpContent;
  return NewCode(
    origin: origin,
    format: barcode.format.name,
    payload: secret ? '' : barcode.text,
    bytes: content is BinaryContent ? barcode.bytes : null,
    kind: contentKind(content),
    title: codeTitle(barcode),
    folderId: folderId,
    sourceDetail: sourceDetail,
    picture: secret ? null : picture,
    details: codeDetailsOf(barcode),
  );
}

/// The kind History files [content] under: `url`, `wifi`, `product`…
String contentKind(BarcodeContent content) => switch (content) {
  UrlContent() => 'url',
  WifiContent() => 'wifi',
  ContactContent() => 'contact',
  EventContent() => 'event',
  EmailContent() => 'email',
  PhoneContent() => 'phone',
  SmsContent() => 'sms',
  GeoContent() => 'geo',
  PaymentContent() => 'payment',
  OtpContent() => 'otp',
  EsimContent() => 'esim',
  CryptoContent() => 'crypto',
  WifiDppContent() => 'wifiDpp',
  SmartHomeContent() => 'smartHome',
  BoardingPassContent() => 'boardingPass',
  DriverLicenseContent() => 'driverLicense',
  VinContent() => 'vin',
  ProductContent() => 'product',
  Gs1Content() => 'gs1',
  BinaryContent() => 'binary',
  _ => 'text',
};

/// The line a list shows for [barcode], as the scanner labels codes: a
/// link's host, a network, a person; who a one-time password is for;
/// otherwise the first line of the text. At most 120 characters.
String codeTitle(Barcode barcode) =>
    contentTitle(barcode.content, barcode.text);

/// [codeTitle] of [content], read from [raw].
String contentTitle(BarcodeContent content, String raw) {
  final String text = switch (content) {
    UrlContent(:final Uri url) when url.host.isNotEmpty => linkTitle(url),
    WifiContent(:final String ssid) => ssid,
    ContactContent(:final String? name) when name != null => name,
    OtpContent(:final String? issuer, :final String account) =>
      issuer ?? account,
    _ => raw.trim().split('\n').first.trim(),
  };
  final Characters chars = text.characters;
  return chars.length > 120 ? '${chars.take(119)}…' : text;
}

/// The line a list shows for the link [url]: its host, and for a link to a
/// known service (Telegram, Instagram, WhatsApp…) the user name, number or
/// id after it, "t.me/username", so that two links to one service differ.
String linkTitle(Uri url) {
  final String host = url.host.replaceFirst(RegExp(r'^www\.'), '');
  final LinkService? service = UrlContent(url).service;
  final String rest = switch (service) {
    null ||
    LinkService.googleReview ||
    LinkService(input: LinkServiceInput.query) => '',
    LinkService.googlePlay => url.queryParameters['id'] ?? '',
    LinkService.signal when url.fragment.isNotEmpty => '#${url.fragment}',
    _ => url.path.replaceFirst(RegExp(r'^/+'), ''),
  }.replaceFirst(RegExp(r'/+$'), '');
  if (rest.isEmpty) {
    return host;
  }
  String shown;
  try {
    shown = Uri.decodeComponent(rest);
  } on ArgumentError {
    shown = rest;
  }
  return '$host/$shown';
}

/// The line a list shows for [row]: its title, or for a link to a service
/// kept while History named it by the host alone ("t.me"), the host with the
/// user name ([linkTitle]).
String rowTitle(CodeRow row) {
  final String title = row.title;
  if (row.kind != 'url' || title.isEmpty) {
    return title;
  }
  final Uri? url = Uri.tryParse(row.payload.trim());
  if (url == null || url.host.isEmpty) {
    return title;
  }
  final String host = url.host.replaceFirst(RegExp(r'^www\.'), '');
  return title == host ? contentTitle(UrlContent(url), row.payload) : title;
}
