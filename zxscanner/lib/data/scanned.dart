import 'dart:typed_data';

import 'package:flutter/widgets.dart' show Characters, StringCharacters;
import 'package:flutter_zxing/content.dart';

import 'code_details.dart';
import 'db/tables.dart';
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
    UrlContent(:final Uri url) when url.host.isNotEmpty =>
      url.host.replaceFirst(RegExp(r'^www\.'), ''),
    WifiContent(:final String ssid) => ssid,
    ContactContent(:final String? name) when name != null => name,
    OtpContent(:final String? issuer, :final String account) =>
      issuer ?? account,
    _ => raw.trim().split('\n').first.trim(),
  };
  final Characters chars = text.characters;
  return chars.length > 120 ? '${chars.take(119)}…' : text;
}
