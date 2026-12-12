import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/content.dart';

import '../../data/scanned.dart';
import 'create_fields.dart';
import 'create_kinds.dart';
import 'phone_input.dart';

/// What is wrong with a field. Problems of the library carry its
/// [ContentIssueKind]; the form's own checks add [number] and [date].
enum ProblemKind {
  empty,
  tooLong,
  invalid,
  checksum,
  outOfRange,
  conflict,
  unsupported,

  /// Not a number.
  number,

  /// Not a date and time as the form writes them.
  date,

  /// The chosen format cannot hold the value: the writer's own words.
  format,
}

/// A problem with a field: its kind for a translated message, and the
/// library's English words for the rest.
@immutable
final class FieldProblem {
  const FieldProblem(this.kind, [this.message = '', this.limit]);

  factory FieldProblem.of(ContentIssue issue) => FieldProblem(
    switch (issue.kind) {
      ContentIssueKind.empty => ProblemKind.empty,
      ContentIssueKind.tooLong => ProblemKind.tooLong,
      ContentIssueKind.checksum => ProblemKind.checksum,
      ContentIssueKind.outOfRange => ProblemKind.outOfRange,
      ContentIssueKind.conflict => ProblemKind.conflict,
      ContentIssueKind.unsupported => ProblemKind.unsupported,
      _ => ProblemKind.invalid,
    },
    issue.message,
    issue.limit,
  );

  final ProblemKind kind;
  final String message;
  final int? limit;

  @override
  bool operator ==(Object other) =>
      other is FieldProblem &&
      other.kind == kind &&
      other.message == message &&
      other.limit == limit;

  @override
  int get hashCode => Object.hash(kind, message, limit);

  @override
  String toString() => '${kind.name}: $message';
}

/// The key of problems that belong to no one field.
const String generalField = '';

/// A code being made: its kind, the values of its fields and its format.
@immutable
final class CreateDraft {
  const CreateDraft({
    required this.kind,
    required this.values,
    required this.format,
    this.bytes,
    this.fileName,
  });

  /// A new form of [kind].
  factory CreateDraft.start(CreateKind kind, {DateTime? now}) => CreateDraft(
    kind: kind,
    values: initialValues(kind, now ?? DateTime.now()),
    format: kind.formats.first,
  );

  final CreateKind kind;
  final Map<String, String> values;
  final BarcodeFormat format;

  /// The picked file of [CreateKind.file].
  final Uint8List? bytes;
  final String? fileName;

  String value(String id) => values[id] ?? '';

  CreateDraft withValue(String id, String value) => CreateDraft(
    kind: kind,
    values: <String, String>{...values, id: value},
    format: format,
    bytes: bytes,
    fileName: fileName,
  );

  CreateDraft withFormat(BarcodeFormat format) => CreateDraft(
    kind: kind,
    values: values,
    format: format,
    bytes: bytes,
    fileName: fileName,
  );

  CreateDraft withFile(String name, Uint8List bytes) => CreateDraft(
    kind: kind,
    values: values,
    format: format,
    bytes: bytes,
    fileName: name,
  );
}

/// A draft built: what to encode, or the problems that keep it from it.
@immutable
final class DraftBuild {
  const DraftBuild({
    required this.problems,
    this.payload,
    this.bytes,
    this.content,
    this.gs1 = false,
    this.errorCorrection,
  });

  /// The text to encode; `null` while there are problems or for bytes.
  final String? payload;

  /// The bytes to encode, for a file.
  final Uint8List? bytes;

  /// The content the payload was built from, when it has a kind.
  final BarcodeContent? content;

  /// Problems by field id; [generalField] for the whole form.
  final Map<String, FieldProblem> problems;

  /// Encode as GS1.
  final bool gs1;

  /// The error correction the kind asks for ([fixedErrorCorrection]).
  final ErrorCorrection? errorCorrection;

  bool get ok => problems.isEmpty && (payload != null || bytes != null);
}

/// The error correction a standard fixes for codes of [kind]: EPC (SEPA)
/// and the Swiss QR-bill want M. `null` for the others, which take the
/// level of their design.
ErrorCorrection? fixedErrorCorrection(CreateKind? kind) =>
    kind == CreateKind.sepa || kind == CreateKind.swiss
    ? ErrorCorrection.medium
    : null;

