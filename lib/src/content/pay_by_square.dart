import 'dart:convert';
import 'dart:typed_data';

import 'barcode_content.dart';
import 'content_util.dart';
import 'lzma.dart';
import 'payment_checks.dart';

// PAY by square (Slovak Banking Association, specifications 1.2.0): the
// fields of the payments in a fixed order, separated by tabs, after their
// CRC32; compressed with raw LZMA1; after a 2-byte header and the 2-byte
// size of the data; written in base32hex.

/// The version written: 1.2.0, the newest, which banking apps read since
/// October 2025. The parser reads 1.0.0 to 1.2.0.
const int _version = 2;

/// The longest field sequence a QR code may hold (3.9.1).
const int _maxSequence = 550;

const String _base32hex = '0123456789ABCDEFGHIJKLMNOPQRSTUV';

final RegExp _payload = RegExp(r'^[0-9A-V]{16,}$');

/// [bytes] in base32hex, the bits padded with zeros to a multiple of 5.
String base32hexEncode(List<int> bytes) {
  final StringBuffer out = StringBuffer();
  int buffer = 0;
  int bits = 0;
  for (final int byte in bytes) {
    buffer = ((buffer << 8) | byte) & 0xFFFF;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      out.write(_base32hex[(buffer >> bits) & 0x1F]);
    }
  }
  if (bits > 0) {
    out.write(_base32hex[(buffer << (5 - bits)) & 0x1F]);
  }
  return out.toString();
}

/// The bytes of base32hex [text] (upper case, no padding); the bits after
/// the last whole byte are padding and left out. `null` for another
/// character.
Uint8List? base32hexDecode(String text) {
  final BytesBuilder out = BytesBuilder(copy: false);
  int buffer = 0;
  int bits = 0;
  for (int i = 0; i < text.length; i++) {
    final int value = _base32hex.indexOf(text[i]);
    if (value < 0) {
      return null;
    }
    buffer = ((buffer << 5) | value) & 0xFFFF;
    bits += 5;
    if (bits >= 8) {
      bits -= 8;
      out.addByte((buffer >> bits) & 0xFF);
    }
  }
  return out.takeBytes();
}

/// The CRC32 of [bytes] as a number.
int _crc(List<int> bytes) => int.parse(crc32(bytes), radix: 16);

// --- Parsing ---------------------------------------------------------------------

/// A PAY by square code: `null` unless [text] is base32hex with a PAY
/// header of version 1.0 to 1.2 that decompresses, whose CRC32 matches and
/// whose fields hold at least one payment to valid IBANs.
PayBySquareContent? parsePayBySquare(String text) {
  final String t = text.trim();
  if (!t.startsWith('0') || !_payload.hasMatch(t)) {
    return null;
  }
  final Uint8List? bytes = base32hexDecode(t);
  if (bytes == null || bytes.length < 9) {
    return null;
  }
  // By square type (PAY = 0), version, document type, reserved.
  if ((bytes[0] >> 4) != 0 ||
      (bytes[0] & 0x0F) > _version ||
      (bytes[1] >> 4) != 0) {
    return null;
  }
  final int size = bytes[2] | (bytes[3] << 8);
  if (size < 5) {
    return null;
  }
  final Uint8List data;
  try {
    data = lzmaDecode(Uint8List.sublistView(bytes, 4), size);
  } on FormatException {
    return null;
  }
  final Uint8List body = Uint8List.sublistView(data, 4);
  final int stored =
      data[0] | (data[1] << 8) | (data[2] << 16) | (data[3] * 0x1000000);
  if (stored != _crc(body)) {
    return null;
  }
  final String sequence;
  try {
    sequence = utf8.decode(body);
  } on FormatException {
    return null;
  }
  return _deserialize(sequence.split('\t'));
}

/// The fields of a PAY by square sequence, read in order; past the end,
/// empty strings.
class _Fields {
  _Fields(this._fields);

