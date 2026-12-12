import 'package:flutter_zxing/scanner.dart';

import '../../app/l10n.dart';
import '../../ui/icons.dart';

/// The groups of the kinds list (board ZxsCreateKinds).
enum CreateGroup { everyday, payments, accounts, products, anyData }

/// What a code can be made of: every kind of content the library builds,
/// and plain data in any format. Boarding passes, driver's licences and
/// smart home codes are only read: airlines, states and makers issue them.
enum CreateKind {
  link(CreateGroup.everyday, ZxIcons.link),
  text(CreateGroup.everyday, ZxIcons.text),
  wifi(CreateGroup.everyday, ZxIcons.wifi),
  contact(CreateGroup.everyday, ZxIcons.user),
  email(CreateGroup.everyday, ZxIcons.mail),
  phone(CreateGroup.everyday, ZxIcons.phone),
  sms(CreateGroup.everyday, ZxIcons.msg),
  geo(CreateGroup.everyday, ZxIcons.pin),
  event(CreateGroup.everyday, ZxIcons.calendar),
  sepa(CreateGroup.payments, ZxIcons.wallet),
  swiss(CreateGroup.payments, ZxIcons.card),
  upi(CreateGroup.payments, ZxIcons.coin),
  pix(CreateGroup.payments, ZxIcons.card),
  spayd(CreateGroup.payments, ZxIcons.wallet),
  gost(CreateGroup.payments, ZxIcons.wallet),
  otp(CreateGroup.accounts, ZxIcons.key),
  esim(CreateGroup.accounts, ZxIcons.sim),
  crypto(CreateGroup.accounts, ZxIcons.coin),
  wifiDpp(CreateGroup.accounts, ZxIcons.device),
  product(CreateGroup.products, ZxIcons.box),
  gs1(CreateGroup.products, ZxIcons.tag),
  vin(CreateGroup.products, ZxIcons.car),
  anyFormat(CreateGroup.anyData, ZxIcons.qr),
  file(CreateGroup.anyData, ZxIcons.file);

  const CreateKind(this.group, this.icon);

  final CreateGroup group;
  final ScannerIconData icon;

  /// A payment scheme: one of the Payment kind's schemes.
  bool get isPayment => group == CreateGroup.payments;

  /// The formats the kind can be drawn in; the first is the default.
  List<BarcodeFormat> get formats => switch (this) {
    // The schemes name the format: EPC 069-12, the Swiss Payment
    // Standards, NPCI, the BCB, ČBA and ГОСТ Р 56042 all print QR codes.
    sepa ||
    swiss ||
    upi ||
    pix ||
    spayd ||
    gost => const <BarcodeFormat>[BarcodeFormat.qrCode],
    product => const <BarcodeFormat>[
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.isbn,
    ],
    gs1 => const <BarcodeFormat>[
      BarcodeFormat.dataMatrix,
      BarcodeFormat.qrCode,
      BarcodeFormat.code128,
      BarcodeFormat.dataBarExpanded,
    ],
    vin => const <BarcodeFormat>[
      BarcodeFormat.code39,
      BarcodeFormat.qrCode,
      BarcodeFormat.dataMatrix,
    ],
    file => const <BarcodeFormat>[
      BarcodeFormat.qrCode,
      BarcodeFormat.dataMatrix,
      BarcodeFormat.aztec,
      BarcodeFormat.pdf417,
    ],
    anyFormat => writableFormats,
    text => textFormats,
    _ => anyTextFormats,
  };

  /// The format menu ends with "More formats…", which opens [anyFormat]
  /// with the same text. Not for a payment, whose scheme names the format,
  /// GS1 data, whose meaning a plain text would lose, a file, or Any
  /// format itself.
  bool get offersMoreFormats =>
      !isPayment && this != gs1 && this != file && this != anyFormat;
}

/// The formats that hold any text: a link, a network, a card.
const List<BarcodeFormat> anyTextFormats = <BarcodeFormat>[
  BarcodeFormat.qrCode,
  BarcodeFormat.dataMatrix,
  BarcodeFormat.aztec,
  BarcodeFormat.pdf417,
  BarcodeFormat.microQrCode,
  BarcodeFormat.rmqrCode,
];

