import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/content.dart';

import 'create_draft.dart';
import 'create_fields.dart';
import 'create_kinds.dart';
import 'phone_input.dart';

/// The form a copy of a code read with [barcode] starts with ("Edit a
/// copy" on its result page): the Create kind of its content ([content],
/// else the barcode's own), the values of its fields and its format, when
/// the kind offers it.
///
/// Content no kind makes (a boarding pass, a smart home code, a payment of
/// another scheme) is its text as read; binary data is a file. `null` for
/// what is not copied: a one-time password, whose secret History does not
/// keep, a driver's license, never kept, and nothing at all.
CreateDraft? draftOfScan(
  Barcode barcode, {
  BarcodeContent? content,
  DateTime? now,
}) {
  final DateTime at = now ?? DateTime.now();
  CreateDraft make(CreateKind kind, Map<String, String?> values) {
    CreateDraft draft = CreateDraft.start(kind, now: at);
    for (final MapEntry<String, String?> e in values.entries) {
      if (e.value case final String v) {
        draft = draft.withValue(e.key, v);
      }
    }
    return kind.formats.contains(barcode.format)
        ? draft.withFormat(barcode.format)
        : draft;
  }

  String? amount(String? a) => a == null || a.isEmpty ? null : a;

  switch (content ?? barcode.content) {
    case OtpContent() || DriverLicenseContent():
      return null;
    case final UrlContent url:
      return make(CreateKind.link, _linkValues(url));
    case final WifiContent wifi:
      final String? security = switch (wifi.security) {
        WifiSecurity.none => 'none',
        WifiSecurity.wep => 'wep',
        // Create's "WPA2 / WPA3" writes T:WPA, which WPA3 devices join.
        WifiSecurity.wpa || WifiSecurity.wpa3 => 'wpa',
        // Enterprise networks need fields Create has not: kept as read.
        _ => null,
      };
      if (security == null) {
        return _asRead(barcode, make);
      }
      return make(CreateKind.wifi, <String, String?>{
        'ssid': wifi.ssid,
        'password': security == 'none' ? null : wifi.password,
        'security': security,
        'hidden': '${wifi.hidden}',
      });
    case final ContactContent c:
      final String? name =
          c.name ??
          switch (<String>[?c.givenName, ?c.familyName].join(' ')) {
            '' => null,
            final String n => n,
          };
      return make(CreateKind.contact, <String, String?>{
        'name': name,
        'organization': c.organization,
        'title': c.title,
        ...?switch (c.phones.firstOrNull) {
          final String n => _phoneValues('phones', n),
          null => null,
        },
        'emails': c.emails.firstOrNull,
        'urls': c.urls.firstOrNull?.toString(),
        'addresses': c.addresses.firstOrNull,
        'note': c.note,
        'cardFormat':
            barcode.text.trimLeft().toUpperCase().startsWith('MECARD:')
            ? 'mecard'
            : 'vcard',
      });
    case final EmailContent e:
      return make(CreateKind.email, <String, String?>{
        'address': e.address,
        'subject': e.subject,
        'body': e.body,
      });
    case final PhoneContent p:
      return make(CreateKind.phone, <String, String?>{
        ..._phoneValues('number', p.number),
        'type': p.type.name,
      });
    case final SmsContent s:
      return make(CreateKind.sms, <String, String?>{
        ..._phoneValues('number', s.number),
        'message': s.message,
      });
    case final GeoContent g:
      return make(CreateKind.geo, <String, String?>{
        'latitude': '${g.latitude}',
        'longitude': '${g.longitude}',
        'query': g.query,
      });
    case final EventContent e:
      String time(DateTime t) => e.allDay ? formatDay(t) : formatDateTime(t);
      return make(CreateKind.event, <String, String?>{
        'summary': e.summary,
        'allDay': '${e.allDay}',
        'start': time(e.start),
        'end': e.end == null ? '' : time(e.end!),
        'location': e.location,
        'description': e.description,
      });
    case final EpcPaymentContent p:
      return make(CreateKind.sepa, <String, String?>{
        'name': p.name,
        'iban': p.iban,
        'bic': p.bic,
        'amount': amount(p.amount),
        'creditorReference': p.creditorReference,
        'message': p.message,
      });
    case final SwissQrBillContent p:
      return make(CreateKind.swiss, <String, String?>{
        'iban': p.iban,
        'name': p.creditor.name,
        'street': p.creditor.street,
        'buildingNumber': p.creditor.buildingNumber,
        'postalCode': p.creditor.postalCode,
        'town': p.creditor.town,
        'country': p.creditor.country,
        'amount': amount(p.amount),
        'currency': p.currency,
        'creditorReference': p.creditorReference,
        'message': p.message,
      });
    case final UpiPaymentContent p:
      return make(CreateKind.upi, <String, String?>{
        'address': p.address,
        'name': p.name,
        'amount': amount(p.amount),
        'note': p.note,
      });
    case final EmvPaymentContent p when p.pixKey != null:
      return make(CreateKind.pix, <String, String?>{
        'key': p.pixKey,
        'name': p.merchantName,
        'city': p.merchantCity,
        'amount': amount(p.amount),
        'description': _pixDescription(p),
      });
    case final SpaydPaymentContent p:
      return make(CreateKind.spayd, <String, String?>{
        'iban': p.iban,
        'recipientName': p.recipientName,
        'amount': amount(p.amount),
        'variableSymbol': p.variableSymbol,
        'message': p.message,
      });
    case final GostPaymentContent p:
      return make(CreateKind.gost, <String, String?>{
        'name': p.name,
        'personalAccount': p.personalAccount,
        'bankName': p.bankName,
        'bic': p.bic,
        'correspondentAccount': p.correspondentAccount,
        'payeeInn': p.payeeInn,
        'kpp': p.kpp,
        'amount': amount(p.amount),
        'purpose': p.purpose,
      });
    case final EsimContent e:
      return make(CreateKind.esim, <String, String?>{
        'smdpAddress': e.smdpAddress,
        'matchingId': e.matchingId,
        'confirmationCodeRequired': '${e.confirmationCodeRequired}',
      });
    case final CryptoContent c:
      return make(CreateKind.crypto, <String, String?>{
        'currency': c.currency.name,
        'address': c.address,
        'amount': amount(c.amount),
        'label': c.label,
        'message': c.message,
      });
    case final WifiDppContent d:
      return make(CreateKind.wifiDpp, <String, String?>{
        'publicKey': d.publicKey,
        'channels': d.channels,
        'macAddress': d.macAddress,
        'information': d.information,
      });
    case final ProductContent p:
      // A number of a format Product does not draw (ITF-14, DataBar) goes
      // in its own format as data.
      if (!CreateKind.product.formats.contains(barcode.format) &&
          p.number.length != 12 &&
          p.number.length != 13) {
        return _asRead(barcode, make);
      }
      return make(CreateKind.product, <String, String?>{'number': p.number});
    case final Gs1Content g:
      final Map<String, String> elements = g.elements;
      if (elements['01'] == null) {
        return _asRead(barcode, make);
      }
      return make(CreateKind.gs1, <String, String?>{
        for (final String ai in const <String>['01', '17', '10', '21'])
          ai: elements[ai],
      });
    case final VinContent v:
      return make(CreateKind.vin, <String, String?>{'vin': v.vin});
    case final BinaryContent b:
      if (b.bytes.isEmpty) {
        return null;
      }
      return make(
        CreateKind.file,
        const <String, String?>{},
      ).withFile('code.bin', Uint8List.fromList(b.bytes));
    default:
      return _asRead(barcode, make);
  }
}

