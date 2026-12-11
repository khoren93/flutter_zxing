part of 'barcode_content.dart';

/// A Slovak payment code (PAY by square 1.2, the standard of the Slovak
/// Banking Association): one or more payments, each to one of a list of
/// accounts, compressed into letters and digits such as `0804Q000AEM9…`.
///
/// Parsed from versions 1.0 to 1.2 of the standard, written as 1.2, which
/// needs a [PayBySquarePayment.beneficiaryName]. The payload has no prefix
/// to recognise it by: it is a PAY by square code when it decompresses and
/// its CRC32 matches. The getters of [PaymentContent] are those of the
/// first payment and its first account.
///
/// ```dart
/// const PayBySquareContent pay = PayBySquareContent(
///   payments: <PayBySquarePayment>[
///     PayBySquarePayment(
///       accounts: <PayBySquareAccount>[
///         PayBySquareAccount('SK9611000000002918599669'),
///       ],
///       amount: '25.30',
///       variableSymbol: '2015001',
///       beneficiaryName: 'Kaviareň Lumen',
///     ),
///   ],
/// );
/// BarcodeView(pay.toPayload());
/// ```
final class PayBySquareContent extends PaymentContent {
  /// Creates a PAY by square code.
  const PayBySquareContent({required this.payments, this.invoiceId});

  /// The payments, at least one; banking apps offer each of them.
  final List<PayBySquarePayment> payments;

  /// The invoice the payments are for, up to 10 characters.
  final String? invoiceId;

  /// The first payment, or `null` when there is none.
  PayBySquarePayment? get payment => payments.firstOrNull;

  /// The first payment's [PayBySquarePayment.beneficiaryName].
  @override
  String? get payee => payment?.beneficiaryName;

  /// The IBAN of the first payment's first account, the default one.
  @override
  String? get account => payment?.accounts.firstOrNull?.iban;

  @override
  String? get amount => payment?.amount;

  @override
  String? get currency => payment?.currency;

  /// The first payment's [PayBySquarePayment.originatorsReference], else
  /// its variable symbol, else its note.
  @override
  String? get reference =>
      payment?.originatorsReference ?? payment?.variableSymbol ?? payment?.note;

  /// Version 1.2: the fields of every payment separated by tabs, after
  /// their CRC32, compressed with LZMA and written in base32hex, the letters
  /// and digits of a QR code's alphanumeric mode. At most 550 characters
  /// before compression.
  @override
  String toPayload() => buildPayBySquare(this);

  @override
  List<ContentIssue> validate() => validatePayBySquare(this);

  @override
  bool operator ==(Object other) =>
      other is PayBySquareContent &&
      other.invoiceId == invoiceId &&
      listEquals(other.payments, payments);

  @override
  int get hashCode => Object.hash(invoiceId, Object.hashAll(payments));

  @override
  String toString() =>
      'PayBySquareContent(${payee ?? account}, ${amount ?? '-'} $currency'
      '${payments.length > 1 ? ', ${payments.length} payments' : ''})';
}

/// One payment of a [PayBySquareContent]: a payment order, or with
/// [standingOrder] or [directDebit] the setup of one.
@immutable
final class PayBySquarePayment {
  /// Creates a payment.
  const PayBySquarePayment({
    required this.accounts,
    this.amount,
    this.currency = 'EUR',
    this.dueDate,
    this.variableSymbol,
    this.constantSymbol,
    this.specificSymbol,
    this.originatorsReference,
    this.note,
    this.beneficiaryName,
    this.beneficiaryAddressLine1,
    this.beneficiaryAddressLine2,
    this.standingOrder,
    this.directDebit,
  });

  /// The accounts the payment may go to, at least one; the first is the
  /// default, and a banking app may pick one at its own bank instead.
  final List<PayBySquareAccount> accounts;

  /// The amount in [currency], with a decimal point (`'25.30'`), or `null`
  /// for the payer to fill in. Up to 15 characters.
  final String? amount;

  /// The ISO 4217 code of the currency; `EUR` when the code gives none.
  final String currency;

  /// When the payment is due, at local midnight; the first payment of a
  /// standing order, the start of a direct debit.
  final DateTime? dueDate;

  /// The variable symbol, up to 10 digits.
  final String? variableSymbol;

  /// The constant symbol, up to 4 digits.
  final String? constantSymbol;

  /// The specific symbol, up to 10 digits.
  final String? specificSymbol;

  /// The SEPA reference (end-to-end ID), up to 35 characters; used
  /// instead of the symbols.
  final String? originatorsReference;

  /// A note for the payer, up to 140 characters.
  final String? note;

  /// Who is paid, up to 70 characters; needed to build a code.
  final String? beneficiaryName;

  /// The first line of the beneficiary's address, up to 70 characters.
  final String? beneficiaryAddressLine1;

  /// The second line of the beneficiary's address, up to 70 characters.
  final String? beneficiaryAddressLine2;

  /// When the code sets up a standing order of this payment.
  final PayBySquareStandingOrder? standingOrder;

  /// When the code sets up a direct debit.
  final PayBySquareDirectDebit? directDebit;