  final List<String> _fields;
  int _at = 0;

  int get left => _fields.length - _at;

  String next() => _at < _fields.length ? _fields[_at++] : '';

  /// The next field trimmed, `null` when empty.
  String? text() => orNull(next().trim());

  /// A count, at most the fields left; `null` when it is no number.
  int? count() {
    final int? n = int.tryParse(next());
    return n == null || n < 0 ? null : (n < left ? n : left);
  }
}

DateTime? _date(String? value) {
  if (value == null || !RegExp(r'^\d{8}$').hasMatch(value)) {
    return null;
  }
  final int year = int.parse(value.substring(0, 4));
  final int month = int.parse(value.substring(4, 6));
  final int day = int.parse(value.substring(6, 8));
  final DateTime date = DateTime(year, month, day);
  // DateTime carries an impossible date over to another one.
  return date.month == month && date.day == day ? date : null;
}

String _dateText(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}'
    '${date.month.toString().padLeft(2, '0')}'
    '${date.day.toString().padLeft(2, '0')}';

final RegExp _decimal = RegExp(r'^\d+(\.\d+)?$');

const Map<String, PayBySquarePeriodicity> _periodicities =
    <String, PayBySquarePeriodicity>{
      'd': PayBySquarePeriodicity.daily,
      'w': PayBySquarePeriodicity.weekly,
      'b': PayBySquarePeriodicity.biweekly,
      'm': PayBySquarePeriodicity.monthly,
      'B': PayBySquarePeriodicity.bimonthly,
      'q': PayBySquarePeriodicity.quarterly,
      's': PayBySquarePeriodicity.semiannually,
      'a': PayBySquarePeriodicity.annually,
    };

/// The payment options classifier (Appendix A): a sum of these.
const int _paymentOrder = 1;
const int _standingOrder = 2;
const int _directDebit = 4;

