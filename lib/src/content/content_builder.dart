import 'dart:convert';

import 'barcode_content.dart';
import 'content_util.dart';
import 'gs1.dart';

// Building payloads: the reverse of content_parser.dart. Every builder
// writes what the parser reads back, so that
// `parseText(content.toPayload()) == content` for values in normal form.

// --- Text, binary ----------------------------------------------------------------

/// [TextContent.toPayload].
String buildText(TextContent c) {
  checkIssues(validateText(c));
  return c.text;
}

/// [TextContent.validate].
List<ContentIssue> validateText(TextContent c) => <ContentIssue>[
  if (c.text.isEmpty)
    const ContentIssue('text', 'Text is empty', kind: ContentIssueKind.empty),
];

/// [BinaryContent.validate].
List<ContentIssue> validateBinary(BinaryContent c) => <ContentIssue>[
  if (c.bytes.isEmpty)
    const ContentIssue('bytes', 'No bytes', kind: ContentIssueKind.empty),
];

// --- Web addresses ---------------------------------------------------------------

/// [url] with `https://` if it has no scheme (`example.com/a`); `null` if
/// it is no address even then (`a@b@c.com`).
Uri? _withScheme(Uri url) => url.hasScheme ? url : Uri.tryParse('https://$url');

/// Why [url] is no web address, or `null` if it is one.
ContentIssue? _webUrlIssue(String field, Uri url) {
  final Uri? u = _withScheme(url);
  if (u == null) {
    return ContentIssue(field, 'Not a web address: $url');
  }
  if (u.scheme != 'http' && u.scheme != 'https') {
    return ContentIssue(
      field,
      'Only http and https addresses are web links',
      kind: ContentIssueKind.unsupported,
    );
  }
  if (u.host.isEmpty) {
    return ContentIssue(field, 'Address has no host');
  }
  return null;
}

/// [UrlContent.toPayload].
String buildUrl(UrlContent c) {
  checkIssues(validateUrl(c));
  final String url = _withScheme(c.url)!.toString();
  final String? title = orNull(c.title);
  if (title == null) {
    return url;
  }
  return 'MEBKM:TITLE:${_escape(title, r'\;:')};'
      'URL:${_escape(url, r'\;')};;';
}

/// [UrlContent.validate].
List<ContentIssue> validateUrl(UrlContent c) => <ContentIssue>[
  ?_webUrlIssue('url', c.url),
];

// --- Wi-Fi -----------------------------------------------------------------------

/// [WifiContent.toPayload].
String buildWifi(WifiContent c) {
  checkIssues(validateWifi(c));
  const String special = r'\;,:"';
  final StringBuffer out = StringBuffer('WIFI:');
  out.write(switch (c.security) {
    WifiSecurity.none => 'T:nopass;',
    WifiSecurity.wep => 'T:WEP;',
    WifiSecurity.wpa3 => 'T:WPA;R:1;',
    _ => 'T:WPA;',
  });
  out.write('S:${_escape(c.ssid, special)};');
  if (c.security != WifiSecurity.none) {
    out.write('P:${_escape(c.password!, special)};');
  }
  if (c.hidden) {
    out.write('H:true;');
  }
  out.write(';');
  return out.toString();
}

/// [WifiContent.validate].
List<ContentIssue> validateWifi(WifiContent c) => <ContentIssue>[
  if (c.ssid.isEmpty)
    const ContentIssue(
      'ssid',
      'Network name is empty',
      kind: ContentIssueKind.empty,
    )
  else if (utf8.encode(c.ssid).length > 32)
    const ContentIssue(
      'ssid',
      'Network name is longer than 32 bytes',
      kind: ContentIssueKind.tooLong,
      limit: 32,
    ),
  if (c.security == WifiSecurity.enterprise)
    const ContentIssue(
      'security',
      'Enterprise (EAP) networks are not supported',
      kind: ContentIssueKind.unsupported,
    )
  else if (c.security == WifiSecurity.unknown)
    const ContentIssue(
      'security',
      'Security type is unknown',
      kind: ContentIssueKind.unsupported,
    )
  else if (c.security != WifiSecurity.none && (c.password ?? '').isEmpty)
    const ContentIssue(
      'password',
      'Password is empty',
      kind: ContentIssueKind.empty,
    ),
];

