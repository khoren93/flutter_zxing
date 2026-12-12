import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/content.dart';
import 'package:zxscanner/features/create/create_draft.dart';
import 'package:zxscanner/features/create/create_kinds.dart';
import 'package:zxscanner/features/create/scanned_draft.dart';

import '../result/support.dart' show code;
import 'samples.dart';

/// A code of [text] as the engine reads it.
Barcode _read(
  String text, {
  BarcodeFormat format = BarcodeFormat.qrCode,
  BarcodeContentType type = BarcodeContentType.text,
  List<int>? bytes,
}) => code(text, format: format, type: type, bytes: bytes);

CreateDraft? _copy(Barcode barcode) =>
    draftOfScan(barcode, now: DateTime(2027, 3, 14, 9));

void main() {
  test('a code made in Create is copied back into its own form', () {
    for (final MapEntry<CreateKind, (CreateDraft, Type?)> e
        in validSamples.entries) {
      final CreateKind kind = e.key;
      // A one-time password is never copied; a file and GS1 data are read
      // differently (below); any data is read back as what it holds.
      if (kind == CreateKind.otp ||
          kind == CreateKind.file ||
          kind == CreateKind.gs1 ||
          kind == CreateKind.anyFormat) {
        continue;
      }
      final CreateDraft draft = e.value.$1;
      final DraftBuild built = buildDraft(draft);
      // The engine reads a product's number with its check digit.
      final String read = kind == CreateKind.product
          ? '4006381333931'
          : built.payload!;
      final CreateDraft? copy = _copy(_read(read, format: draft.format));
      expect(copy?.kind, kind, reason: kind.name);
      expect(copy!.format, draft.format, reason: kind.name);
      expect(buildDraft(copy).payload, read, reason: kind.name);
    }
  });

  test('a link to a service names the service and what it opens', () {
    final CreateDraft copy = _copy(_read('https://www.instagram.com/lagoon'))!;
    expect(copy.kind, CreateKind.link);
    expect(copy.value('linkTo'), 'service');
    expect(copy.value('service'), 'instagram');
    expect(copy.value('value'), 'lagoon');
    expect(buildDraft(copy).payload, 'https://www.instagram.com/lagoon');

    final CreateDraft chat = _copy(_read('https://wa.me/37491234567'))!;
    expect(chat.value('service'), 'whatsApp');
    expect(chat.value('value'), '37491234567');

    // An address of the service Create would not write keeps it whole.
    final CreateDraft other = _copy(
      _read('https://www.instagram.com/p/C0de/?igsh=1'),
    )!;
    expect(other.value('linkTo'), 'service');
    expect(
      buildDraft(other).payload,
      'https://www.instagram.com/p/C0de/?igsh=1',
    );

    final CreateDraft site = _copy(_read('https://example.com/menu'))!;
    expect(site.value('linkTo'), 'website');
    expect(site.value('url'), 'https://example.com/menu');
  });

  test('a contact keeps its card format; Wi‑Fi its security', () {
    final CreateDraft me = _copy(
      _read('MECARD:N:Ohanyan,Lilit;TEL:+37491234567;;'),
    )!;
    expect(me.kind, CreateKind.contact);
    expect(me.value('cardFormat'), 'mecard');
    expect(me.value('phones'), '91 234567');
    expect(me.value('phonesCountry'), 'AM');

    final CreateDraft open = _copy(_read('WIFI:S:Lobby;T:nopass;;'))!;
    expect(open.value('security'), 'none');
    final CreateDraft wpa3 = _copy(_read('WIFI:S:Lab;T:SAE;P:secret-24;;'))!;
    expect(wpa3.value('security'), 'wpa');
    expect(wpa3.value('password'), 'secret-24');
  });

  test('a product keeps its format', () {
    final CreateDraft ean8 = _copy(
      _read('96385074', format: BarcodeFormat.ean8),
    )!;
    expect(ean8.kind, CreateKind.product);
    expect(ean8.format, BarcodeFormat.ean8);
    expect(ean8.value('number'), '96385074');
    expect(buildDraft(ean8).ok, isTrue);
  });

  test('GS1 data takes its elements', () {
    final CreateDraft copy = _copy(
      _read(
        '(01)09501101530003(17)271231(10)AB-12',
        format: BarcodeFormat.dataMatrix,
        type: BarcodeContentType.gs1,
      ),
    )!;
    expect(copy.kind, CreateKind.gs1);
    expect(copy.format, BarcodeFormat.dataMatrix);
    expect(copy.value('01'), '09501101530003');
    expect(copy.value('17'), '271231');
    expect(copy.value('10'), 'AB-12');
  });

  test('what Create cannot make is its text', () {
    // A boarding pass: Text in its own format.
    const String pass =
        'M1DESMARAIS/LUC       EABC123 YULFRAAC 0834 326J001A0025 100';
    final CreateDraft boarding = _copy(
      _read(pass, format: BarcodeFormat.pdf417),
    )!;
    expect(boarding.kind, CreateKind.text);
    expect(boarding.format, BarcodeFormat.pdf417);
    expect(boarding.value('text'), pass);

    // Text in a format that holds only some: that format, as data.
    final CreateDraft label = _copy(
      _read('LOT-42', format: BarcodeFormat.code128),
    )!;
    expect(label.kind, CreateKind.anyFormat);
    expect(label.format, BarcodeFormat.code128);
    expect(label.value('data'), 'LOT-42');
  });

  test('binary data is a file', () {
    final CreateDraft copy = _copy(
      _read('', type: BarcodeContentType.binary, bytes: <int>[0, 255, 16, 128]),
    )!;
    expect(copy.kind, CreateKind.file);
    expect(copy.bytes, <int>[0, 255, 16, 128]);
    expect(buildDraft(copy).ok, isTrue);
  });

  test('a one-time password and empty text are not copied', () {
    expect(
      _copy(
        _read('otpauth://totp/Example:ann@example.com?secret=JBSWY3DPEHPK3PXP'),
      ),
      isNull,
    );
    expect(_copy(_read('  ')), isNull);
  });
}