/// Table 15 of the specifications, then the beneficiaries of every
/// payment at the end (Appendix E). `null` when a payment has no account,
/// an IBAN is wrong or an amount is no number.
PayBySquareContent? _deserialize(List<String> sequence) {
  final _Fields f = _Fields(sequence);
  final String? invoiceId = f.text();
  final int? paymentCount = f.count();
  if (paymentCount == null || paymentCount == 0) {
    return null;
  }
  final List<_Payment> payments = <_Payment>[];
  for (int p = 0; p < paymentCount; p++) {
    final int options = int.tryParse(f.next()) ?? _paymentOrder;
    final String? amount = f.text();
    final String currency = f.text()?.toUpperCase() ?? 'EUR';
    final DateTime? due = _date(f.text());
    final String? variableSymbol = f.text();
    final String? constantSymbol = f.text();
    final String? specificSymbol = f.text();
    final String? reference = f.text();
    final String? note = f.text();
    final int? accountCount = f.count();
    if (accountCount == null || accountCount == 0) {
      return null;
    }
    final List<PayBySquareAccount> accounts = <PayBySquareAccount>[];
    for (int a = 0; a < accountCount; a++) {
      final String iban = compactIban(f.next());
      if (!isValidIban(iban)) {
        return null;
      }
      accounts.add(PayBySquareAccount(iban, bic: f.text()?.toUpperCase()));
    }
    // The extensions are read whenever they are there, to keep the fields
    // after them in place, and kept when the options name them.
    PayBySquareStandingOrder? standingOrder;
    if (f.next() == '1') {
      final int? day = int.tryParse(f.next());
      final int monthSum = int.tryParse(f.next()) ?? 0;
      final PayBySquarePeriodicity? periodicity = _periodicities[f.next()];
      final DateTime? last = _date(f.text());
      if (options & _standingOrder != 0 && periodicity != null) {
        standingOrder = PayBySquareStandingOrder(
          periodicity: periodicity,
          day: day,
          months: Set<int>.unmodifiable(<int>{
            for (int m = 1; m <= 12; m++)
              if (monthSum & (1 << (m - 1)) != 0) m,
          }),
          lastDate: last,
        );
      }
    }
    PayBySquareDirectDebit? directDebit;
    if (f.next() == '1') {
      final PayBySquareDirectDebit debit = PayBySquareDirectDebit(
        sepa: f.next() == '1',
        recurrent: f.next() == '1',
        variableSymbol: f.text(),
        specificSymbol: f.text(),
        originatorsReference: f.text(),
        mandateId: f.text(),
        creditorId: f.text(),
        contractId: f.text(),
        maxAmount: f.text(),
        validUntil: _date(f.text()),
      );
      if (debit.maxAmount case final String max when !_decimal.hasMatch(max)) {
        return null;
      }
      if (options & _directDebit != 0) {
        directDebit = debit;
      }
    }
    if (amount != null && !_decimal.hasMatch(amount)) {
      return null;
    }
    payments.add((
      accounts: List<PayBySquareAccount>.unmodifiable(accounts),
      amount: amount,
      currency: currency,
      dueDate: due,
      variableSymbol: variableSymbol,
      constantSymbol: constantSymbol,
      specificSymbol: specificSymbol,
      reference: reference,
      note: note,
      standingOrder: standingOrder,
      directDebit: directDebit,
    ));
  }
  // Version 1.1 and later: the beneficiaries after all the payments
  // (Appendix E); a 1.0 code has none.
  final List<(String?, String?, String?)> beneficiaries =
      <(String?, String?, String?)>[
        for (int p = 0; p < paymentCount; p++) (f.text(), f.text(), f.text()),
      ];
  return PayBySquareContent(
    invoiceId: invoiceId,
    payments: List<PayBySquarePayment>.unmodifiable(<PayBySquarePayment>[
      for (final (int i, _Payment p) in payments.indexed)
        PayBySquarePayment(
          accounts: p.accounts,
          amount: p.amount,
          currency: p.currency,
          dueDate: p.dueDate,
          variableSymbol: p.variableSymbol,
          constantSymbol: p.constantSymbol,
          specificSymbol: p.specificSymbol,
          originatorsReference: p.reference,
          note: p.note,
          beneficiaryName: beneficiaries[i].$1,
          beneficiaryAddressLine1: beneficiaries[i].$2,
          beneficiaryAddressLine2: beneficiaries[i].$3,
          standingOrder: p.standingOrder,
          directDebit: p.directDebit,
        ),
    ]),
  );
}

typedef _Payment = ({
  List<PayBySquareAccount> accounts,
  String? amount,
  String currency,
  DateTime? dueDate,
  String? variableSymbol,
  String? constantSymbol,
  String? specificSymbol,
  String? reference,
  String? note,
  PayBySquareStandingOrder? standingOrder,
  PayBySquareDirectDebit? directDebit,
});

// --- Building --------------------------------------------------------------------

/// A field as written: trimmed, a tab (the separator) turned into a space
/// (3.8).
String _field(String? value) => (value ?? '').trim().replaceAll('\t', ' ');

String _flag(bool value) => value ? '1' : '0';