// --- E-mail, phone, SMS ----------------------------------------------------------

List<String> _addresses(String value) => value
    .split(',')
    .map((String a) => a.trim())
    .where((String a) => a.isNotEmpty)
    .toList();

/// [EmailContent.toPayload].
String buildEmail(EmailContent c) {
  checkIssues(validateEmail(c));
  String encode(String value) => _addresses(
    value,
  ).map((String a) => Uri.encodeComponent(a).replaceAll('%40', '@')).join(',');
  final String to = encode(c.address);
  final String cc = encode(c.cc ?? '');
  final String bcc = encode(c.bcc ?? '');
  final String? subject = orNull(c.subject);
  final String? body = orNull(c.body);
  final List<String> query = <String>[
    if (cc.isNotEmpty) 'cc=$cc',
    if (bcc.isNotEmpty) 'bcc=$bcc',
    if (subject != null) 'subject=${Uri.encodeComponent(subject)}',
    if (body != null) 'body=${Uri.encodeComponent(body)}',
  ];
  return <String>[
    'mailto:$to',
    if (query.isNotEmpty) '?${query.join('&')}',
  ].join();
}

/// [EmailContent.validate].
List<ContentIssue> validateEmail(EmailContent c) {
  final List<String> to = _addresses(c.address);
  final List<String> cc = _addresses(c.cc ?? '');
  final List<String> bcc = _addresses(c.bcc ?? '');
  return <ContentIssue>[
    for (final String a in to)
      if (!emailAddress.hasMatch(a))
        ContentIssue('address', 'Not an e-mail address: $a'),
    for (final String a in cc)
      if (!emailAddress.hasMatch(a))
        ContentIssue('cc', 'Not an e-mail address: $a'),
    for (final String a in bcc)
      if (!emailAddress.hasMatch(a))
        ContentIssue('bcc', 'Not an e-mail address: $a'),
    if (to.isEmpty &&
        cc.isEmpty &&
        bcc.isEmpty &&
        orNull(c.subject) == null &&
        orNull(c.body) == null)
      const ContentIssue(
        'address',
        'Add an address, a subject or a body',
        kind: ContentIssueKind.empty,
      ),
  ];
}

final RegExp _visualSeparators = RegExp(r'[\s\-.()/]');

/// [number] without visual separators: `+1 (212) 555-1234` →
/// `+12125551234`.
String _dialable(String number) =>
    number.trim().replaceAll(_visualSeparators, '');

List<ContentIssue> _validateNumber(
  String field,
  String number, {
  bool call = false,
}) {
  final String n = number.trim();
  if (n.isEmpty) {
    return <ContentIssue>[
      ContentIssue(
        field,
        'Phone number is empty',
        kind: ContentIssueKind.empty,
      ),
    ];
  }
  if (!isPhoneNumber(n, call: call)) {
    return <ContentIssue>[ContentIssue(field, 'Not a phone number: $n')];
  }
  return const <ContentIssue>[];
}

/// [PhoneContent.toPayload].
String buildPhone(PhoneContent c) {
  checkIssues(validatePhone(c));
  final String scheme = switch (c.type) {
    CallType.voice => 'tel',
    CallType.faceTime => 'facetime',
    CallType.faceTimeAudio => 'facetime-audio',
  };
  final String number = c.number.trim();
  // FaceTime also calls Apple accounts by e-mail address.
  final String target = emailAddress.hasMatch(number)
      ? number
      : _dialable(number).replaceAll('#', '%23');
  return '$scheme:$target';
}

/// [PhoneContent.validate].
List<ContentIssue> validatePhone(PhoneContent c) =>
    c.type != CallType.voice && emailAddress.hasMatch(c.number.trim())
    ? const <ContentIssue>[]
    : _validateNumber('number', c.number, call: c.type == CallType.voice);