/// The phone field [id] for [number]: its country and its digits grouped
/// when the number has its calling code, else the number as read with no
/// country.
Map<String, String?> _phoneValues(String id, String number) {
  final (String text, String country) = phoneFieldOf(number);
  return <String, String?>{id: text, phoneCountryKey(id): country};
}

/// The text as read: Text in a format that holds any text, else the same
/// format as data; `null` for an empty text.
CreateDraft? _asRead(
  Barcode barcode,
  CreateDraft Function(CreateKind kind, Map<String, String?> values) make,
) {
  final String text = barcode.text;
  if (text.trim().isEmpty) {
    return null;
  }
  if (!anyTextFormats.contains(barcode.format) &&
      writableFormats.contains(barcode.format)) {
    return make(CreateKind.anyFormat, <String, String?>{'data': text});
  }
  return make(CreateKind.text, <String, String?>{'text': text});
}

/// The fields of a link: the service and what it opens, when the link is
/// one Create makes for it, else the address.
Map<String, String?> _linkValues(UrlContent url) {
  final String address = url.url.toString();
  final LinkService? service = url.service;
  if (service == null) {
    return <String, String?>{'linkTo': 'website', 'url': address};
  }
  final String? message = service == LinkService.whatsApp
      ? url.url.queryParameters['text']
      : null;
  return <String, String?>{
    'linkTo': 'service',
    'service': service.name,
    // A whole address of the service is taken as it is.
    'value': _serviceValue(service, url.url, message) ?? address,
    'message': message,
  };
}

/// What Create asks of [service] (a number, a user name, an id, a place)
/// that makes [url] again; `null` when no part of it does.
String? _serviceValue(LinkService service, Uri url, String? message) {
  final List<String> segments = url.pathSegments
      .where((String s) => s.isNotEmpty)
      .toList();
  final List<String> candidates = <String>[
    if (segments.isNotEmpty) segments.last,
    if (segments.isNotEmpty) segments.join('/'),
    for (final String key in const <String>['q', 'query', 'text', 'id'])
      ?url.queryParameters[key],
    ?url.queryParameters['placeid'],
    if (url.fragment.startsWith('p/')) url.fragment.substring(2),
  ];
  final String wanted = url.toString();
  for (final String raw in candidates) {
    final String value = raw.startsWith('@') ? raw.substring(1) : raw;
    if (value.isEmpty) {
      continue;
    }
    try {
      final String made = service.link(value, message: message).url.toString();
      if (made == wanted) {
        return value;
      }
    } on ArgumentError {
      continue;
    }
  }
  return null;
}

/// The description of a PIX payment (`26`/`02` of its merchant account).
String? _pixDescription(EmvPaymentContent p) {
  for (int id = 26; id <= 51; id++) {
    final Map<String, String> t = p.template('$id');
    if ((t['00'] ?? '').toUpperCase() == 'BR.GOV.BCB.PIX') {
      return t['02'];
    }
  }
  return null;
}