/// Builds [draft]: the library's content and its checks for every kind,
/// the form's own checks for the rest.
DraftBuild buildDraft(CreateDraft draft) {
  final _Builder b = _Builder(draft);
  final BarcodeContent? content = b.content();
  if (content != null) {
    b.issues(content.validate());
  }
  final String? raw = b.problems.isEmpty ? b.raw : null;
  String? payload;
  if (b.problems.isEmpty && draft.kind != CreateKind.file) {
    payload = raw ?? content?.toPayload();
    if (content is ContactContent && draft.value('cardFormat') == 'mecard') {
      payload = content.toPayload(format: ContactFormat.meCard);
    }
  }
  return DraftBuild(
    problems: Map<String, FieldProblem>.unmodifiable(b.problems),
    payload: payload,
    bytes: b.problems.isEmpty ? draft.bytes : null,
    content: b.problems.isEmpty ? content : null,
    gs1: draft.kind == CreateKind.gs1,
    errorCorrection: fixedErrorCorrection(draft.kind),
  );
}

class _Builder {
  _Builder(this.draft);

  final CreateDraft draft;
  final Map<String, FieldProblem> problems = <String, FieldProblem>{};

  /// A payload the form builds itself, for kinds the library only parses.
  String? raw;

  bool _shown(String id) =>
      fieldsOf(draft.kind)
          .where((FieldSpec f) => f.id == id)
          .firstOrNull
          ?.visible(draft.values) ??
      true;

  /// The trimmed value of a shown field; `null` when empty or hidden.
  String? opt(String id) {
    if (!_shown(id)) {
      return null;
    }
    final String v = draft.value(id).trim();
    return v.isEmpty ? null : v;
  }

  /// The value of a field that must not be empty.
  String req(String id) {
    final String? v = opt(id);
    if (v == null) {
      problems.putIfAbsent(id, () => const FieldProblem(ProblemKind.empty));
      return '';
    }
    return v;
  }

  double? decimal(String id, {bool required = true}) {
    final String? v = required ? req(id) : opt(id);
    if (v == null || v.isEmpty) {
      return null;
    }
    final double? d = double.tryParse(v.replaceAll(',', '.'));
    if (d == null) {
      problems[id] = const FieldProblem(ProblemKind.number);
    }
    return d;
  }

  int integer(String id, int fallback) {
    final String? v = opt(id);
    if (v == null) {
      return fallback;
    }
    final int? n = int.tryParse(v);
    if (n == null) {
      problems[id] = const FieldProblem(ProblemKind.number);
      return fallback;
    }
    return n;
  }

  DateTime? date(String id, {bool required = true, bool dayOnly = false}) {
    final String? v = required ? req(id) : opt(id);
    if (v == null || v.isEmpty) {
      return null;
    }
    final DateTime? t = parseFormDateTime(v);
    if (t == null) {
      problems[id] = const FieldProblem(ProblemKind.date);
      return null;
    }
    return dayOnly ? DateTime(t.year, t.month, t.day) : t;
  }

  /// The phone number of a shown field as a code holds it: E.164 when it
  /// reads as a number of its country; `null` when empty or hidden.
  String? phone(String id) {
    final String? v = opt(id);
    if (v == null) {
      return null;
    }
    return phoneE164(v, phoneCountry(draft.value(phoneCountryKey(id))));
  }

  /// An amount as the payment strings want it: a dot for the decimals.
  String? amount(String id) => opt(id)?.replaceAll(',', '.');

  /// Puts the library's [found] problems on their fields; the first
  /// problem of a field wins.
  void issues(List<ContentIssue> found) {
    for (final ContentIssue issue in found) {
      final String id = _fieldOf(issue);
      problems.putIfAbsent(id, () => FieldProblem.of(issue));
    }
  }

  String _fieldOf(ContentIssue issue) {
    final Set<String> ids = <String>{
      for (final FieldSpec f in fieldsOf(draft.kind))
        if (f.visible(draft.values)) f.id,
    };
    if (ids.contains(issue.field)) {
      return issue.field;
    }
    // A Swiss address says which of its parts is wrong in its message.
    if (issue.field == 'creditor') {
      for (final (String prefix, String id) in const <(String, String)>[
        ('Name', 'name'),
        ('Street', 'street'),
        ('Building', 'buildingNumber'),
        ('Postal', 'postalCode'),
        ('Town', 'town'),
        ('Country', 'country'),
      ]) {
        if (issue.message.startsWith(prefix)) {
          return id;
        }
      }
    }
    // A GS1 element names its Application Identifier: "(17) must be…".
    if (issue.field == 'elements') {
      final RegExpMatch? ai = RegExp(r'\((\d{2,4})\)')
          .firstMatch(issue.message);
      if (ai != null && ids.contains(ai[1])) {
        return ai[1]!;
      }
    }
    return generalField;
  }