/// [SmsContent.toPayload].
String buildSms(SmsContent c) {
  checkIssues(validateSms(c));
  final String numbers = c.number
      .split(',')
      .map(_dialable)
      .where((String n) => n.isNotEmpty)
      .join(',');
  final String? message = orNull(c.message?.trim());
  return message == null ? 'SMSTO:$numbers' : 'SMSTO:$numbers:$message';
}

/// [SmsContent.validate].
List<ContentIssue> validateSms(SmsContent c) {
  final List<String> numbers = c.number
      .split(',')
      .where((String n) => n.trim().isNotEmpty)
      .toList();
  if (numbers.isEmpty) {
    return const <ContentIssue>[
      ContentIssue(
        'number',
        'Phone number is empty',
        kind: ContentIssueKind.empty,
      ),
    ];
  }
  return <ContentIssue>[
    for (final String n in numbers) ..._validateNumber('number', n),
  ];
}

// --- Geo -------------------------------------------------------------------------

/// [v] as a decimal number, the same on native and web: never in
/// exponent form (`1e-7`), whole numbers without `.0`.
String _decimal(double v) {
  String s = v.toString();
  if (s.contains('e')) {
    s = v.toStringAsFixed(12);
  }
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'\.?0+$'), '');
  }
  return s == '-0' ? '0' : s;
}

/// [GeoContent.toPayload].
String buildGeo(GeoContent c) {
  checkIssues(validateGeo(c));
  final double? altitude = c.altitude;
  final String? query = orNull(c.query);
  return 'geo:${_decimal(c.latitude)},${_decimal(c.longitude)}'
      '${altitude == null ? '' : ',${_decimal(altitude)}'}'
      '${query == null ? '' : '?q=${Uri.encodeQueryComponent(query)}'}';
}

/// [GeoContent.validate].
List<ContentIssue> validateGeo(GeoContent c) => <ContentIssue>[
  if (!c.latitude.isFinite || c.latitude.abs() > 90)
    const ContentIssue(
      'latitude',
      'Latitude must be between -90 and 90',
      kind: ContentIssueKind.outOfRange,
    ),
  if (!c.longitude.isFinite || c.longitude.abs() > 180)
    const ContentIssue(
      'longitude',
      'Longitude must be between -180 and 180',
      kind: ContentIssueKind.outOfRange,
    ),
  if (c.altitude case final double a when !a.isFinite)
    const ContentIssue('altitude', 'Altitude must be a number'),
];

// --- Contacts --------------------------------------------------------------------

/// [ContactContent.toPayload].
String buildContact(ContactContent c, ContactFormat format) {
  checkIssues(validateContact(c));
  return switch (format) {
    ContactFormat.vCard => _vCard(c),
    ContactFormat.meCard => _meCard(c),
  };
}

/// [ContactContent.validate].
List<ContentIssue> validateContact(ContactContent c) {
  final bool empty =
      orNull(c.name?.trim()) == null &&
      orNull(c.givenName?.trim()) == null &&
      orNull(c.familyName?.trim()) == null &&
      orNull(c.organization?.trim()) == null &&
      orNull(c.title?.trim()) == null &&
      orNull(c.note?.trim()) == null &&
      c.birthDate == null &&
      _notEmpty(c.phones).isEmpty &&
      _notEmpty(c.emails).isEmpty &&
      c.urls.isEmpty &&
      _notEmpty(c.addresses).isEmpty;
  return <ContentIssue>[
    if (empty)
      const ContentIssue(
        'name',
        'Add a name, a phone, an e-mail or more',
        kind: ContentIssueKind.empty,
      ),
    for (final String e in _notEmpty(c.emails))
      if (!emailAddress.hasMatch(e))
        ContentIssue('emails', 'Not an e-mail address: $e'),
    for (final Uri url in c.urls) ?_webUrlIssue('urls', url),
    if (c.birthDate case final DateTime b when b.year < 1 || b.year > 9999)
      const ContentIssue(
        'birthDate',
        'Year must be between 1 and 9999',
        kind: ContentIssueKind.outOfRange,
      ),
  ];
}

List<String> _notEmpty(List<String> values) => <String>[
  for (final String v in values)
    if (v.trim().isNotEmpty) v.trim(),
];