  @override
  bool operator ==(Object other) =>
      other is PayBySquarePayment &&
      listEquals(other.accounts, accounts) &&
      other.amount == amount &&
      other.currency == currency &&
      other.dueDate == dueDate &&
      other.variableSymbol == variableSymbol &&
      other.constantSymbol == constantSymbol &&
      other.specificSymbol == specificSymbol &&
      other.originatorsReference == originatorsReference &&
      other.note == note &&
      other.beneficiaryName == beneficiaryName &&
      other.beneficiaryAddressLine1 == beneficiaryAddressLine1 &&
      other.beneficiaryAddressLine2 == beneficiaryAddressLine2 &&
      other.standingOrder == standingOrder &&
      other.directDebit == directDebit;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(accounts),
    amount,
    currency,
    dueDate,
    variableSymbol,
    constantSymbol,
    specificSymbol,
    originatorsReference,
    note,
    beneficiaryName,
    beneficiaryAddressLine1,
    beneficiaryAddressLine2,
    standingOrder,
    directDebit,
  );

  @override
  String toString() =>
      'PayBySquarePayment(${accounts.firstOrNull?.iban}, '
      '${amount ?? '-'} $currency)';
}

/// An account of a [PayBySquarePayment].
@immutable
final class PayBySquareAccount {
  /// Creates an account.
  const PayBySquareAccount(this.iban, {this.bic});

  /// The IBAN, without spaces.
  final String iban;

  /// The bank's BIC, 8 or 11 characters.
  final String? bic;

  @override
  bool operator ==(Object other) =>
      other is PayBySquareAccount && other.iban == iban && other.bic == bic;

  @override
  int get hashCode => Object.hash(iban, bic);

  @override
  String toString() =>
      'PayBySquareAccount($iban${bic == null ? '' : ', $bic'})';
}

/// How often a [PayBySquareStandingOrder] pays.
enum PayBySquarePeriodicity {
  /// Every day (`d`).
  daily,

  /// Every week (`w`).
  weekly,

  /// Every two weeks (`b`).
  biweekly,

  /// Every month (`m`).
  monthly,

  /// Every two months (`B`).
  bimonthly,

  /// Every three months (`q`).
  quarterly,

  /// Twice a year (`s`).
  semiannually,

  /// Once a year (`a`).
  annually,
}

/// A standing order: a [PayBySquarePayment] repeated, the first one on its
/// [PayBySquarePayment.dueDate].
@immutable
final class PayBySquareStandingOrder {
  /// Creates a standing order.
  const PayBySquareStandingOrder({
    required this.periodicity,
    this.day,
    this.months = const <int>{},
    this.lastDate,
  });

  /// How often it pays.
  final PayBySquarePeriodicity periodicity;

  /// The day it pays on: of the month (1–31), or of the week (1 Monday to
  /// 7 Sunday) when weekly or biweekly.
  final int? day;

  /// The months it pays in, 1 (January) to 12; empty for every month.
  final Set<int> months;

  /// The day of the last payment.
  final DateTime? lastDate;

  @override
  bool operator ==(Object other) =>
      other is PayBySquareStandingOrder &&
      other.periodicity == periodicity &&
      other.day == day &&
      setEquals(other.months, months) &&
      other.lastDate == lastDate;

  @override
  int get hashCode =>
      Object.hash(periodicity, day, Object.hashAllUnordered(months), lastDate);

  @override
  String toString() => 'PayBySquareStandingOrder(${periodicity.name})';
}

/// A direct debit the payer allows: the beneficiary collects the payment.
@immutable
final class PayBySquareDirectDebit {
  /// Creates a direct debit.
  const PayBySquareDirectDebit({
    this.sepa = false,
    this.recurrent = false,
    this.variableSymbol,
    this.specificSymbol,
    this.originatorsReference,
    this.mandateId,
    this.creditorId,
    this.contractId,
    this.maxAmount,
    this.validUntil,
  });

  /// Whether it is a SEPA direct debit, identified by [mandateId] and
  /// [creditorId]; otherwise by the symbols or [originatorsReference].
  final bool sepa;

  /// Whether it repeats until cancelled, rather than once.
  final bool recurrent;

  /// The variable symbol of the debit, up to 10 digits.
  final String? variableSymbol;

  /// The specific symbol of the debit, up to 10 digits.
  final String? specificSymbol;

  /// The SEPA reference of the debit, up to 35 characters.
  final String? originatorsReference;

  /// The SEPA mandate ID, up to 35 characters.
  final String? mandateId;

  /// The SEPA creditor ID, up to 35 characters.
  final String? creditorId;

  /// The contract between the payer and the beneficiary, up to 35
  /// characters.
  final String? contractId;

  /// The most one debit may take, with a decimal point.
  final String? maxAmount;

  /// The day after which the debit ends.
  final DateTime? validUntil;

  @override
  bool operator ==(Object other) =>
      other is PayBySquareDirectDebit &&
      other.sepa == sepa &&
      other.recurrent == recurrent &&
      other.variableSymbol == variableSymbol &&
      other.specificSymbol == specificSymbol &&
      other.originatorsReference == originatorsReference &&
      other.mandateId == mandateId &&
      other.creditorId == creditorId &&
      other.contractId == contractId &&
      other.maxAmount == maxAmount &&
      other.validUntil == validUntil;

  @override
  int get hashCode => Object.hash(
    sepa,
    recurrent,
    variableSymbol,
    specificSymbol,
    originatorsReference,
    mandateId,
    creditorId,
    contractId,
    maxAmount,
    validUntil,
  );

  @override
  String toString() =>
      'PayBySquareDirectDebit(${sepa ? 'SEPA' : 'other'}, '
      '${recurrent ? 'recurrent' : 'one-off'})';
}
