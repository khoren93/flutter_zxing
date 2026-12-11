// PAY by square: the samples of public implementations, round trips, the
// field order of the specifications (PAY by square 1.2.0, Table 15 and
// Appendix E), wrong checksums and corrupt payloads, and the LZMA codec.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:flutter_zxing/src/content/lzma.dart';
import 'package:flutter_zxing/src/content/pay_by_square.dart';
import 'package:flutter_zxing/src/content/payment_checks.dart';

BarcodeContent _parse(String text) => BarcodeContent.parseText(text);

PayBySquarePayment _first(String text) =>
    (_parse(text) as PayBySquareContent).payments.single;

/// The field sequence inside [payload], and its header bytes.
(String, int, int) _open(String payload) {
  final Uint8List bytes = base32hexDecode(payload)!;
  final int size = bytes[2] | (bytes[3] << 8);
  final Uint8List data = lzmaDecode(Uint8List.sublistView(bytes, 4), size);
  return (utf8.decode(Uint8List.sublistView(data, 4)), bytes[0], bytes[1]);
}

/// A payload around [sequence], with [crc] instead of its own CRC32 when
/// given.
String _frame(String sequence, {int? crc, int header = 0x02}) {
  final Uint8List body = utf8.encode(sequence);
  final int sum = crc ?? int.parse(crc32(body), radix: 16);
  final List<int> data = <int>[
    sum & 0xFF,
    (sum >> 8) & 0xFF,
    (sum >> 16) & 0xFF,
    (sum >> 24) & 0xFF,
    ...body,
  ];
  return base32hexEncode(<int>[
    header,
    0x00,
    data.length & 0xFF,
    data.length >> 8,
    ...lzmaEncode(data),
  ]);
}

const String _iban = 'SK9611000000002918599669';

void _roundTrips(PayBySquareContent content) {
  final String payload = content.toPayload();
  expect(payload, matches(RegExp(r'^[0-9A-V]+$')));
  expect(_parse(payload), content, reason: payload);
}

