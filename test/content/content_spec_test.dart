// What the parsers accept and the builders write, held to the specification
// of each format. Every case that a parser accepts must build again.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';

List<String> _messages(BarcodeContent c) =>
    c.validate().map((ContentIssue i) => i.message).toList();

void main() {
  group('contact web addresses', () {
    test('a contact keeps http and https addresses only', () {
      for (final String text in <String>[
        'BEGIN:VCARD\nVERSION:3.0\nFN:A\nURL:javascript:alert(1)\nEND:VCARD',
        'MECARD:N:A;URL:file:///etc/passwd;;',
        r'MECARD:N:A;URL:intent://scan/#Intent\;end;;',
      ]) {
        final BarcodeContent c = BarcodeContent.parseText(text);
        expect(c, isA<ContactContent>(), reason: text);
        expect((c as ContactContent).urls, isEmpty, reason: text);
      }
      final ContactContent c =
          BarcodeContent.parseText(
                'BEGIN:VCARD\nVERSION:3.0\nFN:A\nURL:example.com/a\nEND:VCARD',
              )
              as ContactContent;
      expect(c.urls, <Uri>[Uri.parse('https://example.com/a')]);
    });

    test('validate reports an address that is no web address', () {
      final ContactContent c = ContactContent(
        name: 'A',
        urls: <Uri>[Uri.parse('javascript:alert(1)')],
      );
      expect(
        _messages(c),
        contains('Only http and https addresses are web links'),
      );
      expect(() => c.toPayload(), throwsArgumentError);
    });
  });

  group('addresses that are no address even with https://', () {
    test('validate reports them instead of throwing', () {
      for (final String text in <String>['a@b@c.com', 'john@@example.com']) {
        final UrlContent url = UrlContent(Uri.parse(text));
        expect(url.validate(), hasLength(1), reason: text);
        expect(url.uri, isNull, reason: text);
        expect(() => url.toPayload(), throwsArgumentError, reason: text);

        final ContactContent contact = ContactContent(
          name: 'A',
          urls: <Uri>[Uri.parse(text)],
        );
        expect(contact.validate(), hasLength(1), reason: text);
        expect(() => contact.toPayload(), throwsArgumentError, reason: text);
      }
    });
  });

  group('numbers and addresses parse only when they build', () {
    test('tel: with pauses and an extension (RFC 3966 §5.1.5) has a link', () {
      for (final String text in <String>[
        'tel:+12125551234,,123',
        'tel:+1-212-555-1234;ext=12',
        'tel:+12125551234;123',
      ]) {
        final BarcodeContent c = BarcodeContent.parseText(text);
        expect(c, isA<PhoneContent>(), reason: text);
        expect(c.validate(), isEmpty, reason: text);
        expect(c.uri, isNotNull, reason: text);
        final String payload = c.toPayload();
        expect(
          BarcodeContent.parseText(payload).toPayload(),
          payload,
          reason: text,
        );
      }
    });

    test('letters are not in RFC 3966: tel:1-800-FLOWERS is text', () {
      expect(BarcodeContent.parseText('tel:1-800-FLOWERS'), isA<TextContent>());
    });

    test('an extension is for calls, not for SMS', () {
      expect(
        const SmsContent(number: '+12125551234;ext=1').validate(),
        isNotEmpty,
      );
    });

    test('SMSTO: holds the numbers sms: does', () {
      expect(BarcodeContent.parseText('SMSTO:hello world'), isA<TextContent>());
      expect(
        BarcodeContent.parseText('SMSTO:+1555,+1666:Hi'),
        const SmsContent(number: '+1555,+1666', message: 'Hi'),
      );
    });

    test('MATMSG: holds the address mailto: does (RFC 6068)', () {
      expect(
        BarcodeContent.parseText('MATMSG:TO:not an email;;'),
        isA<TextContent>(),
      );
      expect(
        BarcodeContent.parseText('MATMSG:TO:;SUB:Hi;;'),
        const EmailContent(address: '', subject: 'Hi'),
      );
    });

    test('otpauth: digits are 6 to 8 (Key Uri Format: 6 or 8)', () {
      const String uri = 'otpauth://totp/a?secret=JBSWY3DPEHPK3PXP&digits=';
      expect(BarcodeContent.parseText('${uri}10'), isA<TextContent>());
      expect(BarcodeContent.parseText('${uri}4'), isA<TextContent>());
      final BarcodeContent eight = BarcodeContent.parseText('${uri}8');
      expect(eight, isA<OtpContent>());
      expect(eight.uri, isNotNull);
    });
  });

  group('payment checksums: a wrong one is text', () {
    const String iban = 'DE89370400440532013000';

    test('EPC: line 10 is an ISO 11649 reference (EPC069-12)', () {
      const String head = 'BCD\n002\n1\nSCT\n\nName\n$iban\nEUR1\n\n';
      expect(BarcodeContent.parseText('${head}RF00123'), isA<TextContent>());
      final BarcodeContent ok = BarcodeContent.parseText(
        '${head}RF18539007547034',
      );
      expect(ok, isA<EpcPaymentContent>());
      expect(BarcodeContent.parseText(ok.toPayload()), ok);
    });

    test('SPAYD: CRC32 of the canonical form, when present (SPAYD 1.0)', () {
      const String fields =
          'ACC:CZ6508000000192000145399*AM:450.00*CC:CZK*MSG:PLATBA';
      expect(
        BarcodeContent.parseText('SPD*1.0*$fields*CRC32:C0E0909C'),
        isA<SpaydPaymentContent>(),
      );
      expect(
        BarcodeContent.parseText(
          'SPD*1.0*CRC32:C0E0909C*MSG:PLATBA*CC:CZK*'
          'AM:450.00*ACC:CZ6508000000192000145399',
        ),
        isA<SpaydPaymentContent>(),
      );
      expect(
        BarcodeContent.parseText('SPD*1.0*$fields*CRC32:00000000'),
        isA<TextContent>(),
      );
      expect(
        BarcodeContent.parseText('SPD*1.0*$fields'),
        isA<SpaydPaymentContent>(),
      );
    });
  });

  group('EMVCo merchant-presented QR', () {
    Map<String, String> fields(String amount) => <String, String>{
      '00': '01',
      '26': '0011example.kw',
      '52': '0000',
      '53': '414',
      '54': amount,
      '58': 'KW',
      '59': 'Shop',
      '60': 'Kuwait',
    };

    test('amount (54) has the places of its currency (EMV QRCPS MPM)', () {
      for (final String amount in <String>['1.500', '1.', '12', '0.25']) {
        final EmvPaymentContent c = EmvPaymentContent(fields(amount));
        expect(c.validate(), isEmpty, reason: amount);
        expect(BarcodeContent.parseText(c.toPayload()), c, reason: amount);
      }
      for (final String amount in <String>['.', '1,5', '1.2.3', '-1']) {
        expect(
          EmvPaymentContent(fields(amount)).validate(),
          isNotEmpty,
          reason: amount,
        );
      }
    });

    test('merchant name (59) and city (60) are ASCII (ans)', () {
      final EmvPaymentContent accents = EmvPaymentContent.pix(
        key: 'a@b.com',
        name: 'Fulânô',
        city: 'São Paulo',
      );
      expect(accents.validate(), hasLength(2));
      expect(
        EmvPaymentContent.pix(
          key: 'a@b.com',
          name: 'Fulano',
          city: 'Sao Paulo',
        ).validate(),
        isEmpty,
      );
    });
  });

  group('charsets the data names', () {
    Barcode barcode(String text, List<int> bytes) => Barcode(
      format: BarcodeFormat.qrCode,
      text: text,
      bytes: Uint8List.fromList(bytes),
      position: const BarcodePosition(
        topLeft: Offset.zero,
        topRight: Offset.zero,
        bottomRight: Offset.zero,
        bottomLeft: Offset.zero,
      ),
    );

    test('EPC line 3: 1 is UTF-8 (EPC069-12)', () {
      const String text =
          'BCD\n002\n1\nSCT\n\nZoë Müller\nDE89370400440532013000\nEUR1';
      final List<int> bytes = utf8.encode(text);
      // A reader without an ECI that guessed Latin-1.
      final EpcPaymentContent epc =
          barcode(latin1.decode(bytes), bytes).content as EpcPaymentContent;
      expect(epc.name, 'Zoë Müller');
    });

    test('EPC line 3: 2 is ISO 8859-1 (EPC069-12)', () {
      const String text =
          'BCD\n002\n2\nSCT\n\nZoë Müller\nDE89370400440532013000\nEUR1';
      final List<int> bytes = latin1.encode(text);
      // A reader that guessed UTF-8 and replaced the bytes it could not read.
      final EpcPaymentContent epc =
          barcode(utf8.decode(bytes, allowMalformed: true), bytes).content
              as EpcPaymentContent;
      expect(epc.name, 'Zoë Müller');
    });

    // Lines 3 to 8 name ISO 8859-2, -4, -5, -7, -10 and -15: the name in
    // each, in bytes of that set, as read by a reader that guessed Latin-1.
    for (final (String line3, String name, List<int> nameBytes)
        in <(String, String, List<int>)>[
          (
            '3',
            'Łukasz Żółć',
            <int>[
              0xA3,
              0x75,
              0x6B,
              0x61,
              0x73,
              0x7A,
              0x20,
              0xAF,
              0xF3,
              0xB3,
              0xE6,
            ],
          ),
          (
            '4',
            'Ģirts Ķēniņš',
            <int>[
              0xAB,
              0x69,
              0x72,
              0x74,
              0x73,
              0x20,
              0xD3,
              0xBA,
              0x6E,
              0x69,
              0xF1, //
              0xB9,
            ],
          ),
          (
            '5',
            'Иван Петров',
            <int>[
              0xB8,
              0xD2,
              0xD0,
              0xDD,
              0x20,
              0xBF,
              0xD5,
              0xE2,
              0xE0,
              0xDE,
              0xD2,
            ],
          ),
          (
            '6',
            'Γιώργος Παπαδόπουλος',
            <int>[
              0xC3,
              0xE9,
              0xFE,
              0xF1,
              0xE3,
              0xEF,
              0xF2,
              0x20,
              0xD0,
              0xE1,
              0xF0, //
              0xE1, 0xE4, 0xFC, 0xF0, 0xEF, 0xF5, 0xEB, 0xEF, 0xF2,
            ],
          ),
          (
            '7',
            'Ánde Ŋiillas Þór',
            <int>[
              0xC1,
              0x6E,
              0x64,
              0x65,
              0x20,
              0xAF,
              0x69,
              0x69,
              0x6C,
              0x6C,
              0x61, //
              0x73, 0x20, 0xDE, 0xF3, 0x72,
            ],
          ),
          (
            '8',
            'Šárka Œuvre Žák',
            <int>[
              0xA6,
              0xE1,
              0x72,
              0x6B,
              0x61,
              0x20,
              0xBC,
              0x75,
              0x76,
              0x72,
              0x65, //
              0x20, 0xB4, 0xE1, 0x6B,
            ],
          ),
        ]) {
      test('EPC line 3: $line3 is its ISO 8859 part (EPC069-12)', () {
        final List<int> bytes = <int>[
          ...ascii.encode('BCD\n002\n$line3\nSCT\n\n'),
          ...nameBytes,
          ...ascii.encode('\nDE89370400440532013000\nEUR1'),
        ];
        final EpcPaymentContent epc =
            barcode(latin1.decode(bytes), bytes).content as EpcPaymentContent;
        expect(epc.name, name);
      });
    }

    test('vCard 2.1 quoted-printable in CHARSET=WINDOWS-1251 (2.1.5)', () {
      final ContactContent c =
          BarcodeContent.parseText(
                'BEGIN:VCARD\nVERSION:2.1\n'
                'N;CHARSET=WINDOWS-1251;ENCODING=QUOTED-PRINTABLE:=C8=E2=E0=ED\n'
                'END:VCARD',
              )
              as ContactContent;
      expect(c.name, 'Иван');
    });
  });

  test('sms: with &body= (iOS form, not RFC 5724) is an SMS', () {
    expect(
      BarcodeContent.parseText('sms:+15105550101&body=hello%20there'),
      const SmsContent(number: '+15105550101', message: 'hello there'),
    );
    expect(
      BarcodeContent.parseText('sms:+15105550101?body=hello'),
      const SmsContent(number: '+15105550101', message: 'hello'),
    );
  });

  group('Matter onboarding payloads (Matter Core 5.1.3)', () {
    const String one = 'MT:Y.K9042C00KA0648G00';

    test('several payloads after one MT: give the first', () {
      final SmartHomeContent first =
          BarcodeContent.parseText(one) as SmartHomeContent;
      final SmartHomeContent both =
          BarcodeContent.parseText('$one*Y.K9042C00KA0648G00')
              as SmartHomeContent;
      expect(both.setupCode, first.setupCode);
      expect(both.vendorId, first.vendorId);
      expect(both.discriminator, first.discriminator);
    });

    test('a Base38 chunk over 3 bytes is not a payload', () {
      // `MLBB8` is `Y.K90` plus 2^24: the same low three bytes.
      expect(
        BarcodeContent.parseText('MT:MLBB8${one.substring(8)}'),
        isA<TextContent>(),
      );
    });
  });

  group('GS1 element values (General Specifications 3.2–3.7, 7.9.1)', () {
    List<String> issues(Map<String, String> elements) =>
        _messages(Gs1Content(elements));

    test('numeric identifiers hold digits', () {
      expect(issues(<String, String>{'01': 'ABCDEFGHIJKLMN'}), <String>[
        '(01) must be digits',
      ]);
      expect(issues(<String, String>{'3103': '00012A'}), <String>[
        '(3103) must be digits',
      ]);
    });

    test('SSCC, GTIN and GLN have a mod 10 check digit', () {
      expect(issues(<String, String>{'01': '09501101530004'}), <String>[
        '(01) check digit is wrong',
      ]);
      expect(issues(<String, String>{'01': '09501101530003'}), isEmpty);
      expect(issues(<String, String>{'00': '106141411234567897'}), isEmpty);
      expect(issues(<String, String>{'414': '9501101020917'}), isEmpty);
    });

    test('dates are YYMMDD, day 00 allowed', () {
      expect(issues(<String, String>{'17': '991399'}), <String>[
        '(17) must be a date, YYMMDD',
      ]);
      expect(issues(<String, String>{'17': '270100'}), isEmpty);
    });

    test('text identifiers keep any characters', () {
      expect(issues(<String, String>{'10': 'ABC-123'}), isEmpty);
    });
  });

  test("facetime: calls one address, as Apple's scheme takes", () {
    expect(
      BarcodeContent.parseText('FACETIME:a@b.c,d@e.f'),
      isA<TextContent>(),
    );
    final BarcodeContent one = BarcodeContent.parseText('facetime:a@b.c');
    expect(one, const PhoneContent('a@b.c', type: CallType.faceTime));
    expect(one.uri, isNotNull);
  });
}