  BarcodeContent? content() {
    final CreateDraft d = draft;
    switch (d.kind) {
      case CreateKind.link:
        if (d.value('linkTo') == 'service') {
          final LinkService service = serviceOf(d.values);
          final String value = req('value');
          final String? message = opt('message');
          if (value.isEmpty) {
            return null;
          }
          try {
            return service.link(value, message: message);
          } on ArgumentError catch (e) {
            problems['value'] = FieldProblem(
              ProblemKind.invalid,
              '${e.message}',
            );
            return null;
          }
        }
        final String url = req('url');
        if (url.isEmpty) {
          return null;
        }
        final Uri? uri = Uri.tryParse(url);
        if (uri == null) {
          problems['url'] = const FieldProblem(ProblemKind.invalid);
          return null;
        }
        return UrlContent(uri);
      case CreateKind.text:
        final String text = d.value('text');
        if (text.trim().isEmpty) {
          problems['text'] = const FieldProblem(ProblemKind.empty);
          return null;
        }
        return TextContent(text);
      case CreateKind.wifi:
        final String security = d.value('security');
        return WifiContent(
          ssid: d.value('ssid').trim(),
          password: security == 'none' ? null : d.value('password'),
          security: switch (security) {
            'none' => WifiSecurity.none,
            'wep' => WifiSecurity.wep,
            _ => WifiSecurity.wpa,
          },
          hidden: d.value('hidden') == 'true',
        );
      case CreateKind.contact:
        return ContactContent(
          name: opt('name'),
          organization: opt('organization'),
          title: opt('title'),
          phones: <String>[?phone('phones')],
          emails: <String>[?opt('emails')],
          urls: <Uri>[if (opt('urls') case final String u) ?Uri.tryParse(u)],
          addresses: <String>[?opt('addresses')],
          note: opt('note'),
        );
      case CreateKind.email:
        return EmailContent(
          address: d.value('address').trim(),
          subject: opt('subject'),
          body: opt('body'),
        );
      case CreateKind.phone:
        return PhoneContent(
          phone('number') ?? '',
          type: switch (d.value('type')) {
            'faceTime' => CallType.faceTime,
            'faceTimeAudio' => CallType.faceTimeAudio,
            _ => CallType.voice,
          },
        );
      case CreateKind.sms:
        return SmsContent(
          number: phone('number') ?? '',
          message: opt('message'),
        );
      case CreateKind.geo:
        final double? lat = decimal('latitude');
        final double? lon = decimal('longitude');
        if (lat == null || lon == null) {
          return null;
        }
        return GeoContent(latitude: lat, longitude: lon, query: opt('query'));
      case CreateKind.event:
        final bool allDay = d.value('allDay') == 'true';
        final String summary = req('summary');
        final DateTime? start = date('start', dayOnly: allDay);
        final DateTime? end = date('end', required: false, dayOnly: allDay);
        if (start == null || summary.isEmpty) {
          return null;
        }
        return EventContent(
          summary: summary,
          start: start,
          end: end,
          allDay: allDay,
          location: opt('location'),
          description: opt('description'),
        );
      case CreateKind.sepa:
        return EpcPaymentContent(
          name: d.value('name').trim(),
          iban: d.value('iban').trim(),
          bic: opt('bic'),
          amount: amount('amount'),
          creditorReference: opt('creditorReference'),
          message: opt('message'),
        );
      case CreateKind.swiss:
        return SwissQrBillContent(
          iban: d.value('iban').trim(),
          creditor: SwissAddress(
            name: d.value('name').trim(),
            street: opt('street'),
            buildingNumber: opt('buildingNumber'),
            postalCode: d.value('postalCode').trim(),
            town: d.value('town').trim(),
            country: d.value('country').trim().toUpperCase(),
          ),
          amount: amount('amount'),
          currency: d.value('currency'),
          creditorReference: opt('creditorReference'),
          message: opt('message'),
        );
      case CreateKind.upi:
        return UpiPaymentContent(
          address: d.value('address').trim(),
          name: req('name'),
          amount: amount('amount'),
          note: opt('note'),
        );
      case CreateKind.pix:
        final String key = req('key');
        final String name = req('name');
        final String city = req('city');
        // The EMV limits of merchant name and city (BR Code).
        if (name.length > 25) {
          problems['name'] = const FieldProblem(ProblemKind.tooLong, '', 25);
        }
        if (city.length > 15) {
          problems['city'] = const FieldProblem(ProblemKind.tooLong, '', 15);
        }
        if (problems.isNotEmpty) {
          return null;
        }
        return EmvPaymentContent.pix(
          key: key,
          name: name,
          city: city,
          amount: amount('amount'),
          description: opt('description'),
        );
      case CreateKind.spayd:
        return SpaydPaymentContent(
          iban: d.value('iban').trim(),
          amount: amount('amount'),
          recipientName: opt('recipientName'),
          message: opt('message'),
          variableSymbol: opt('variableSymbol'),
        );
      case CreateKind.gost:
        return GostPaymentContent(
          name: d.value('name').trim(),
          personalAccount: d.value('personalAccount').trim(),
          bankName: d.value('bankName').trim(),
          bic: d.value('bic').trim(),
          correspondentAccount: d.value('correspondentAccount').trim(),
          amount: amount('amount'),
          purpose: opt('purpose'),
          payeeInn: opt('payeeInn'),
          kpp: opt('kpp'),
        );
      case CreateKind.otp:
        final bool hotp = d.value('type') == 'hotp';
        return OtpContent(
          secret: d.value('secret'),
          account: d.value('account').trim(),
          issuer: opt('issuer'),
          type: hotp ? OtpType.hotp : OtpType.totp,
          digits: int.tryParse(d.value('digits')) ?? 6,
          period: hotp ? 30 : integer('period', 30),
          counter: hotp ? integer('counter', 0) : 0,
        );
      case CreateKind.esim:
        return EsimContent(
          smdpAddress: d.value('smdpAddress').trim(),
          matchingId: opt('matchingId'),
          confirmationCodeRequired:
              d.value('confirmationCodeRequired') == 'true',
        );
      case CreateKind.crypto:
        return CryptoContent(
          currency: CryptoCurrency.values.firstWhere(
            (CryptoCurrency c) => c.name == d.value('currency'),
            orElse: () => CryptoCurrency.bitcoin,
          ),
          address: d.value('address').trim(),
          amount: amount('amount'),
          label: opt('label'),
          message: opt('message'),
        );
      case CreateKind.wifiDpp:
        raw = _dpp();
        return null;
      case CreateKind.product:
        raw = _product();
        return null;
      case CreateKind.gs1:
        final Map<String, String> elements = <String, String>{
          for (final String ai in const <String>['01', '17', '10', '21'])
            if (opt(ai) case final String v) ai: v,
        };
        if (elements['01'] == null) {
          problems['01'] = const FieldProblem(ProblemKind.empty);
        }
        return Gs1Content(elements);
      case CreateKind.vin:
        raw = _vin();
        return null;
      case CreateKind.anyFormat:
        final String data = d.value('data');
        if (data.isEmpty) {
          problems['data'] = const FieldProblem(ProblemKind.empty);
        } else if ((d.format.input?.digitsOnly ?? false) &&
            !RegExp(r'^\d+$').hasMatch(data)) {
          problems['data'] = const FieldProblem(ProblemKind.invalid);
        } else {
          raw = data;
        }
        return null;
      case CreateKind.file:
        if (d.bytes == null || d.bytes!.isEmpty) {
          problems['file'] = const FieldProblem(ProblemKind.empty);
        }
        return null;
    }
  }