/// The barcodes that hold text, if a short one or in a restricted set of
/// characters: plain text may be drawn in them. A link, a network or a
/// card keeps to 2D codes, which phones' cameras act on; any of them can
/// still go into a barcode through Any format.
const List<BarcodeFormat> textBarcodes = <BarcodeFormat>[
  BarcodeFormat.code128,
  BarcodeFormat.code39,
  BarcodeFormat.code39Extended,
  BarcodeFormat.code93,
  BarcodeFormat.codabar,
  BarcodeFormat.telepen,
];

/// The formats of plain text: the 2D codes that hold text, then the
/// barcodes that do.
const List<BarcodeFormat> textFormats = <BarcodeFormat>[
  ...anyTextFormats,
  BarcodeFormat.compactPdf417,
  BarcodeFormat.microPdf417,
  ...textBarcodes,
];

/// Every format the library writes, once each: the generic names that
/// only stand for a family (EAN/UPC, DataBar) are left out.
final List<BarcodeFormat> writableFormats = <BarcodeFormat>[
  for (final BarcodeFormat f in BarcodeFormat.values)
    if (f.canWrite &&
        f != BarcodeFormat.eanUpc &&
        f != BarcodeFormat.dataBar &&
        f != BarcodeFormat.aztecCode &&
        f != BarcodeFormat.qrCodeModel2 &&
        f != BarcodeFormat.code39Standard &&
        // Telepen picks its mode from the data, as the library's own list.
        f != BarcodeFormat.telepenAlpha &&
        f != BarcodeFormat.telepenNumeric)
      f,
];

/// The kinds the Create tab offers first (board ZxsCreateHome).
const List<CreateKind> frequentKinds = <CreateKind>[
  CreateKind.text,
  CreateKind.link,
  CreateKind.wifi,
  CreateKind.contact,
  CreateKind.email,
  CreateKind.phone,
  CreateKind.sms,
  CreateKind.sepa,
  CreateKind.event,
  CreateKind.geo,
  CreateKind.product,
];

/// The name of [kind] in lists and as the form's title.
String kindName(AppLocalizations l, CreateKind kind) => switch (kind) {
  CreateKind.link => l.createKindLink,
  CreateKind.text => l.createKindText,
  CreateKind.wifi => l.createKindWifi,
  CreateKind.contact => l.createKindContact,
  CreateKind.email => l.createKindEmail,
  CreateKind.phone => l.createKindPhone,
  CreateKind.sms => l.createKindSms,
  CreateKind.geo => l.createKindGeo,
  CreateKind.event => l.createKindEvent,
  CreateKind.sepa => l.createKindSepa,
  CreateKind.swiss => l.createKindSwiss,
  CreateKind.upi => l.createKindUpi,
  CreateKind.pix => l.createKindPix,
  CreateKind.spayd => l.createKindSpayd,
  CreateKind.gost => l.createKindGost,
  CreateKind.otp => l.createKindOtp,
  CreateKind.esim => l.createKindEsim,
  CreateKind.crypto => l.createKindCrypto,
  CreateKind.wifiDpp => l.createKindWifiDpp,
  CreateKind.product => l.createKindProduct,
  CreateKind.gs1 => l.createKindGs1,
  CreateKind.vin => l.createKindVin,
  CreateKind.anyFormat => l.createKindAnyFormat,
  CreateKind.file => l.createKindFile,
};

/// The short name of [kind] on the tiles of the Create tab: the payment
/// kinds are one tile, "Payment".
String tileName(AppLocalizations l, CreateKind kind) =>
    kind.isPayment ? l.createKindPayment : kindName(l, kind);

/// The name of [group] above its kinds.
String groupName(AppLocalizations l, CreateGroup group) => switch (group) {
  CreateGroup.everyday => l.createGroupEveryday,
  CreateGroup.payments => l.createGroupPayments,
  CreateGroup.accounts => l.createGroupAccounts,
  CreateGroup.products => l.createGroupProducts,
  CreateGroup.anyData => l.createGroupAnyData,
};
