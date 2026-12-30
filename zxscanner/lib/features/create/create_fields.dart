import 'package:flutter_zxing/content.dart';

import '../../app/l10n.dart';
import 'create_kinds.dart';

/// What a text field takes: it sets the keyboard and the font.
enum FieldInput { text, multiline, number, decimal, phone, email, url, secret }

typedef Label = String Function(AppLocalizations l);

/// A field that holds a date, with a picker beside it; the date can still
/// be typed.
enum FieldDate {
  /// `2027-03-14 18:30`, or the day only, `2027-03-14`.
  dateTime,

  /// GS1's `YYMMDD`: `271231`.
  gs1,
}

/// A choice of a [ChoiceSpec].
final class Choice {
  const Choice(this.value, this.label);

  final String value;
  final Label label;
}

/// One field of a kind's form. [id] is the key of its value in a draft and,
/// where the library checks it, the field name of its `ContentIssue`.
sealed class FieldSpec {
  const FieldSpec(this.id, this.label, {this.when});

  final String id;
  final Label label;

  /// Shown only when this says so; hidden fields are not built.
  final bool Function(Map<String, String> values)? when;

  bool visible(Map<String, String> values) => when?.call(values) ?? true;
}

/// A field with text.
final class TextSpec extends FieldSpec {
  const TextSpec(
    super.id,
    super.label, {
    this.input = FieldInput.text,
    this.hint,
    this.help,
    this.unit,
    this.optional = false,
    this.mono = false,
    this.date,
    super.when,
  });

  final FieldInput input;

  /// A date, picked or typed.
  final FieldDate? date;

  /// An example in the empty field.
  final Label? hint;

  /// A line under the field.
  final Label? help;

  /// A unit after the value: `EUR`, `mm`.
  final String? unit;
  final bool optional;
  final bool mono;
}

/// A pick of a few values: segments for up to three, else a dropdown.
final class ChoiceSpec extends FieldSpec {
  const ChoiceSpec(super.id, super.label, this.choices, {super.when});

  final List<Choice> choices;
}

/// An on/off value, stored as `'true'` or `''`.
final class ToggleSpec extends FieldSpec {
  const ToggleSpec(super.id, super.label, {this.detail, super.when});

  final Label? detail;
}

/// The file whose bytes the code holds.
final class FileSpec extends FieldSpec {
  const FileSpec(super.id, super.label);
}

bool _isService(Map<String, String> v) => v['linkTo'] == 'service';

bool _isWebsite(Map<String, String> v) => !_isService(v);

bool _cryptoWithText(Map<String, String> v) =>
    v['currency'] == 'bitcoin' ||
    v['currency'] == 'litecoin' ||
    v['currency'] == 'nano';

/// The label of the service's value: a phone number, a user name…
String serviceValueLabel(AppLocalizations l, LinkService service) =>
    switch (service.input) {
      LinkServiceInput.phone => l.createFieldPhone,
      LinkServiceInput.username => l.createFieldUsername,
      LinkServiceInput.id => l.createFieldServiceId,
      LinkServiceInput.query => l.createFieldPlace,
    };

/// [LinkService] by its name, WhatsApp when unknown.
LinkService serviceOf(Map<String, String> values) =>
    LinkService.values.firstWhere(
      (LinkService s) => s.name == values['service'],
      orElse: () => LinkService.whatsApp,
    );