void main() {
  group('samples', () {
    // github.com/xseman/bysquare (Apache-2.0),
    // typescript/src/pay/testdata/decode-test-data.ts: version 1.0 headers
    // with the beneficiary fields of 1.1.
    test('xseman/bysquare: decode test data', () {
      final PayBySquareContent pay =
          _parse(
                '0004I0006UC5LT8E21H3IC1K9R40P82GJL22NTU0586BBEOEKDMQSVUUBAOP'
                '1C0FFE14UJA1F1LJMV0FONE35J05TRC77FTIMV87NKNANNOFJB684000',
              )
              as PayBySquareContent;
      expect(pay.invoiceId, '2015001');
      expect(pay.payee, 'John Doe');
      expect(pay.account, 'SK4523585719461382368397');
      expect(pay.amount, '25.3');
      expect(pay.currency, 'EUR');
      expect(pay.payments.single.standingOrder, isNull);
      expect(pay.payments.single.directDebit, isNull);

      final PayBySquarePayment jane = _first(
        '00054000DG4GL2L1JL66N01P4GCBG05KQEPULNMP9EB7MEE935VG4P4B1BDBN7MV4G'
        'U13R7DMGU9O93QEI2KQJLPTFFU7GJNP6QL0UADVHOQ3B0OP0OO5P4L58M918PG00',
      );
      expect(jane.amount, '45.55');
      expect(jane.note, 'bendzín');
      expect(jane.beneficiaryName, 'Jane Doe');
      expect(jane.accounts, const <PayBySquareAccount>[
        PayBySquareAccount('SK2738545237537948273958'),
      ]);
    });

    // The same repository, typescript/src/pay/testdata/
    // wire-format-test-data.ts (also go/pkg/bysquare/pay/wire_test.go):
    // version 1.2.
    test('xseman/bysquare: wire format test data', () {
      final PayBySquareContent order =
          _parse(
                '0804O0002G0L2UES834BQT9SQJQA9M5QGN1AHN4VO0KB6MVM9RPGR6APCGPR'
                'ILE5PJ8VTQ52RPSLT6TCJVVC4BMR03J4998N393G7940TB936AFDVVVQCKA000',
              )
              as PayBySquareContent;
      expect(
        order,
        const PayBySquareContent(
          invoiceId: 'test-001',
          payments: <PayBySquarePayment>[
            PayBySquarePayment(
              accounts: <PayBySquareAccount>[PayBySquareAccount(_iban)],
              amount: '100',
              variableSymbol: '123',
              beneficiaryName: 'John Doe',
            ),
          ],
        ),
      );
      expect(order.reference, '123');

      final PayBySquarePayment minimal = _first(
        '0803S000AEA01HI09C61MD83RS9AB43FTIIREEV3NNEUCT780607SJAN6QP2FF7UIRV2'
        'H6CD38GPEJT12S3VQRCD950QLVVH9US00',
      );
      expect(minimal.amount, isNull);
      expect(minimal.beneficiaryName, 'John Doe');

      final PayBySquarePayment standing = _first(
        '0804A0001OCO302A7G11HN9RBP2DAPNOO7UAQG0HJKVTEI505RED837A97NM5UPQ7UTO'
        '6ERAJV24HT0NB3BJGU863HGJ6IM5GEFAJA3NVVDTAK00',
      );
      expect(standing.amount, '50');
      expect(
        standing.standingOrder,
        const PayBySquareStandingOrder(
          periodicity: PayBySquarePeriodicity.monthly,
        ),
      );

      final PayBySquarePayment debit = _first(
        '0804U0003QD95ADG9CCKJPH401ABOHCJB2L4IJMLT72O5782QKC041MPADFTQMRHR2UF'
        'H3M9QCK9Q158AEVGUT42OU8ITOARTV0THCDEJ6KRVVRM0O000',
      );
      expect(debit.amount, '75');
      expect(debit.beneficiaryName, 'Test Creditor');
      expect(debit.directDebit, const PayBySquareDirectDebit());
      expect(debit.standingOrder, isNull);
    });

    // The same repository, go/pkg/bysquare/pay/decode_test.go.
    test('xseman/bysquare: Go decode test', () {
      final PayBySquareContent pay =
          _parse(
                '0804Q000AEM958SPQK31JJFA00H0OBFGMH6PKV0OQSNQPQK5K2BATU8DV6PA0G'
                '2P9U05QCF640MRVMTLLI3OJ8CEGOUEP5GR3LIJ4C0A8ERUI3JHM3VTNG00',
              )
              as PayBySquareContent;
      expect(pay.invoiceId, 'random-id');
      expect(pay.amount, '100');
      expect(pay.payments.single.variableSymbol, '123');
      expect(pay.account, _iban);
    });

    // github.com/matusf/pay-by-square (MIT), tests.py: compressed by
    // liblzma (Python's lzma module), with an end marker.
    test('matusf/pay-by-square: every argument', () {
      final PayBySquarePayment p = _first(
        '0006Q0006GO7VIPNP2PPLDV1MO04PTB6C4OSM4KU3JKSDNJLJ0GBAT9GTI9DD7MF'
        'QKGMLI4RD7996S1K78MKT8S0F46HK5TF6A6GP881BBMM66JVFMBBSM9KQRM2TN2V'
        'RABUV7KFD22BFFIVVTFKO000',
      );
      expect(
        p,
        PayBySquarePayment(
          accounts: const <PayBySquareAccount>[
            PayBySquareAccount('SK7700000000000000000000', bic: 'FIOZSKBAXXX'),
          ],
          amount: '1.00',
          dueDate: DateTime(2020, 7, 5),
          variableSymbol: '11',
          constantSymbol: '22',
          specificSymbol: '33',
          note: 'money',
          beneficiaryName: 'Foo',
          beneficiaryAddressLine1: 'address 1',
          beneficiaryAddressLine2: 'address 2',
        ),
      );
    });

    test('matusf/pay-by-square: amount and IBAN only', () {
      final PayBySquareContent pay =
          _parse(
                '000440007S3VT0DFSETNDU5J8KF4EI1MT7B3BBH3P91D830QDBA6IRPF97451V4U'
                '11PHMI423IDK7VVU5P800',
              )
              as PayBySquareContent;
      expect(pay.payee, isNull);
      expect(pay.amount, '1.00');
      expect(pay.payments.single.dueDate, DateTime(2020, 7, 5));
      // Written without a name, as version 1.0 allowed: read, not built.
      expect(pay.validate(), isNotEmpty);
    });
  });

  group('writing', () {
    test('the fields in the order of the specifications', () {
      const PayBySquareContent pay = PayBySquareContent(
        invoiceId: 'test-001',
        payments: <PayBySquarePayment>[
          PayBySquarePayment(
            accounts: <PayBySquareAccount>[PayBySquareAccount(_iban)],
            amount: '100',
            variableSymbol: '123',
            beneficiaryName: 'John Doe',
          ),
        ],
      );
      final (String sequence, int type, int document) = _open(pay.toPayload());
      // As xseman/bysquare writes it (wire-format-test-data.ts).
      expect(
        sequence,
        'test-001\t1\t1\t100\tEUR\t\t123\t\t\t\t\t1\t$_iban\t\t0\t0\t'
        'John Doe\t\t',
      );
      expect(type, 0x02); // PAY, version 1.2.0
      expect(document, 0x00);
      expect(pay.toPayload(), startsWith('08'));
    });

    test('beneficiaries after all the payments (Appendix E)', () {
      final PayBySquareContent pay = PayBySquareContent(
        payments: <PayBySquarePayment>[
          const PayBySquarePayment(
            accounts: <PayBySquareAccount>[
              PayBySquareAccount(_iban, bic: 'TATRSKBX'),
              PayBySquareAccount('SK5681800000007000157042'),
            ],
            amount: '10',
            beneficiaryName: 'A',
          ),
          PayBySquarePayment(
            accounts: const <PayBySquareAccount>[PayBySquareAccount(_iban)],
            currency: 'CZK',
            dueDate: DateTime(2026, 1, 31),
            beneficiaryName: 'B',
            beneficiaryAddressLine1: 'Street 1',
            standingOrder: PayBySquareStandingOrder(
              periodicity: PayBySquarePeriodicity.bimonthly,
              day: 15,
              months: const <int>{1, 7, 10},
              lastDate: DateTime(2027, 12, 31),
            ),
          ),
        ],
      );
      expect(
        _open(pay.toPayload()).$1,
        '\t2\t'
        '1\t10\tEUR\t\t\t\t\t\t\t2\t$_iban\tTATRSKBX\t'
        'SK5681800000007000157042\t\t0\t0\t'
        '2\t\tCZK\t20260131\t\t\t\t\t\t1\t$_iban\t\t1\t15\t577\tB\t20271231\t0\t'
        'A\t\t\tB\tStreet 1\t',
      );
      _roundTrips(pay);
    });

    test('round trips', () {
      _roundTrips(
        PayBySquareContent(
          invoiceId: '2026/7',
          payments: <PayBySquarePayment>[
            PayBySquarePayment(
              accounts: const <PayBySquareAccount>[
                PayBySquareAccount(_iban, bic: 'TATRSKBX'),
              ],
              amount: '1949.75',
              dueDate: DateTime(2026, 12, 24),
              variableSymbol: '2026007',
              constantSymbol: '0308',
              specificSymbol: '42',
              note: 'Kaviareň Lumen: káva – 2026/12',
              beneficiaryName: 'Kaviareň Lumen s.r.o.',
              beneficiaryAddressLine1: 'Hlavná 1',
              beneficiaryAddressLine2: '811 01 Bratislava',
            ),
          ],
        ),
      );
      _roundTrips(
        PayBySquareContent(
          payments: <PayBySquarePayment>[
            PayBySquarePayment(
              accounts: const <PayBySquareAccount>[PayBySquareAccount(_iban)],
              amount: '30',
              originatorsReference: 'RF18539007547034',
              beneficiaryName: 'Utility',
              directDebit: PayBySquareDirectDebit(
                sepa: true,
                recurrent: true,
                mandateId: 'M-1',
                creditorId: 'SK00ZZZ000000000001',
                contractId: 'C-7',
                maxAmount: '120.50',
                validUntil: DateTime(2030),
              ),
            ),
          ],
        ),
      );
    });

    test('normalised: spaces in an IBAN, a tab in a note', () {
      const PayBySquareContent pay = PayBySquareContent(
        payments: <PayBySquarePayment>[
          PayBySquarePayment(
            accounts: <PayBySquareAccount>[
              PayBySquareAccount(
                'sk96 1100 0000 0029 1859 9669',
                bic: 'tatrskbx',
              ),
            ],
            currency: 'eur',
            note: 'one\ttwo',
            beneficiaryName: ' Shop ',
          ),
        ],
      );
      expect(
        _parse(pay.toPayload()),
        const PayBySquareContent(
          payments: <PayBySquarePayment>[
            PayBySquarePayment(
              accounts: <PayBySquareAccount>[
                PayBySquareAccount(_iban, bic: 'TATRSKBX'),
              ],
              note: 'one two',
              beneficiaryName: 'Shop',
            ),
          ],
        ),
      );
    });

    test('validate', () {
      List<String> fields(PayBySquarePayment p) => PayBySquareContent(
        payments: <PayBySquarePayment>[p],
      ).validate().map((ContentIssue i) => i.field).toList();

      expect(
        const PayBySquareContent(
          payments: <PayBySquarePayment>[],
        ).validate().map((ContentIssue i) => i.kind),
        <ContentIssueKind>[ContentIssueKind.empty],
      );
      expect(
        fields(const PayBySquarePayment(accounts: <PayBySquareAccount>[])),
        <String>['accounts', 'beneficiaryName'],
      );
      expect(
        fields(
          const PayBySquarePayment(
            accounts: <PayBySquareAccount>[
              PayBySquareAccount('SK9611000000002918599668', bic: 'TATR'),
            ],
            amount: '12,50',
            currency: 'EURO',
            variableSymbol: 'ABC',
            constantSymbol: '12345',
            specificSymbol: '12345678901',
            beneficiaryName: 'Shop',
            standingOrder: PayBySquareStandingOrder(
              periodicity: PayBySquarePeriodicity.monthly,
              day: 32,
              months: <int>{13},
            ),
          ),
        ),
        <String>[
          'iban',
          'bic',
          'amount',
          'currency',
          'variableSymbol',
          'constantSymbol',
          'specificSymbol',
          'day',
          'months',
        ],
      );
      final PayBySquareContent long = PayBySquareContent(
        payments: <PayBySquarePayment>[
          for (int i = 0; i < 5; i++)
            PayBySquarePayment(
              accounts: const <PayBySquareAccount>[PayBySquareAccount(_iban)],
              note: 'n' * 140,
              beneficiaryName: 'Shop',
            ),
        ],
      );
      expect(long.validate().single.limit, 550);
      expect(long.toPayload, throwsArgumentError);
    });
  });

  group('not PAY by square', () {
    const String sample =
        '0804Q000AEM958SPQK31JJFA00H0OBFGMH6PKV0OQSNQPQK5K2BATU8DV6PA0G'
        '2P9U05QCF640MRVMTLLI3OJ8CEGOUEP5GR3LIJ4C0A8ERUI3JHM3VTNG00';
    const String sequence =
        '\t1\t1\t10\tEUR\t\t\t\t\t\t\t1\t$_iban\t\t0\t0\tShop\t\t';

    test('a CRC32 that does not match', () {
      expect(_parse(_frame(sequence)), isA<PayBySquareContent>());
      expect(_parse(_frame(sequence, crc: 0x12345678)), isA<TextContent>());
    });

    test('another type or a newer version', () {
      expect(_parse(_frame(sequence, header: 0x03)), isA<TextContent>());
      expect(_parse(_frame(sequence, header: 0x10)), isA<TextContent>());
      // Invoice by square (type 1), go/pkg/bysquare/pay/decode_test.go.
      expect(
        _parse(
          '2008S0000E4LKHQ2Q9GQ0DNPQMAV4I7T91RJQ2VG54K9T4EEJ24LN3N0B5QID4GU7'
          '3MIBGC0RJ5IG06RVJVI4QN8INSRF0AP329INGSSGE1HRMQ3DNG4F18LFT24MNRHU'
          '2EGUR1JTIIMVLP1SEEC8PDBG5V5PSSHRC5AR41CMMRMO58TNR0CNP1SL15USQUOQ'
          'F00',
        ),
        isA<TextContent>(),
      );
    });

    test('a wrong IBAN, no account, an amount that is no number', () {
      expect(
        _parse(_frame(sequence.replaceFirst('SK96', 'SK97'))),
        isA<TextContent>(),
      );
      expect(
        _parse(_frame('\t1\t1\t10\tEUR\t\t\t\t\t\t\t0\t0\t0\tShop\t\t')),
        isA<TextContent>(),
      );
      expect(
        _parse(_frame(sequence.replaceFirst('\t10\t', '\t10,5\t'))),
        isA<TextContent>(),
      );
      expect(_parse(_frame('\t0')), isA<TextContent>());
    });

    test('text that only looks like base32hex', () {
      for (final String text in <String>[
        '0000000000000000000000',
        '0123456789ABCDEFGHIJKLMNOPQRSTUV',
        sample.toLowerCase(),
        '${sample}W',
        sample.substring(0, 40),
      ]) {
        expect(_parse(text), isA<TextContent>(), reason: text);
      }
    });

    test('corrupt payloads read as text, never throw', () {
      final PayBySquareContent original = _parse(sample) as PayBySquareContent;
      final Random random = Random(7);
      for (int i = 0; i < 400; i++) {
        final List<String> chars = sample.split('');
        final int at = random.nextInt(chars.length);
        chars[at] = '0123456789ABCDEFGHIJKLMNOPQRSTUV'[random.nextInt(32)];
        final String text = i.isEven
            ? chars.join()
            : sample.substring(0, random.nextInt(sample.length));
        final BarcodeContent c = _parse(text);
        // Padding bits and bytes after the stream change nothing.
        expect(c is TextContent || c == original, isTrue, reason: text);
      }
    });
  });

  group('LZMA', () {
    // Eight payments in the order of Table 15, compressed by liblzma 5
    // (Python's lzma module, FORMAT_RAW, FILTER_LZMA1, lc=3, lp=0, pb=2,
    // dict_size=2^17). It uses every kind of match: short and long reps,
    // reps 1 to 3, distances with align bits, all three length ranges.
    String eightPayments() {
      const List<String> ibans = <String>[
        'SK9611000000002918599669',
        'SK5681800000007000157042',
        'SK9181800000007000155733',
      ];
      const List<String> months = <String>['May', 'June', 'July'];
      return <String>[
        '2026-001',
        '8',
        for (int i = 1; i <= 8; i++)
          <String>[
            '$i',
            (i * 12.5).toStringAsFixed(2),
            'EUR',
            '2026${i.toString().padLeft(2, '0')}15',
            '${1000 + i}',
            '0308',
            '',
            '',
            'Invoice $i for ${months[i % 3]}',
            '2',
            ibans[i % 3],
            'TATRSKBX',
            ibans[(i + 1) % 3],
            '',
            '0',
            '0',
          ].join('\t'),
        'Kaviaren Lumen',
        'Hlavna 1',
        '811 01 Bratislava',
      ].join('\t');
    }

    const String liblzma =
        '00190c0292b2a959fc75e8bed37e035eca9d87165c42da99a65168346cc07679'
        '0d3230eb2c874a6bd3a5f39ea9195870de1054ea33a5807ed8b979009e12c38c'
        '7f0d56e941f47eb98e68b88276f87de0bb63c5275bc5e061a2abfab53f81ec25'
        'c5823b3d9170b1033ca92f1d59391a8503add0423af690480c610a7407dbcc3d'
        '9b4623e5ae442fc8c396f252eeb725afdd77a5cac8c103ae42f3b69088a336d6'
        '73ecbe505764ce2c41b35017fff9e73ce96b2107a25ceeb2f36d94cb06340221'
        '0807d37459f0487aa58e62bfc2e8849a6744e8fa7aef3f913c6509e13761163a'
        'c69a553678955db1b2ce715b9071be5da7c325b5e59224f36408b9e709ff98bc'
        'c1e0';

    List<int> hex(String s) => <int>[
      for (int i = 0; i < s.length; i += 2)
        int.parse(s.substring(i, i + 2), radix: 16),
    ];

    test('reads what liblzma writes', () {
      final String text = eightPayments();
      expect(text.length, 995);
      expect(utf8.decode(lzmaDecode(hex(liblzma), text.length)), text);
    });

    test('reads back what it writes', () {
      final Random random = Random(1);
      for (final List<int> data in <List<int>>[
        <int>[],
        <int>[0],
        List<int>.filled(1000, 0x61),
        <int>[for (int i = 0; i < 2000; i++) i & 0xFF],
        <int>[for (int i = 0; i < 3000; i++) random.nextInt(256)],
        <int>[for (int i = 0; i < 3000; i++) random.nextInt(4)],
        utf8.encode(eightPayments()),
        utf8.encode(eightPayments() * 6),
      ]) {
        final Uint8List packed = lzmaEncode(data);
        expect(lzmaDecode(packed, data.length), data, reason: '${data.length}');
      }
    });

    test('compresses repeats', () {
      expect(lzmaEncode(List<int>.filled(1000, 0x61)).length, lessThan(30));
      final List<int> text = utf8.encode(eightPayments());
      expect(lzmaEncode(text).length, lessThan(text.length ~/ 3));
    });

    test('a stream that ends early or is corrupt throws FormatException', () {
      final List<int> packed = hex(liblzma);
      final int size = eightPayments().length;
      expect(
        () => lzmaDecode(packed.sublist(0, 100), size),
        throwsFormatException,
      );
      expect(() => lzmaDecode(<int>[1, 0, 0, 0, 0], 1), throwsFormatException);
      expect(() => lzmaDecode(<int>[0, 0, 0], 1), throwsFormatException);
      final Random random = Random(3);
      for (int i = 0; i < 300; i++) {
        final List<int> broken = List<int>.of(packed);
        broken[1 + random.nextInt(broken.length - 1)] = random.nextInt(256);
        try {
          lzmaDecode(broken, size);
        } on FormatException {
          // Expected for most changes.
        }
      }
    });
  });
}
