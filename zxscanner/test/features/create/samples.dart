import 'dart:typed_data';

import 'package:flutter_zxing/content.dart';
import 'package:zxscanner/features/create/create_draft.dart';
import 'package:zxscanner/features/create/create_kinds.dart';

/// A draft of [kind] with [values] over its first values.
CreateDraft draftOf(
  CreateKind kind,
  Map<String, String> values, {
  BarcodeFormat? format,
}) {
  CreateDraft d = CreateDraft.start(kind, now: DateTime(2027, 3, 14, 9));
  for (final MapEntry<String, String> e in values.entries) {
    d = d.withValue(e.key, e.value);
  }
  return format == null ? d : d.withFormat(format);
}

/// A right form of every kind, with the content type its payload reads
/// back as (`null`: the payload is only checked to be built).
final Map<CreateKind, (CreateDraft, Type?)> validSamples =
    <CreateKind, (CreateDraft, Type?)>{
      CreateKind.link: (
        draftOf(CreateKind.link, <String, String>{'url': 'example.com/a'}),
        UrlContent,
      ),
      CreateKind.text: (
        draftOf(CreateKind.text, <String, String>{'text': 'Hello, world'}),
        TextContent,
      ),
      CreateKind.wifi: (
        draftOf(CreateKind.wifi, <String, String>{
          'ssid': 'Studio 5G',
          'password': 'lagoon-guest-24',
        }),
        WifiContent,
      ),
      CreateKind.contact: (
        draftOf(CreateKind.contact, <String, String>{
          'name': 'Lilit Ohanyan',
          'organization': 'Lagoon Studio',
          'phones': '+37491234567',
          'emails': 'lilit@example.com',
        }),
        ContactContent,
      ),
      CreateKind.email: (
        draftOf(CreateKind.email, <String, String>{
          'address': 'lilit@example.com',
          'subject': 'Hi',
        }),
        EmailContent,
      ),
      CreateKind.phone: (
        draftOf(CreateKind.phone, <String, String>{'number': '+374 91 234567'}),
        PhoneContent,
      ),
      CreateKind.sms: (
        draftOf(CreateKind.sms, <String, String>{
          'number': '+37491234567',
          'message': 'Hi!',
        }),
        SmsContent,
      ),
      CreateKind.geo: (
        draftOf(CreateKind.geo, <String, String>{
          'latitude': '40,1792',
          'longitude': '44.4991',
        }),
        GeoContent,
      ),
      CreateKind.event: (
        draftOf(CreateKind.event, <String, String>{
          'summary': 'Launch',
          'start': '2027-03-14 18:30',
          'end': '2027-03-14 20:00',
        }),
        EventContent,
      ),
      CreateKind.sepa: (
        draftOf(CreateKind.sepa, <String, String>{
          'name': 'Radio Lumen e.V.',
          'iban': 'DE89 3704 0044 0532 0130 00',
          'amount': '25.00',
          'message': 'Membership 2027',
        }),
        EpcPaymentContent,
      ),
      CreateKind.swiss: (
        draftOf(CreateKind.swiss, <String, String>{
          'iban': 'CH93 0076 2011 6238 5295 7',
          'name': 'Robert Schneider AG',
          'postalCode': '2501',
          'town': 'Biel',
          'amount': '1949.75',
        }),
        SwissQrBillContent,
      ),
      CreateKind.upi: (
        draftOf(CreateKind.upi, <String, String>{
          'address': 'shop@okbank',
          'name': 'Corner Shop',
          'amount': '120.50',
        }),
        UpiPaymentContent,
      ),
      CreateKind.pix: (
        draftOf(CreateKind.pix, <String, String>{
          'key': 'fulano@example.com',
          'name': 'Fulano de Tal',
          'city': 'Sao Paulo',
          'amount': '10.00',
        }),
        EmvPaymentContent,
      ),
      CreateKind.spayd: (
        draftOf(CreateKind.spayd, <String, String>{
          'iban': 'CZ65 0800 0000 1920 0014 5399',
          'amount': '450.00',
          'variableSymbol': '1234567890',
        }),
        SpaydPaymentContent,
      ),
      CreateKind.gost: (
        draftOf(CreateKind.gost, <String, String>{
          'name': 'ООО «Три кита»',
          'personalAccount': '40702810138250123017',
          'bankName': 'ОАО "БАНК"',
          'bic': '044525225',
          'correspondentAccount': '30101810400000000225',
          'amount': '1500',
        }),
        GostPaymentContent,
      ),
      CreateKind.otp: (
        draftOf(CreateKind.otp, <String, String>{
          'issuer': 'Example',
          'account': 'lilit@example.com',
          'secret': 'JBSWY3DPEHPK3PXP',
        }),
        OtpContent,
      ),
      CreateKind.esim: (
        draftOf(CreateKind.esim, <String, String>{
          'smdpAddress': 'smdp.example.com',
          'matchingId': 'QR-G-5C-1LS-1W1Z9P7',
        }),
        EsimContent,
      ),
      CreateKind.crypto: (
        draftOf(CreateKind.crypto, <String, String>{
          'address': 'bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq',
          'amount': '0.001',
        }),
        CryptoContent,
      ),
      CreateKind.wifiDpp: (
        draftOf(CreateKind.wifiDpp, <String, String>{
          'publicKey': 'MDkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDIgADURzxmttZoIRIPWGoQMV00XHWCAQIhXruVWOz0NjlkIA=',
          'channels': '81/1',
          'macAddress': '5c:cf:7f:12:34:56',
        }),
        WifiDppContent,
      ),
      CreateKind.product: (
        draftOf(CreateKind.product, <String, String>{'number': '400638133393'}),
        null,
      ),
      CreateKind.gs1: (
        draftOf(CreateKind.gs1, <String, String>{
          '01': '09501101530003',
          '17': '271231',
          '10': 'AB-12',
        }),
        null,
      ),
      CreateKind.vin: (
        draftOf(CreateKind.vin, <String, String>{'vin': '1M8GDM9AXKP042788'}),
        null,
      ),
      CreateKind.anyFormat: (
        draftOf(CreateKind.anyFormat, <String, String>{
          'data': 'ABC-123',
        }, format: BarcodeFormat.code128),
        null,
      ),
      CreateKind.file: (
        draftOf(
          CreateKind.file,
          <String, String>{},
        ).withFile('key.bin', Uint8List.fromList(<int>[0, 255, 16, 128])),
        null,
      ),
    };