/// The fields of [kind], in their order on the form.
List<FieldSpec> fieldsOf(CreateKind kind) => switch (kind) {
  CreateKind.link => <FieldSpec>[
    ChoiceSpec('linkTo', (AppLocalizations l) => l.createFieldLinkTo, <Choice>[
      Choice('website', (AppLocalizations l) => l.createLinkWebsite),
      Choice('service', (AppLocalizations l) => l.createLinkService),
    ]),
    TextSpec(
      'url',
      (AppLocalizations l) => l.createFieldUrl,
      input: FieldInput.url,
      hint: (AppLocalizations l) => 'https://example.com',
      when: _isWebsite,
    ),
    ChoiceSpec(
      'service',
      (AppLocalizations l) => l.createFieldService,
      <Choice>[
        for (final LinkService s in LinkService.values)
          Choice(s.name, (AppLocalizations l) => s.displayName),
      ],
      when: _isService,
    ),
    TextSpec(
      'value',
      (AppLocalizations l) => l.createFieldServiceValue,
      when: _isService,
    ),
    TextSpec(
      'message',
      (AppLocalizations l) => l.createFieldMessage,
      input: FieldInput.multiline,
      optional: true,
      help: (AppLocalizations l) => l.createHelpWhatsAppMessage,
      when: (Map<String, String> v) =>
          _isService(v) && serviceOf(v) == LinkService.whatsApp,
    ),
  ],
  CreateKind.text => <FieldSpec>[
    TextSpec(
      'text',
      (AppLocalizations l) => l.createFieldText,
      input: FieldInput.multiline,
    ),
  ],
  CreateKind.wifi => <FieldSpec>[
    TextSpec('ssid', (AppLocalizations l) => l.createFieldNetwork),
    TextSpec(
      'password',
      (AppLocalizations l) => l.createFieldPassword,
      input: FieldInput.secret,
      mono: true,
      when: (Map<String, String> v) => v['security'] != 'none',
    ),
    ChoiceSpec(
      'security',
      (AppLocalizations l) => l.createFieldSecurity,
      <Choice>[
        Choice('wpa', (AppLocalizations l) => 'WPA2 / WPA3'),
        Choice('wep', (AppLocalizations l) => 'WEP'),
        Choice('none', (AppLocalizations l) => l.createSecurityNone),
      ],
    ),
    ToggleSpec(
      'hidden',
      (AppLocalizations l) => l.createFieldHidden,
      detail: (AppLocalizations l) => l.createFieldHiddenDetail,
    ),
  ],
  CreateKind.contact => <FieldSpec>[
    TextSpec('name', (AppLocalizations l) => l.createFieldName),
    TextSpec(
      'organization',
      (AppLocalizations l) => l.createFieldOrganization,
      optional: true,
    ),
    TextSpec(
      'title',
      (AppLocalizations l) => l.createFieldJobTitle,
      optional: true,
    ),
    TextSpec(
      'phones',
      (AppLocalizations l) => l.createFieldPhone,
      input: FieldInput.phone,
      optional: true,
    ),
    TextSpec(
      'emails',
      (AppLocalizations l) => l.createFieldEmail,
      input: FieldInput.email,
      optional: true,
    ),
    TextSpec(
      'urls',
      (AppLocalizations l) => l.createFieldWebsite,
      input: FieldInput.url,
      optional: true,
    ),
    TextSpec(
      'addresses',
      (AppLocalizations l) => l.createFieldAddress,
      optional: true,
    ),
    TextSpec(
      'note',
      (AppLocalizations l) => l.createFieldNote,
      input: FieldInput.multiline,
      optional: true,
    ),
    ChoiceSpec(
      'cardFormat',
      (AppLocalizations l) => l.createFieldCardFormat,
      <Choice>[
        Choice('vcard', (AppLocalizations l) => 'vCard'),
        Choice('mecard', (AppLocalizations l) => 'MECARD'),
      ],
    ),
  ],
  CreateKind.email => <FieldSpec>[
    TextSpec(
      'address',
      (AppLocalizations l) => l.createFieldEmailTo,
      input: FieldInput.email,
      hint: (AppLocalizations l) => 'name@example.com',
    ),
    TextSpec(
      'subject',
      (AppLocalizations l) => l.createFieldSubject,
      optional: true,
    ),
    TextSpec(
      'body',
      (AppLocalizations l) => l.createFieldMessage,
      input: FieldInput.multiline,
      optional: true,
    ),
  ],
  CreateKind.phone => <FieldSpec>[
    TextSpec(
      'number',
      (AppLocalizations l) => l.createFieldPhone,
      input: FieldInput.phone,
      hint: (AppLocalizations l) => '+374 91 234567',
    ),
    ChoiceSpec('type', (AppLocalizations l) => l.createFieldCallType, <Choice>[
      Choice('voice', (AppLocalizations l) => l.createCallVoice),
      Choice('faceTime', (AppLocalizations l) => 'FaceTime'),
      Choice(
        'faceTimeAudio',
        (AppLocalizations l) => l.createCallFaceTimeAudio,
      ),
    ]),
  ],
  CreateKind.sms => <FieldSpec>[
    TextSpec(
      'number',
      (AppLocalizations l) => l.createFieldPhone,
      input: FieldInput.phone,
      hint: (AppLocalizations l) => '+374 91 234567',
    ),
    TextSpec(
      'message',
      (AppLocalizations l) => l.createFieldMessage,
      input: FieldInput.multiline,
      optional: true,
    ),
  ],
  CreateKind.geo => <FieldSpec>[
    TextSpec(
      'latitude',
      (AppLocalizations l) => l.createFieldLatitude,
      input: FieldInput.decimal,
      hint: (AppLocalizations l) => '40.1792',
      mono: true,
    ),
    TextSpec(
      'longitude',
      (AppLocalizations l) => l.createFieldLongitude,
      input: FieldInput.decimal,
      hint: (AppLocalizations l) => '44.4991',
      mono: true,
    ),
    TextSpec(
      'query',
      (AppLocalizations l) => l.createFieldPlaceName,
      optional: true,
    ),
  ],
  CreateKind.event => <FieldSpec>[
    TextSpec('summary', (AppLocalizations l) => l.createFieldEventTitle),
    ToggleSpec('allDay', (AppLocalizations l) => l.createFieldAllDay),
    TextSpec(
      'start',
      (AppLocalizations l) => l.createFieldStart,
      mono: true,
      date: FieldDate.dateTime,
      hint: (AppLocalizations l) => '2027-03-14 18:30',
      help: (AppLocalizations l) => l.createHelpDateTime,
    ),
    TextSpec(
      'end',
      (AppLocalizations l) => l.createFieldEnd,
      mono: true,
      date: FieldDate.dateTime,
      optional: true,
      hint: (AppLocalizations l) => '2027-03-14 20:00',
    ),
    TextSpec(
      'location',
      (AppLocalizations l) => l.createFieldLocation,
      optional: true,
    ),
    TextSpec(
      'description',
      (AppLocalizations l) => l.createFieldDescription,
      input: FieldInput.multiline,
      optional: true,
    ),
  ],
  CreateKind.sepa => <FieldSpec>[
    TextSpec('name', (AppLocalizations l) => l.createFieldPayee),
    TextSpec(
      'iban',
      (AppLocalizations l) => 'IBAN',
      mono: true,
      hint: (AppLocalizations l) => 'DE89 3704 0044 0532 0130 00',
    ),
    TextSpec('bic', (AppLocalizations l) => 'BIC', mono: true, optional: true),
    TextSpec(
      'amount',
      (AppLocalizations l) => l.createFieldAmount,
      input: FieldInput.decimal,
      unit: 'EUR',
      optional: true,
    ),
    TextSpec(
      'creditorReference',
      (AppLocalizations l) => l.createFieldCreditorReference,
      mono: true,
      optional: true,
      help: (AppLocalizations l) => l.createHelpReferenceOrText,
    ),
    TextSpec(
      'message',
      (AppLocalizations l) => l.createFieldReference,
      optional: true,
    ),
  ],
  CreateKind.swiss => <FieldSpec>[
    TextSpec(
      'iban',
      (AppLocalizations l) => 'IBAN',
      mono: true,
      hint: (AppLocalizations l) => 'CH44 3199 9123 0008 8901 2',
    ),
    TextSpec('name', (AppLocalizations l) => l.createFieldPayee),
    TextSpec(
      'street',
      (AppLocalizations l) => l.createFieldStreet,
      optional: true,
    ),
    TextSpec(
      'buildingNumber',
      (AppLocalizations l) => l.createFieldBuilding,
      optional: true,
    ),
    TextSpec('postalCode', (AppLocalizations l) => l.createFieldPostalCode),
    TextSpec('town', (AppLocalizations l) => l.createFieldTown),
    TextSpec(
      'country',
      (AppLocalizations l) => l.createFieldCountry,
      hint: (AppLocalizations l) => 'CH',
      mono: true,
    ),
    TextSpec(
      'amount',
      (AppLocalizations l) => l.createFieldAmount,
      input: FieldInput.decimal,
      optional: true,
    ),
    ChoiceSpec(
      'currency',
      (AppLocalizations l) => l.createFieldCurrency,
      <Choice>[
        Choice('CHF', (AppLocalizations l) => 'CHF'),
        Choice('EUR', (AppLocalizations l) => 'EUR'),
      ],
    ),
    TextSpec(
      'creditorReference',
      (AppLocalizations l) => l.createFieldCreditorReference,
      mono: true,
      optional: true,
    ),
    TextSpec(
      'message',
      (AppLocalizations l) => l.createFieldReference,
      optional: true,
    ),
  ],
  CreateKind.upi => <FieldSpec>[
    TextSpec(
      'address',
      (AppLocalizations l) => l.createFieldUpiId,
      mono: true,
      hint: (AppLocalizations l) => 'name@bank',
    ),
    TextSpec('name', (AppLocalizations l) => l.createFieldPayee),
    TextSpec(
      'amount',
      (AppLocalizations l) => l.createFieldAmount,
      input: FieldInput.decimal,
      unit: 'INR',
      optional: true,
    ),
    TextSpec(
      'note',
      (AppLocalizations l) => l.createFieldReference,
      optional: true,
    ),
  ],
  CreateKind.pix => <FieldSpec>[
    TextSpec('key', (AppLocalizations l) => l.createFieldPixKey, mono: true),
    TextSpec('name', (AppLocalizations l) => l.createFieldPayee),
    TextSpec('city', (AppLocalizations l) => l.createFieldTown),
    TextSpec(
      'amount',
      (AppLocalizations l) => l.createFieldAmount,
      input: FieldInput.decimal,
      unit: 'BRL',
      optional: true,
    ),
    TextSpec(
      'description',
      (AppLocalizations l) => l.createFieldReference,
      optional: true,
    ),
  ],
  CreateKind.spayd => <FieldSpec>[
    TextSpec(
      'iban',
      (AppLocalizations l) => 'IBAN',
      mono: true,
      hint: (AppLocalizations l) => 'CZ65 0800 0000 1920 0014 5399',
    ),
    TextSpec(
      'recipientName',
      (AppLocalizations l) => l.createFieldPayee,
      optional: true,
    ),
    TextSpec(
      'amount',
      (AppLocalizations l) => l.createFieldAmount,
      input: FieldInput.decimal,
      unit: 'CZK',
      optional: true,
    ),
    TextSpec(
      'variableSymbol',
      (AppLocalizations l) => l.createFieldVariableSymbol,
      input: FieldInput.number,
      mono: true,
      optional: true,
    ),
    TextSpec(
      'message',
      (AppLocalizations l) => l.createFieldReference,
      optional: true,
    ),
  ],
  CreateKind.gost => <FieldSpec>[
    TextSpec('name', (AppLocalizations l) => l.createFieldPayee),
    TextSpec(
      'personalAccount',
      (AppLocalizations l) => l.createFieldAccount,
      input: FieldInput.number,
      mono: true,
    ),
    TextSpec('bankName', (AppLocalizations l) => l.createFieldBank),
    TextSpec(
      'bic',
      (AppLocalizations l) => 'BIC',
      input: FieldInput.number,
      mono: true,
    ),
    TextSpec(
      'correspondentAccount',
      (AppLocalizations l) => l.createFieldCorrespondentAccount,
      input: FieldInput.number,
      mono: true,
    ),
    TextSpec(
      'payeeInn',
      (AppLocalizations l) => 'INN',
      input: FieldInput.number,
      mono: true,
      optional: true,
    ),
    TextSpec('kpp', (AppLocalizations l) => 'KPP', mono: true, optional: true),
    TextSpec(
      'amount',
      (AppLocalizations l) => l.createFieldAmount,
      input: FieldInput.decimal,
      unit: 'RUB',
      optional: true,
    ),
    TextSpec(
      'purpose',
      (AppLocalizations l) => l.createFieldReference,
      optional: true,
    ),
  ],
  CreateKind.otp => <FieldSpec>[
    TextSpec(
      'issuer',
      (AppLocalizations l) => l.createFieldIssuer,
      optional: true,
    ),
    TextSpec('account', (AppLocalizations l) => l.createFieldAccountName),
    TextSpec(
      'secret',
      (AppLocalizations l) => l.createFieldSecret,
      input: FieldInput.secret,
      mono: true,
      help: (AppLocalizations l) => l.createHelpSecret,
    ),
    ChoiceSpec('type', (AppLocalizations l) => l.createFieldOtpType, <Choice>[
      Choice('totp', (AppLocalizations l) => l.createOtpTime),
      Choice('hotp', (AppLocalizations l) => l.createOtpCounter),
    ]),
    ChoiceSpec('digits', (AppLocalizations l) => l.createFieldDigits, <Choice>[
      Choice('6', (AppLocalizations l) => '6'),
      Choice('8', (AppLocalizations l) => '8'),
    ]),
    TextSpec(
      'period',
      (AppLocalizations l) => l.createFieldPeriod,
      input: FieldInput.number,
      unit: 's',
      when: (Map<String, String> v) => v['type'] != 'hotp',
    ),
    TextSpec(
      'counter',
      (AppLocalizations l) => l.createFieldCounter,
      input: FieldInput.number,
      when: (Map<String, String> v) => v['type'] == 'hotp',
    ),
  ],
  CreateKind.esim => <FieldSpec>[
    TextSpec(
      'smdpAddress',
      (AppLocalizations l) => l.createFieldSmdp,
      mono: true,
      hint: (AppLocalizations l) => 'smdp.example.com',
    ),
    TextSpec(
      'matchingId',
      (AppLocalizations l) => l.createFieldMatchingId,
      mono: true,
      optional: true,
    ),
    ToggleSpec(
      'confirmationCodeRequired',
      (AppLocalizations l) => l.createFieldConfirmationCode,
    ),
  ],
  CreateKind.crypto => <FieldSpec>[
    ChoiceSpec(
      'currency',
      (AppLocalizations l) => l.createFieldCurrency,
      <Choice>[
        for (final CryptoCurrency c in CryptoCurrency.values)
          Choice(c.name, (AppLocalizations l) => _cryptoName(c)),
      ],
    ),
    TextSpec(
      'address',
      (AppLocalizations l) => l.createFieldAddress,
      mono: true,
    ),
    TextSpec(
      'amount',
      (AppLocalizations l) => l.createFieldAmount,
      input: FieldInput.decimal,
      optional: true,
      when: (Map<String, String> v) => v['currency'] != 'lightning',
    ),
    // Ethereum and Lightning links carry no label or message.
    TextSpec(
      'label',
      (AppLocalizations l) => l.createFieldPayee,
      optional: true,
      when: _cryptoWithText,
    ),
    TextSpec(
      'message',
      (AppLocalizations l) => l.createFieldMessage,
      optional: true,
      when: _cryptoWithText,
    ),
  ],
  CreateKind.wifiDpp => <FieldSpec>[
    TextSpec(
      'publicKey',
      (AppLocalizations l) => l.createFieldPublicKey,
      input: FieldInput.multiline,
      mono: true,
    ),
    TextSpec(
      'channels',
      (AppLocalizations l) => l.createFieldChannels,
      mono: true,
      optional: true,
      hint: (AppLocalizations l) => '81/1,115/36',
    ),
    TextSpec(
      'macAddress',
      (AppLocalizations l) => 'MAC',
      mono: true,
      optional: true,
      hint: (AppLocalizations l) => '5c:cf:7f:12:34:56',
    ),
    TextSpec(
      'information',
      (AppLocalizations l) => l.createFieldDeviceInfo,
      optional: true,
    ),
  ],
  CreateKind.product => <FieldSpec>[
    TextSpec(
      'number',
      (AppLocalizations l) => l.createFieldNumber,
      input: FieldInput.number,
      mono: true,
      help: (AppLocalizations l) => l.createHelpCheckDigit,
    ),
  ],
  CreateKind.gs1 => <FieldSpec>[
    TextSpec(
      '01',
      (AppLocalizations l) => 'GTIN (01)',
      input: FieldInput.number,
      mono: true,
      hint: (AppLocalizations l) => '09501101530003',
    ),
    TextSpec(
      '17',
      (AppLocalizations l) => l.createFieldExpiry,
      input: FieldInput.number,
      mono: true,
      date: FieldDate.gs1,
      optional: true,
      hint: (AppLocalizations l) => '271231',
      help: (AppLocalizations l) => l.createHelpExpiry,
    ),
    TextSpec(
      '10',
      (AppLocalizations l) => l.createFieldBatch,
      mono: true,
      optional: true,
    ),
    TextSpec(
      '21',
      (AppLocalizations l) => l.createFieldSerial,
      mono: true,
      optional: true,
    ),
  ],
  CreateKind.vin => <FieldSpec>[
    TextSpec(
      'vin',
      (AppLocalizations l) => 'VIN',
      mono: true,
      hint: (AppLocalizations l) => '1M8GDM9AXKP042788',
      help: (AppLocalizations l) => l.createHelpVin,
    ),
  ],
  CreateKind.anyFormat => <FieldSpec>[
    TextSpec(
      'data',
      (AppLocalizations l) => l.createFieldData,
      input: FieldInput.multiline,
      mono: true,
    ),
  ],
  CreateKind.file => <FieldSpec>[
    FileSpec('file', (AppLocalizations l) => l.createFieldFile),
  ],
};