  String? _dpp() {
    final String key = req('publicKey').replaceAll(RegExp(r'\s'), '');
    if (key.isEmpty) {
      return null;
    }
    if (!RegExp(r'^[A-Za-z0-9+/]+=*$').hasMatch(key)) {
      problems['publicKey'] = const FieldProblem(ProblemKind.invalid);
    }
    final String? mac = opt('macAddress');
    if (mac != null &&
        !RegExp(r'^([0-9a-fA-F]{2}[:-]?){5}[0-9a-fA-F]{2}$').hasMatch(mac)) {
      problems['macAddress'] = const FieldProblem(ProblemKind.invalid);
    }
    final String? info = opt('information');
    if (info != null && info.contains(';')) {
      problems['information'] = const FieldProblem(ProblemKind.invalid);
    }
    final String? channels = opt('channels');
    if (channels != null && !RegExp(r'^[\d/,]+$').hasMatch(channels)) {
      problems['channels'] = const FieldProblem(ProblemKind.invalid);
    }
    return <String>[
      'DPP:',
      if (channels != null) 'C:$channels;',
      if (mac != null) 'M:${mac.replaceAll(RegExp('[:-]'), '').toLowerCase()};',
      if (info != null) 'I:$info;',
      'K:$key;;',
    ].join();
  }