/// The field sequence of [c] (Table 15, Appendix E).
String _serialize(PayBySquareContent c) {
  final List<String> s = <String>[_field(c.invoiceId), '${c.payments.length}'];
  for (final PayBySquarePayment p in c.payments) {
    final PayBySquareStandingOrder? so = p.standingOrder;
    final PayBySquareDirectDebit? dd = p.directDebit;
    final int options =
        (so == null ? 0 : _standingOrder) | (dd == null ? 0 : _directDebit);
    s.addAll(<String>[
      '${options == 0 ? _paymentOrder : options}',
      _field(p.amount),
      _field(p.currency).toUpperCase(),
      if (p.dueDate case final DateTime d) _dateText(d) else '',
      _field(p.variableSymbol),
      _field(p.constantSymbol),
      _field(p.specificSymbol),
      _field(p.originatorsReference),
      _field(p.note),
      '${p.accounts.length}',
      for (final PayBySquareAccount a in p.accounts) ...<String>[
        compactIban(a.iban),
        _field(a.bic).toUpperCase(),
      ],
    ]);
    if (so == null) {
      s.add('0');
    } else {
      int months = 0;
      for (final int m in so.months) {
        months |= 1 << (m - 1);
      }
      s.addAll(<String>[
        '1',
        if (so.day case final int day) '$day' else '',
        if (months == 0) '' else '$months',
        _periodicities.entries
            .firstWhere(
              (MapEntry<String, PayBySquarePeriodicity> e) =>
                  e.value == so.periodicity,
            )
            .key,
        if (so.lastDate case final DateTime d) _dateText(d) else '',
      ]);
    }
    if (dd == null) {
      s.add('0');
    } else {
      s.addAll(<String>[
        '1',
        _flag(dd.sepa),
        _flag(dd.recurrent),
        _field(dd.variableSymbol),
        _field(dd.specificSymbol),
        _field(dd.originatorsReference),
        _field(dd.mandateId),
        _field(dd.creditorId),
        _field(dd.contractId),
        _field(dd.maxAmount),
        if (dd.validUntil case final DateTime d) _dateText(d) else '',
      ]);
    }
  }
  for (final PayBySquarePayment p in c.payments) {
    s.addAll(<String>[
      _field(p.beneficiaryName),
      _field(p.beneficiaryAddressLine1),
      _field(p.beneficiaryAddressLine2),
    ]);
  }
  return s.join('\t');
}

/// [PayBySquareContent.toPayload].
String buildPayBySquare(PayBySquareContent c) {
  checkIssues(validatePayBySquare(c));
  final Uint8List sequence = utf8.encode(_serialize(c));
  final int crc = _crc(sequence);
  final Uint8List data = Uint8List(4 + sequence.length)
    ..setAll(0, <int>[
      crc & 0xFF,
      (crc >> 8) & 0xFF,
      (crc >> 16) & 0xFF,
      (crc >> 24) & 0xFF,
    ])
    ..setAll(4, sequence);
  return base32hexEncode(<int>[
    _version, // PAY, version 1.2.0
    0x00, // document type PAY, reserved
    data.length & 0xFF,
    data.length >> 8,
    ...lzmaEncode(data),
  ]);
}

// --- Validation ------------------------------------------------------------------

final RegExp _bic = RegExp(r'^[A-Z]{6}[A-Z0-9]{2}([A-Z0-9]{3})?$');
final RegExp _amount = RegExp(r'^\d{1,12}(\.\d{1,8})?$');

ContentIssue? _tooLong(String field, String? value, int max, String what) {
  final String v = _field(value);
  return v.length > max
      ? ContentIssue(
          field,
          '$what is longer than $max characters',
          kind: ContentIssueKind.tooLong,
          limit: max,
        )
      : null;
}

ContentIssue? _symbol(String field, String? value, int digits, String what) {
  final String v = _field(value);
  return v.isNotEmpty && !RegExp('^\\d{1,$digits}\$').hasMatch(v)
      ? ContentIssue(field, '$what is up to $digits digits')
      : null;
}

ContentIssue? _amountIssue(String field, String? value, String what) {
  final String v = _field(value);
  return v.isNotEmpty && (!_amount.hasMatch(v) || v.length > 15)
      ? ContentIssue(field, '$what must be a number with a decimal point')
      : null;
}

/// [PayBySquareContent.validate].
List<ContentIssue> validatePayBySquare(PayBySquareContent c) {
  final List<ContentIssue> issues = <ContentIssue>[
    if (c.payments.isEmpty)
      const ContentIssue(
        'payments',
        'No payment',
        kind: ContentIssueKind.empty,
      ),
    ?_tooLong('invoiceId', c.invoiceId, 10, 'Invoice ID'),
  ];
  for (final PayBySquarePayment p in c.payments) {
    issues.addAll(_validatePayment(p));
  }
  if (issues.isEmpty && _serialize(c).length > _maxSequence) {
    issues.add(
      const ContentIssue(
        'payments',
        'The payments are longer than $_maxSequence characters',
        kind: ContentIssueKind.tooLong,
        limit: _maxSequence,
      ),
    );
  }
  return issues;
}