String _cryptoName(CryptoCurrency c) => switch (c) {
  CryptoCurrency.bitcoin => 'Bitcoin',
  CryptoCurrency.ethereum => 'Ethereum',
  CryptoCurrency.litecoin => 'Litecoin',
  CryptoCurrency.nano => 'Nano',
  CryptoCurrency.lightning => 'Lightning',
};

/// The values a new form starts with: the first choice of every choice,
/// and for an event the next full hour.
Map<String, String> initialValues(CreateKind kind, DateTime now) {
  final Map<String, String> values = <String, String>{
    for (final FieldSpec f in fieldsOf(kind))
      if (f is ChoiceSpec) f.id: f.choices.first.value,
  };
  switch (kind) {
    case CreateKind.event:
      final DateTime start = DateTime(
        now.year,
        now.month,
        now.day,
        now.hour + 1,
      );
      values['start'] = formatDateTime(start);
    case CreateKind.otp:
      values['period'] = '30';
      values['counter'] = '0';
    case CreateKind.swiss:
      values['country'] = 'CH';
    default:
  }
  return values;
}

String _two(int v) => v.toString().padLeft(2, '0');

/// `2027-03-14 18:30`: how the form writes a time.
String formatDateTime(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${_two(t.month)}-${_two(t.day)} '
    '${_two(t.hour)}:${_two(t.minute)}';

/// `2027-03-14`: how the form writes a day.
String formatDay(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${_two(t.month)}-${_two(t.day)}';

/// `271231`: a day as GS1 writes it (application identifier 17).
String formatGs1Date(DateTime t) =>
    '${_two(t.year % 100)}${_two(t.month)}${_two(t.day)}';

/// The day of a GS1 `YYMMDD`, or `null`. A day of `00`, the end of the
/// month in GS1, is read as its first day; years run from 2000.
DateTime? parseGs1Date(String text) {
  final RegExpMatch? m = RegExp(r'^(\d{2})(\d{2})(\d{2})$')
      .firstMatch(text.trim());
  if (m == null) {
    return null;
  }
  final int month = int.parse(m[2]!);
  final int day = int.parse(m[3]!);
  if (month < 1 || month > 12 || day > 31) {
    return null;
  }
  final DateTime t = DateTime(
    2000 + int.parse(m[1]!),
    month,
    day == 0 ? 1 : day,
  );
  return t.month == month ? t : null;
}