  String? _product() {
    final String number = req('number').replaceAll(RegExp(r'[\s-]'), '');
    if (number.isEmpty) {
      return null;
    }
    if (!RegExp(r'^\d+$').hasMatch(number)) {
      problems['number'] = const FieldProblem(ProblemKind.invalid);
      return null;
    }
    // The digits each format takes, without and with the check digit.
    final (int short, int full) = switch (draft.format) {
      BarcodeFormat.ean8 => (7, 8),
      BarcodeFormat.upcA => (11, 12),
      BarcodeFormat.upcE => (7, 8),
      _ => (12, 13),
    };
    if (number.length != short && number.length != full) {
      problems['number'] = FieldProblem(
        ProblemKind.format,
        draft.format.input?.description ?? '',
      );
      return null;
    }
    if (draft.format == BarcodeFormat.isbn &&
        !number.startsWith('978') &&
        !number.startsWith('979')) {
      problems['number'] = FieldProblem(
        ProblemKind.format,
        draft.format.input?.description ?? '',
      );
      return null;
    }
    if (number.length == full && !CheckDigit.gs1.isValid(number)) {
      problems['number'] = const FieldProblem(ProblemKind.checksum);
      return null;
    }
    return number;
  }

  String? _vin() {
    final String vin = req('vin').replaceAll(' ', '').toUpperCase();
    if (vin.isEmpty) {
      return null;
    }
    if (vin.length != 17) {
      problems['vin'] = const FieldProblem(ProblemKind.tooLong, '', 17);
      return null;
    }
    // Letters I, O and Q are never used: they look like 1 and 0.
    if (!RegExp(r'^[A-HJ-NPR-Z0-9]{17}$').hasMatch(vin)) {
      problems['vin'] = const FieldProblem(ProblemKind.invalid);
      return null;
    }
    return vin;
  }
}

/// A time as the form writes it, `2027-03-14 18:30`, or a day,
/// `2027-03-14`; `null` for anything else.
DateTime? parseFormDateTime(String text) {
  final RegExpMatch? m = RegExp(
    r'^(\d{4})-(\d{1,2})-(\d{1,2})(?:[ T](\d{1,2}):(\d{2}))?$',
  ).firstMatch(text.trim());
  if (m == null) {
    return null;
  }
  final int year = int.parse(m[1]!);
  final int month = int.parse(m[2]!);
  final int day = int.parse(m[3]!);
  final int hour = int.parse(m[4] ?? '0');
  final int minute = int.parse(m[5] ?? '0');
  if (month < 1 ||
      month > 12 ||
      day < 1 ||
      day > 31 ||
      hour > 23 ||
      minute > 59) {
    return null;
  }
  final DateTime t = DateTime(year, month, day, hour, minute);
  // 31 February rolls over into March: not a date.
  return t.month == month && t.day == day ? t : null;
}

/// The kind History files a code made from [draft] under, as scanned codes
/// are filed.
String historyKind(CreateDraft draft, DraftBuild build) => switch (draft.kind) {
  CreateKind.product => 'product',
  CreateKind.vin => 'vin',
  CreateKind.wifiDpp => 'wifiDpp',
  CreateKind.file => 'binary',
  CreateKind.anyFormat => 'text',
  _ => build.content == null ? 'text' : contentKind(build.content!),
};

/// The line History shows for a code made from [draft]: a host, a network,
/// a person, a payee; else the first line of the text. At most 120
/// characters.
String historyTitle(CreateDraft draft, DraftBuild build) {
  final String text = switch (build.content) {
    UrlContent(:final Uri url) when url.host.isNotEmpty => linkTitle(url),
    WifiContent(:final String ssid) => ssid,
    ContactContent(:final String? name, :final String? organization) =>
      name ?? organization ?? '',
    EventContent(:final String summary) => summary,
    EmailContent(:final String address) => address,
    PhoneContent(:final String number) => number,
    SmsContent(:final String number) => number,
    PaymentContent(:final String? payee) => payee ?? '',
    OtpContent(:final String? issuer, :final String account) =>
      issuer ?? account,
    _ when draft.kind == CreateKind.file => draft.fileName ?? '',
    _ => (build.payload ?? '').trim().split('\n').first.trim(),
  };
  return text.length > 120 ? '${text.substring(0, 119)}…' : text;
}