/// [name] split at its last space into (family, given).
(String, String) _splitName(String name) {
  final int space = name.lastIndexOf(' ');
  return space < 0
      ? (name, '')
      : (name.substring(space + 1), name.substring(0, space).trim());
}

/// The (family, given) names of [c]: its own, or else its [name] split.
(String, String)? _structuredName(ContactContent c) {
  final String? given = orNull(c.givenName?.trim());
  final String? family = orNull(c.familyName?.trim());
  if (given != null || family != null) {
    return (family ?? '', given ?? '');
  }
  return switch (orNull(c.name?.trim())) {
    final String name => _splitName(name),
    null => null,
  };
}

String _vCard(ContactContent c) {
  String text(String value) => _escapeText(value.trim());
  final (String family, String given) = _structuredName(c) ?? ('', '');
  final String? name =
      orNull(c.name?.trim()) ??
      orNull(
        <String>[given, family].where((String s) => s.isNotEmpty).join(' '),
      );
  final DateTime? birthDate = c.birthDate;
  return <String>[
    'BEGIN:VCARD',
    'VERSION:3.0',
    'N:${text(family)};${text(given)};;;',
    'FN:${name == null ? '' : text(name)}',
    if (orNull(c.organization?.trim()) case final String org)
      'ORG:${text(org)}',
    if (orNull(c.title?.trim()) case final String title) 'TITLE:${text(title)}',
    for (final String phone in _notEmpty(c.phones)) 'TEL:${text(phone)}',
    for (final String email in _notEmpty(c.emails)) 'EMAIL:${text(email)}',
    for (final Uri url in c.urls) 'URL:${_withScheme(url)!}',
    for (final String address in _notEmpty(c.addresses))
      'ADR:;;${text(address)};;;;',
    if (orNull(c.note?.trim()) case final String note) 'NOTE:${text(note)}',
    if (birthDate != null)
      'BDAY:${_year(birthDate)}-${_two(birthDate.month)}-${_two(birthDate.day)}',
    'END:VCARD',
  ].join('\n');
}

String _meCard(ContactContent c) {
  const String special = r'\;:,';
  String field(String key, String value) => '$key:${_escape(value, special)};';
  final StringBuffer out = StringBuffer('MECARD:');
  if (_structuredName(c) case (final String family, final String given)) {
    // The comma divides the name into family and given; given names keep
    // it even when one half is empty, a name split from [name] does not.
    final bool divided =
        given.isNotEmpty ||
        orNull(c.familyName?.trim()) != null ||
        orNull(c.givenName?.trim()) != null;
    out.write(
      'N:${_escape(family, special)}'
      '${divided ? ',${_escape(given, special)}' : ''};',
    );
  }
  if (orNull(c.organization?.trim()) case final String org) {
    out.write(field('ORG', org));
  }
  if (orNull(c.title?.trim()) case final String title) {
    out.write(field('TITLE', title));
  }
  for (final String phone in _notEmpty(c.phones)) {
    out.write(field('TEL', phone));
  }
  for (final String email in _notEmpty(c.emails)) {
    out.write(field('EMAIL', email));
  }
  for (final Uri url in c.urls) {
    // Readers split a field at its first colon only: the URL keeps its own.
    out.write('URL:${_escape(_withScheme(url)!.toString(), r'\;')};');
  }
  for (final String address in _notEmpty(c.addresses)) {
    out.write(field('ADR', address));
  }
  if (orNull(c.note?.trim()) case final String note) {
    out.write(field('NOTE', note.replaceAll('\r\n', '\n')));
  }
  if (c.birthDate case final DateTime b) {
    out.write('BDAY:${_year(b)}${_two(b.month)}${_two(b.day)};');
  }
  out.write(';');
  return out.toString();
}

// --- Events ----------------------------------------------------------------------