List<ContentIssue> _validatePayment(PayBySquarePayment p) {
  final PayBySquareStandingOrder? so = p.standingOrder;
  final PayBySquareDirectDebit? dd = p.directDebit;
  return <ContentIssue>[
    if (p.accounts.isEmpty)
      const ContentIssue(
        'accounts',
        'No account',
        kind: ContentIssueKind.empty,
      ),
    for (final PayBySquareAccount a in p.accounts) ...<ContentIssue>[
      if (compactIban(a.iban) case final String iban when !isValidIban(iban))
        ContentIssue(
          'iban',
          iban.isEmpty ? 'IBAN is empty' : 'Not a valid IBAN: ${a.iban}',
          kind: iban.isEmpty
              ? ContentIssueKind.empty
              : hasIbanShape(iban)
              ? ContentIssueKind.checksum
              : ContentIssueKind.invalid,
        ),
      if (orNull(_field(a.bic)) case final String bic
          when !_bic.hasMatch(bic.toUpperCase()))
        ContentIssue('bic', 'Not a BIC: $bic'),
    ],
    ?_amountIssue('amount', p.amount, 'Amount'),
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(_field(p.currency).toUpperCase()))
      const ContentIssue('currency', 'Currency must be a three-letter code'),
    ?_symbol('variableSymbol', p.variableSymbol, 10, 'Variable symbol'),
    ?_symbol('constantSymbol', p.constantSymbol, 4, 'Constant symbol'),
    ?_symbol('specificSymbol', p.specificSymbol, 10, 'Specific symbol'),
    ?_tooLong('originatorsReference', p.originatorsReference, 35, 'Reference'),
    ?_tooLong('note', p.note, 140, 'Note'),
    if (_field(p.beneficiaryName).isEmpty)
      const ContentIssue(
        'beneficiaryName',
        'Beneficiary name is empty',
        kind: ContentIssueKind.empty,
      ),
    ?_tooLong('beneficiaryName', p.beneficiaryName, 70, 'Beneficiary name'),
    ?_tooLong(
      'beneficiaryAddressLine1',
      p.beneficiaryAddressLine1,
      70,
      'Address',
    ),
    ?_tooLong(
      'beneficiaryAddressLine2',
      p.beneficiaryAddressLine2,
      70,
      'Address',
    ),
    if (so != null) ...<ContentIssue>[
      if (so.day case final int day when day < 1 || day > 31)
        const ContentIssue(
          'day',
          'Day must be 1 to 31',
          kind: ContentIssueKind.outOfRange,
        ),
      if (so.months.any((int m) => m < 1 || m > 12))
        const ContentIssue(
          'months',
          'Months are 1 to 12',
          kind: ContentIssueKind.outOfRange,
        ),
    ],
    if (dd != null) ...<ContentIssue>[
      ?_symbol('variableSymbol', dd.variableSymbol, 10, 'Variable symbol'),
      ?_symbol('specificSymbol', dd.specificSymbol, 10, 'Specific symbol'),
      ?_tooLong(
        'originatorsReference',
        dd.originatorsReference,
        35,
        'Reference',
      ),
      ?_tooLong('mandateId', dd.mandateId, 35, 'Mandate ID'),
      ?_tooLong('creditorId', dd.creditorId, 35, 'Creditor ID'),
      ?_tooLong('contractId', dd.contractId, 35, 'Contract ID'),
      ?_amountIssue('maxAmount', dd.maxAmount, 'Maximum amount'),
    ],
  ];
}
