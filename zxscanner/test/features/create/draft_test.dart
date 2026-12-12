import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/content.dart';
import 'package:zxscanner/features/create/create_draft.dart';
import 'package:zxscanner/features/create/create_fields.dart';
import 'package:zxscanner/features/create/create_kinds.dart';

import 'samples.dart';

void main() {
  test('every kind has a sample and a form', () {
    expect(validSamples.keys.toSet(), CreateKind.values.toSet());
    for (final CreateKind kind in CreateKind.values) {
      expect(fieldsOf(kind), isNotEmpty, reason: kind.name);
      expect(kind.formats, isNotEmpty, reason: kind.name);
      for (final BarcodeFormat f in kind.formats) {
        expect(f.canWrite, isTrue, reason: '${kind.name} ${f.name}');
      }
    }
  });

  group('a right form builds', () {
    for (final MapEntry<CreateKind, (CreateDraft, Type?)> e
        in validSamples.entries) {
      test(e.key.name, () {
        final DraftBuild build = buildDraft(e.value.$1);
        expect(build.problems, isEmpty);
        expect(build.ok, isTrue);
        final Type? type = e.value.$2;
        if (type != null) {
          expect(
            BarcodeContent.parseText(build.payload!).runtimeType,
            type,
            reason: build.payload,
          );
        }
      });
    }
  });

  test('a new form shows no problem until a field is typed in', () {
    for (final CreateKind kind in CreateKind.values) {
      final DraftBuild build = buildDraft(CreateDraft.start(kind));
      expect(build.ok, isFalse, reason: kind.name);
    }
  });

  test('a link to a service is built by the library', () {
    final DraftBuild build = buildDraft(
      draftOf(CreateKind.link, <String, String>{
        'linkTo': 'service',
        'service': 'whatsApp',
        'value': '+374 91 234567',
        'message': 'Hi!',
      }),
    );
    expect(build.payload, 'https://wa.me/37491234567?text=Hi%21');
  });

  test('a link to an Instagram name drops the message field', () {
    final DraftBuild build = buildDraft(
      draftOf(CreateKind.link, <String, String>{
        'linkTo': 'service',
        'service': 'instagram',
        'value': '@flutter.dev',
        'message': 'kept from WhatsApp',
      }),
    );
    expect(build.ok, isTrue);
    expect(build.payload, contains('instagram.com'));
  });

  group('a wrong field is marked', () {
    FieldProblem? problem(CreateDraft d, String field) =>
        buildDraft(d).problems[field];

    test('an empty Wi-Fi network', () {
      expect(
        problem(
          draftOf(CreateKind.wifi, <String, String>{'ssid': ''}),
          'ssid',
        )?.kind,
        ProblemKind.empty,
      );
    });

    test('an IBAN with wrong check digits', () {
      final CreateDraft d = draftOf(CreateKind.sepa, <String, String>{
        'name': 'Radio Lumen e.V.',
        'iban': 'DE89 3704 0044 0532 0130 01',
      });
      expect(problem(d, 'iban')?.kind, ProblemKind.checksum);
      expect(buildDraft(d).ok, isFalse);
      expect(buildDraft(d).errorCorrection, ErrorCorrection.medium);
    });

    test('a latitude that is no number, and one out of range', () {
      expect(
        problem(
          draftOf(CreateKind.geo, <String, String>{
            'latitude': 'north',
            'longitude': '1',
          }),
          'latitude',
        )?.kind,
        ProblemKind.number,
      );
      expect(
        problem(
          draftOf(CreateKind.geo, <String, String>{
            'latitude': '91',
            'longitude': '1',
          }),
          'latitude',
        )?.kind,
        ProblemKind.outOfRange,
      );
    });

    test('an event that ends before it starts', () {
      expect(
        problem(
          draftOf(CreateKind.event, <String, String>{
            'summary': 'Launch',
            'start': '2027-03-14 18:30',
            'end': '2027-03-14 08:00',
          }),
          'end',
        )?.kind,
        ProblemKind.conflict,
      );
    });

    test('a date that is not one', () {
      expect(
        problem(
          draftOf(CreateKind.event, <String, String>{
            'summary': 'Launch',
            'start': '2027-02-31',
          }),
          'start',
        )?.kind,
        ProblemKind.date,
      );
    });

    test('an EAN-13 with a wrong check digit, and letters', () {
      expect(
        problem(
          draftOf(CreateKind.product, <String, String>{
            'number': '4006381333932',
          }),
          'number',
        )?.kind,
        ProblemKind.checksum,
      );
      expect(
        problem(
          draftOf(CreateKind.product, <String, String>{'number': 'AB-1'}),
          'number',
        )?.kind,
        ProblemKind.invalid,
      );
    });

    test('an EAN-8 with too many digits', () {
      expect(
        problem(
          draftOf(CreateKind.product, <String, String>{
            'number': '400638133393',
          }, format: BarcodeFormat.ean8),
          'number',
        )?.kind,
        ProblemKind.format,
      );
    });

    test('a GS1 expiry date is put on its own field', () {
      expect(
        problem(
          draftOf(CreateKind.gs1, <String, String>{
            '01': '09501101530003',
            '17': '271399',
          }),
          '17',
        ),
        isNotNull,
      );
    });

    test('a VIN with an O', () {
      expect(
        problem(
          draftOf(CreateKind.vin, <String, String>{'vin': '1M8GDM9AXKPO42788'}),
          'vin',
        )?.kind,
        ProblemKind.invalid,
      );
    });

    test('a Swiss postal code left empty', () {
      final CreateDraft d = draftOf(CreateKind.swiss, <String, String>{
        'iban': 'CH93 0076 2011 6238 5295 7',
        'name': 'Robert Schneider AG',
        'town': 'Biel',
      });
      expect(problem(d, 'postalCode')?.kind, ProblemKind.empty);
    });

    test('a 2FA secret that is not Base32', () {
      expect(
        problem(
          draftOf(CreateKind.otp, <String, String>{
            'account': 'me',
            'secret': 'not base 32!',
          }),
          'secret',
        ),
        isNotNull,
      );
    });

    test('digits only for an ITF', () {
      expect(
        problem(
          draftOf(CreateKind.anyFormat, <String, String>{
            'data': '12AB',
          }, format: BarcodeFormat.itf),
          'data',
        )?.kind,
        ProblemKind.invalid,
      );
    });

    test('a hidden field is not built', () {
      // The password of an open network is left out, whatever it holds.
      final DraftBuild build = buildDraft(
        draftOf(CreateKind.wifi, <String, String>{
          'ssid': 'Guests',
          'security': 'none',
          'password': 'x',
        }),
      );
      expect(build.payload, 'WIFI:T:nopass;S:Guests;;');
    });
  });

  test('History titles and kinds', () {
    final CreateDraft wifi = validSamples[CreateKind.wifi]!.$1;
    expect(historyTitle(wifi, buildDraft(wifi)), 'Studio 5G');
    expect(historyKind(wifi, buildDraft(wifi)), 'wifi');
    final CreateDraft sepa = validSamples[CreateKind.sepa]!.$1;
    expect(historyKind(sepa, buildDraft(sepa)), 'payment');
    expect(historyTitle(sepa, buildDraft(sepa)), 'Radio Lumen e.V.');
    final CreateDraft file = validSamples[CreateKind.file]!.$1;
    expect(historyKind(file, buildDraft(file)), 'binary');
    expect(historyTitle(file, buildDraft(file)), 'key.bin');
  });

  test('a link to a service is titled by its user name', () {
    String title(String service, String value) {
      final CreateDraft d = draftOf(CreateKind.link, <String, String>{
        'linkTo': 'service',
        'service': service,
        'value': value,
      });
      return historyTitle(d, buildDraft(d));
    }

    expect(title('telegram', '@durov'), 't.me/durov');
    expect(title('instagram', '@flutter.dev'), 'instagram.com/flutter.dev');
    expect(title('whatsApp', '+374 91 234567'), 'wa.me/37491234567');
    expect(title('tikTok', 'khoren'), 'tiktok.com/@khoren');
    expect(title('googleMaps', 'Yerevan'), 'google.com');
  });

  test('form times', () {
    expect(
      parseFormDateTime('2027-03-14 18:30'),
      DateTime(2027, 3, 14, 18, 30),
    );
    expect(parseFormDateTime('2027-03-14'), DateTime(2027, 3, 14));
    expect(parseFormDateTime('14.03.2027'), isNull);
    expect(formatDateTime(DateTime(2027, 3, 4, 8, 5)), '2027-03-04 08:05');
  });
}