/// [EventContent.toPayload].
String buildEvent(EventContent c) {
  checkIssues(validateEvent(c));
  String text(String value) => _escapeText(value.trim());
  String time(String property, DateTime t) => c.allDay
      ? '$property;VALUE=DATE:${_date(t)}'
      : '$property:${_date(t)}T${_two(t.hour)}${_two(t.minute)}'
            '${_two(t.second)}${t.isUtc ? 'Z' : ''}';
  final DateTime? end = c.end;
  return <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'BEGIN:VEVENT',
    if (c.summary.trim().isNotEmpty) 'SUMMARY:${text(c.summary)}',
    time('DTSTART', c.start),
    if (end != null) time('DTEND', end),
    if (orNull(c.location?.trim()) case final String location)
      'LOCATION:${text(location)}',
    if (orNull(c.description?.trim()) case final String description)
      'DESCRIPTION:${text(description)}',
    'END:VEVENT',
    'END:VCALENDAR',
  ].join('\n');
}

/// [EventContent.validate].
List<ContentIssue> validateEvent(EventContent c) {
  final DateTime? end = c.end;
  bool outOfRange(DateTime t) => t.year < 0 || t.year > 9999;
  return <ContentIssue>[
    if (outOfRange(c.start))
      const ContentIssue(
        'start',
        'Year must be between 0 and 9999',
        kind: ContentIssueKind.outOfRange,
      ),
    if (end != null && outOfRange(end))
      const ContentIssue(
        'end',
        'Year must be between 0 and 9999',
        kind: ContentIssueKind.outOfRange,
      )
    else if (end != null && end.isBefore(c.start))
      const ContentIssue(
        'end',
        'Event ends before it starts',
        kind: ContentIssueKind.conflict,
      ),
  ];
}

String _date(DateTime t) => '${_year(t)}${_two(t.month)}${_two(t.day)}';

// --- GS1 -------------------------------------------------------------------------

/// [Gs1Content.toPayload].
String buildGs1(Gs1Content c) {
  checkIssues(validateGs1(c));
  return c.elements.entries
      .map((MapEntry<String, String> e) => '(${e.key})${e.value}')
      .join();
}

/// [Gs1Content.validate].
List<ContentIssue> validateGs1(Gs1Content c) => <ContentIssue>[
  if (c.elements.isEmpty)
    const ContentIssue('elements', 'No elements', kind: ContentIssueKind.empty),
  for (final MapEntry<String, String> e in c.elements.entries)
    ?gs1ElementIssue('elements', e.key, e.value),
];

// --- Links -----------------------------------------------------------------------

/// The `uri` of a kind whose payload is itself a link: the payload, or
/// `null` if the value has problems.
Uri? payloadUri(BarcodeContent c) =>
    c.validate().isEmpty ? Uri.tryParse(c.toPayload()) : null;

/// [UrlContent.uri].
Uri? urlUri(UrlContent c) => validateUrl(c).isEmpty ? _withScheme(c.url) : null;

/// [SmsContent.uri].
Uri? smsUri(SmsContent c) {
  if (validateSms(c).isNotEmpty) {
    return null;
  }
  final String numbers = c.number
      .split(',')
      .map(_dialable)
      .where((String n) => n.isNotEmpty)
      .join(',');
  final String? message = orNull(c.message?.trim());
  return Uri.tryParse(
    message == null
        ? 'sms:$numbers'
        : 'sms:$numbers?body=${Uri.encodeComponent(message)}',
  );
}

// --- Shared helpers --------------------------------------------------------------

String _two(int v) => v.toString().padLeft(2, '0');

String _year(DateTime t) => t.year.toString().padLeft(4, '0');

/// Puts a backslash before each of the [special] characters in [value]
/// (MECARD, MEBKM and WIFI fields).
String _escape(String value, String special) {
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < value.length; i++) {
    final String c = value[i];
    if (special.contains(c)) {
      out.write(r'\');
    }
    out.write(c);
  }
  return out.toString();
}

/// A vCard or iCalendar text value: `\`, `;` and `,` escaped, line breaks
/// as `\n` (RFC 6350 3.4, RFC 5545 3.3.11).
String _escapeText(String value) => _escape(
  value.replaceAll('\r\n', '\n').replaceAll('\r', '\n'),
  r'\;,',
).replaceAll('\n', r'\n');
