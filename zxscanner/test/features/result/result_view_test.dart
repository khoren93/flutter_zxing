import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart' show Dialog, SnackBar;
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/features/result/result_code.dart';
import 'package:zxscanner/features/result/result_view.dart';
import 'package:zxscanner/platform/system_actions.dart';

import '../../support/fake_capabilities.dart';
import '../../support/fake_system_actions.dart';
import 'support.dart';

/// One kind of content: its code, the title and main action its page
/// shows, and what the main action asks of the system.
typedef _Kind = ({
  String name,
  Barcode barcode,
  String title,
  String primary,
  void Function(FakeSystemActions system) asked,
});

String _yymmdd(DateTime d) =>
    '${d.year % 100}'.padLeft(2, '0') +
    '${d.month}'.padLeft(2, '0') +
    '${d.day}'.padLeft(2, '0');

final List<_Kind> _kinds = <_Kind>[
  (
    name: 'text',
    barcode: code('Hello world'),
    title: 'Hello world',
    primary: 'Copy',
    asked: (FakeSystemActions s) => expect(s.copied, <String>['Hello world']),
  ),
  (
    name: 'link',
    barcode: code('https://www.example.com/menu'),
    title: 'example.com',
    primary: 'Open',
    asked: (FakeSystemActions s) =>
        expect(s.opened.single.toString(), 'https://www.example.com/menu'),
  ),
  (
    name: 'link with a look-alike letter',
    barcode: code('https://аpple.com/login'),
    title: 'аpple.com',
    primary: 'Copy address',
    asked: (FakeSystemActions s) =>
        expect(s.copied, <String>['https://xn--pple-43d.com/login']),
  ),
  (
    name: 'Wi‑Fi',
    barcode: code('WIFI:S:Home;T:WPA;P:secret123;;'),
    title: 'Home',
    primary: 'Copy password',
    asked: (FakeSystemActions s) => expect(s.copied, <String>['secret123']),
  ),
  (
    name: 'open Wi‑Fi',
    barcode: code('WIFI:S:Cafe;T:nopass;;'),
    title: 'Cafe',
    primary: 'Copy network name',
    asked: (FakeSystemActions s) => expect(s.copied, <String>['Cafe']),
  ),
  (
    name: 'contact',
    barcode: code(
      'BEGIN:VCARD\nVERSION:3.0\nFN:Ann Lee\nORG:Lumen\n'
      'TEL:+15551234567\nEMAIL:ann@example.com\nEND:VCARD',
    ),
    title: 'Ann Lee',
    primary: 'Add to contacts',
    asked: (FakeSystemActions s) =>
        expect(s.contacts.single, contains('Ann Lee')),
  ),
  (
    name: 'event',
    barcode: code(
      'BEGIN:VEVENT\nSUMMARY:Launch\nDTSTART:20261220T100000\n'
      'DTEND:20261220T110000\nLOCATION:Hall B\nEND:VEVENT',
    ),
    title: 'Launch',
    primary: 'Add to calendar',
    asked: (FakeSystemActions s) => expect(s.events.single, contains('Launch')),
  ),
  (
    name: 'email',
    barcode: code('mailto:ann@example.com?subject=Hi'),
    title: 'ann@example.com',
    primary: 'Write email',
    asked: (FakeSystemActions s) => expect(s.opened.single.scheme, 'mailto'),
  ),
  (
    name: 'phone',
    barcode: code('tel:+15551234567'),
    title: '+15551234567',
    primary: 'Call',
    asked: (FakeSystemActions s) => expect(s.opened.single.scheme, 'tel'),
  ),
  (
    name: 'SMS',
    barcode: code('SMSTO:+15551234567:See you'),
    title: '+15551234567',
    primary: 'Write message',
    asked: (FakeSystemActions s) => expect(s.opened, hasLength(1)),
  ),
  (
    name: 'place',
    barcode: code('geo:40.1772,44.5035'),
    title: '40.1772° N, 44.5035° E',
    primary: 'Open in Maps',
    asked: (FakeSystemActions s) => expect(s.opened.single.scheme, 'geo'),
  ),
  (
    name: 'SEPA payment',
    barcode: code(
      'BCD\n002\n1\nSCT\nBHBLDEHHXXX\nFranz Mustermänn\n'
      'DE71110220330123456789\nEUR12.3\nGDDS\nRF18539007547034',
    ),
    title: '12.3 EUR',
    primary: 'Copy IBAN',
    asked: (FakeSystemActions s) =>
        expect(s.copied, <String>['DE71110220330123456789']),
  ),
  (
    name: 'Swiss QR-bill',
    barcode: code(
      <String>[
        'SPC', '0200', '1', 'CH4431999123000889012', //
        'S', 'Robert Schneider AG', 'Rue du Lac', '1268', '2501', 'Biel',
        'CH', '', '', '', '', '', '', '', '1949.75', 'CHF', 'S',
        'Pia-Maria Rutschmann-Schnyder', 'Grosse Marktgasse', '28', '9400',
        'Rorschach', 'CH', 'QRR', '210000000003139471430009017',
        'Order of 15 June 2020', 'EPD',
      ].join('\n'),
    ),
    title: '1949.75 CHF',
    primary: 'Copy IBAN',
    asked: (FakeSystemActions s) =>
        expect(s.copied, <String>['CH4431999123000889012']),
  ),
  (
    name: 'ГОСТ payment',
    barcode: code(
      <String>[
        'ST00012',
        'Name=ООО «Три кита»',
        'PersonalAcc=40702810138250123017',
        'BankName=ОАО "БАНК"',
        'BIC=044525225',
        'CorrespAcc=30101810400000000225',
        'Sum=125050',
        'Purpose=Оплата по счёту № 7',
      ].join('|'),
    ),
    title: '1250.50 RUB',
    primary: 'Copy details',
    asked: (FakeSystemActions s) =>
        expect(s.copied.single, contains('40702810138250123017')),
  ),
  (
    name: 'UPI',
    barcode: code(
      'upi://pay?pa=lumen@okaxis&pn=Lumen%20Cafe&am=120.00&cu=INR&tn=Coffee',
    ),
    title: '120.00 INR',
    primary: 'Pay with UPI',
    asked: (FakeSystemActions s) => expect(s.opened.single.scheme, 'upi'),
  ),
  (
    name: 'PIX',
    barcode: code(
      '00020126580014br.gov.bcb.pix0136123e4567-e12b-12d1-a456-426655440000'
      '5204000053039865802BR5913Fulano de Tal6008BRASILIA62070503***63041D3D',
    ),
    title: 'Fulano de Tal',
    primary: 'Copy Pix code',
    asked: (FakeSystemActions s) =>
        expect(s.copied.single, startsWith('000201')),
  ),
  (
    name: 'SPAYD',
    barcode: code(
      'SPD*1.0*ACC:CZ5855000000001265098001*AM:480.50*CC:CZK*'
      'MSG:PLATBA ZA ZBOZI*X-VS:1234567890',
    ),
    title: '480.50 CZK',
    primary: 'Copy IBAN',
    asked: (FakeSystemActions s) =>
        expect(s.copied, <String>['CZ5855000000001265098001']),
  ),
  (
    name: 'one-time password',
    barcode: code(
      'otpauth://totp/Example:ann@example.com?secret=JBSWY3DPEHPK3PXP'
      '&issuer=Example',
    ),
    title: 'Example',
    primary: 'Add to authenticator',
    asked: (FakeSystemActions s) => expect(s.opened.single.scheme, 'otpauth'),
  ),
  (
    name: 'eSIM',
    barcode: code(r'LPA:1$rsp.example.com$QRF-BETTERROAMING-PMRDGIR2EARDEIT5'),
    title: 'rsp.example.com',
    primary: 'Copy code',
    asked: (FakeSystemActions s) =>
        expect(s.copied.single, startsWith('LPA:1')),
  ),
  (
    name: 'crypto',
    barcode: code(
      'bitcoin:bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq?amount=0.0015',
    ),
    title: '0.0015 BTC',
    primary: 'Open wallet',
    asked: (FakeSystemActions s) => expect(s.opened.single.scheme, 'bitcoin'),
  ),
  (
    name: 'Wi‑Fi Easy Connect',
    barcode: code(
      'DPP:C:81/1,115/36;M:5254005828e5;I:SN4321;'
      'K:MDkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDIgADM2206avxHJaHXgLMkq/24e0rsrfMP9K1Tm8gx+ovP0I=;;',
    ),
    title: 'SN4321',
    primary: 'Copy',
    asked: (FakeSystemActions s) => expect(s.copied.single, startsWith('DPP:')),
  ),
  (
    name: 'Matter',
    barcode: code('MT:Y.K9042C00KA0648G00'),
    title: '2020-2021',
    primary: 'Copy code',
    asked: (FakeSystemActions s) => expect(s.copied, <String>['20202021']),
  ),
  (
    name: 'boarding pass',
    barcode: code(
      'M1${'ZXING/FLUTTER'.padRight(20)}EE7QK3TPZRHAMSLX 0423 318Y012C0034 100',
      format: BarcodeFormat.pdf417,
    ),
    title: 'ZRH → AMS',
    primary: 'Copy booking',
    asked: (FakeSystemActions s) => expect(s.copied, <String>['E7QK3TP']),
  ),
  (
    name: "driver's license",
    barcode: code(
      '@\n\x1e\rANSI 636014080102DL00410288ZC03290015DLDAQD1234562\n'
      'DCSPUBLIC\nDDEN\nDACJOHN\nDDFN\nDADQUINCY\nDDGN\nDCAC\nDCBNONE\n'
      'DCDNONE\nDBD08312013\nDBB08311977\nDBA08312020\nDBC1\nDAU069 IN\n'
      'DAG123 MAIN STREET\nDAIANYTOWN\nDAJCA\nDAK902230000  \nDCGUSA\r',
      format: BarcodeFormat.pdf417,
    ),
    title: 'CA',
    primary: 'Show all',
    asked: (FakeSystemActions s) => expect(s.copied, isEmpty),
  ),
  (
    name: 'VIN',
    barcode: code('1M8GDM9AXKP042788', format: BarcodeFormat.code39),
    title: '1M8GDM9AXKP042788',
    primary: 'Copy',
    asked: (FakeSystemActions s) =>
        expect(s.copied, <String>['1M8GDM9AXKP042788']),
  ),
  (
    name: 'product',
    barcode: code('4006381333931', format: BarcodeFormat.ean13),
    title: '4006381333931',
    primary: 'Search the web',
    asked: (FakeSystemActions s) =>
        expect(s.opened.single.query, contains('4006381333931')),
  ),
  (
    name: 'book',
    barcode: code('9780306406157', format: BarcodeFormat.ean13),
    title: 'ISBN 9780306406157',
    primary: 'Search the web',
    asked: (FakeSystemActions s) => expect(s.opened, hasLength(1)),
  ),
  (
    name: 'GS1',
    barcode: code(
      '(01)09506000134352(10)ABC123',
      format: BarcodeFormat.dataMatrix,
      type: BarcodeContentType.gs1,
      bytes: <int>[],
    ),
    title: '09506000134352',
    primary: 'Copy fields',
    asked: (FakeSystemActions s) =>
        expect(s.copied.single, contains('09506000134352')),
  ),
  (
    name: 'binary data',
    barcode: code(
      '',
      type: BarcodeContentType.binary,
      bytes: <int>[0x00, 0x9F, 0x92, 0x96, 0xFF],
    ),
    title: '',
    primary: 'Copy bytes',
    asked: (FakeSystemActions s) =>
        expect(s.copied, <String>['00 9F 92 96 FF']),
  ),
];

void main() {
  group('every kind', () {
    for (final _Kind kind in _kinds) {
      testWidgets('${kind.name}: shows it and does its main action', (
        WidgetTester tester,
      ) async {
        final FakeSystemActions system = FakeSystemActions();
        await pumpResult(tester, ResultCode.read(kind.barcode), system: system);
        if (kind.title.isNotEmpty) {
          expect(
            find.text(kind.title, skipOffstage: false),
            findsAtLeastNWidgets(1),
          );
        }
        expect(button(kind.primary), findsAtLeastNWidgets(1));

        await tapButton(tester, kind.primary);
        kind.asked(system);
      });
    }
  });

  testWidgets('a look-alike link warns and still opens on request', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions();
    await pumpResult(
      tester,
      ResultCode.read(code('https://аpple.com/login')),
      system: system,
    );
    expect(find.text('Not the address it seems'), findsOneWidget);
    expect(
      find.text('«а» is a Cyrillic letter, not Latin «a»'),
      findsOneWidget,
    );

    await tapButton(tester, 'Open anyway');
    expect(system.opened.single.host, 'xn--pple-43d.com');
  });

  testWidgets('a plain http link says it is not encrypted', (
    WidgetTester tester,
  ) async {
    await pumpResult(tester, ResultCode.read(code('http://example.com')));
    expect(find.text('Opens without https'), findsOneWidget);
  });

  testWidgets('a short link says it hides where it leads', (
    WidgetTester tester,
  ) async {
    await pumpResult(tester, ResultCode.read(code('https://bit.ly/3xYz')));
    expect(find.text('A short link hides where it leads'), findsOneWidget);
    // Finding where it leads needs the network: off, and marked.
    expect(find.text('Find out where it leads'), findsOneWidget);
    expect(find.text('ONLINE'), findsWidgets);
  });

  testWidgets('joins a network where the system can', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions(canJoinWifi: true);
    await pumpResult(
      tester,
      ResultCode.read(code('WIFI:S:Home;T:WPA;P:secret123;;')),
      system: system,
    );
    await tapButton(tester, 'Join network');
    expect(system.joined.single.ssid, 'Home');
    expect(find.text('Connected to Home'), findsOneWidget);
    expect(button('Connected'), findsOneWidget);
  });

  testWidgets('a network that cannot be joined says so', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions(
      canJoinWifi: true,
      wifiJoins: false,
    );
    await pumpResult(
      tester,
      ResultCode.read(code('WIFI:S:Home;T:WPA;P:secret123;;')),
      system: system,
    );
    await tapButton(tester, 'Join network');
    expect(find.textContaining('Could not join the network'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a Wi‑Fi password stays hidden until asked', (
    WidgetTester tester,
  ) async {
    await pumpResult(
      tester,
      ResultCode.read(code('WIFI:S:Home;T:WPA;P:secret123;;')),
    );
    expect(find.text('secret123'), findsNothing);
  });

  testWidgets("a driver's license shows the person only on request", (
    WidgetTester tester,
  ) async {
    await pumpResult(
      tester,
      ResultCode.read(
        code(
          '@\n\x1e\rANSI 636014080102DL00410288ZC03290015DLDAQD1234562\n'
          'DCSPUBLIC\nDDEN\nDACJOHN\nDDFN\nDADQUINCY\nDDGN\nDCAC\nDCBNONE\n'
          'DCDNONE\nDBD08312013\nDBB08311977\nDBA08312020\nDBC1\nDAU069 IN\n'
          'DAG123 MAIN STREET\nDAIANYTOWN\nDAJCA\nDAK902230000  \nDCGUSA\r',
          format: BarcodeFormat.pdf417,
        ),
      ),
    );
    expect(find.textContaining('JOHN'), findsNothing);
    await tapButton(tester, 'Show all');
    expect(find.textContaining('JOHN'), findsWidgets);
    expect(
      find.text('A driver’s license is never kept in History.'),
      findsOneWidget,
    );
  });

  testWidgets('a payment with a wrong amount lists the problem', (
    WidgetTester tester,
  ) async {
    await pumpResult(
      tester,
      ResultCode.read(
        code(
          'BCD\n002\n1\nSCT\nBHBLDEHHXXX\nFranz Mustermänn\n'
          'DE71110220330123456789\nEUR12.3\nGDDS\nRF18539007547034',
        ),
      ),
    );
    expect(find.text('The details add up'), findsOneWidget);
    expect(
      find.text(
        'ZXScanner never pays. It reads the details and hands them to your '
        'bank’s app.',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
  });

  testWidgets('GS1: an expired date is a warning', (WidgetTester tester) async {
    await pumpResult(
      tester,
      ResultCode.read(
        code(
          '(01)09506000134352(17)201231(10)ABC',
          format: BarcodeFormat.dataMatrix,
          type: BarcodeContentType.gs1,
          bytes: <int>[],
        ),
      ),
    );
    expect(find.textContaining('Expired on'), findsOneWidget);
  });

  testWidgets('GS1: a date in a few days is counted', (
    WidgetTester tester,
  ) async {
    final DateTime soon = DateTime.now().add(const Duration(days: 10));
    await pumpResult(
      tester,
      ResultCode.read(
        code(
          '(01)09506000134352(17)${_yymmdd(soon)}',
          format: BarcodeFormat.dataMatrix,
          type: BarcodeContentType.gs1,
          bytes: <int>[],
        ),
      ),
    );
    expect(find.textContaining(RegExp(r'Expires in \d+ days')), findsOneWidget);
  });

  testWidgets('binary data can be saved as a file', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions();
    await pumpResult(
      tester,
      ResultCode.read(
        code(
          '',
          type: BarcodeContentType.binary,
          bytes: <int>[0x00, 0x9F, 0xFF],
        ),
      ),
      system: system,
    );
    await tapButton(tester, 'Save file');
    expect(system.files['code.bin'], <int>[0x00, 0x9F, 0xFF]);
  });

  testWidgets('without a share sheet, a contact still goes to the system', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions();
    await pumpResult(
      tester,
      ResultCode.read(code('BEGIN:VCARD\nVERSION:3.0\nFN:Ann Lee\nEND:VCARD')),
      system: system,
      capabilities: FakeCapabilities(canShare: false),
    );
    await tapButton(tester, 'Add to contacts');
    expect(system.contacts.single, contains('Ann Lee'));
    expect(system.copied, isEmpty);
  });

  testWidgets('a contact no app takes is copied instead', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions(
      adds: SystemOutcome.failed,
    );
    await pumpResult(
      tester,
      ResultCode.read(code('BEGIN:VCARD\nVERSION:3.0\nFN:Ann Lee\nEND:VCARD')),
      system: system,
    );
    await tapButton(tester, 'Add to contacts');
    expect(system.copied.single, contains('Ann Lee'));
    expect(find.textContaining('No app here opens it'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a closed new-event screen says nothing', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions(
      adds: SystemOutcome.cancelled,
    );
    await pumpResult(
      tester,
      ResultCode.read(
        code(
          'BEGIN:VEVENT\nSUMMARY:Launch\nDTSTART:20261220T100000\nEND:VEVENT',
        ),
      ),
      system: system,
    );
    await tapButton(tester, 'Add to calendar');
    expect(system.events, hasLength(1));
    expect(system.copied, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a phone number with no app to call is copied', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions(opens: false);
    await pumpResult(
      tester,
      ResultCode.read(code('tel:+15551234567')),
      system: system,
    );
    await tapButton(tester, 'Call');
    expect(system.opened.single.scheme, 'tel');
    expect(system.copied, <String>['+15551234567']);
    expect(find.textContaining('No app here opens it'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('without an authenticator the setup key is copied', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions(opens: false);
    await pumpResult(
      tester,
      ResultCode.read(
        code(
          'otpauth://totp/Example:ann@example.com?secret=JBSWY3DPEHPK3PXP'
          '&issuer=Example',
        ),
      ),
      system: system,
    );
    await tapButton(tester, 'Add to authenticator');
    expect(system.copied, <String>['JBSWY3DPEHPK3PXP']);
    expect(find.textContaining('No authenticator app here'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a place opens directions too', (WidgetTester tester) async {
    final FakeSystemActions system = FakeSystemActions();
    await pumpResult(
      tester,
      ResultCode.read(code('geo:40.1772,44.5035')),
      system: system,
    );
    final Finder chip = find.text('Directions');
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(system.opened.single.toString(), contains('40.1772'));
    expect(system.opened.single.scheme, 'https');
  });

  testWidgets('an eSIM goes to the system where it can take it', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions(canAddEsim: true);
    const String lpa = r'LPA:1$rsp.example.com$QRF-BETTERROAMING';
    await pumpResult(tester, ResultCode.read(code(lpa)), system: system);
    expect(button('Copy code'), findsOneWidget);
    expect(
      find.textContaining('open the eSIM settings of the phone'),
      findsNothing,
    );
    await tapButton(tester, 'Add eSIM');
    expect(system.esims, <String>[lpa]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('on Android the eSIM code is pasted in the settings', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions(
      canAddEsim: true,
      esimAdd: EsimAdd.pasteCode,
    );
    await pumpResult(
      tester,
      ResultCode.read(code(r'LPA:1$rsp.example.com$QRF-BETTERROAMING')),
      system: system,
    );
    await tapButton(tester, 'Add eSIM');
    expect(
      find.textContaining('The activation code is copied'),
      findsOneWidget,
    );
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a network saved for later says the phone joins it', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions(
      canJoinWifi: true,
      wifiJoin: WifiJoin.saved,
    );
    await pumpResult(
      tester,
      ResultCode.read(code('WIFI:S:Home;T:WPA;P:secret123;;')),
      system: system,
    );
    await tapButton(tester, 'Join network');
    expect(find.textContaining('Home is saved'), findsOneWidget);
    expect(button('Saved'), findsOneWidget);
  });

  testWidgets('a refused join says nothing', (WidgetTester tester) async {
    final FakeSystemActions system = FakeSystemActions(
      canJoinWifi: true,
      wifiJoin: WifiJoin.cancelled,
    );
    await pumpResult(
      tester,
      ResultCode.read(code('WIFI:S:Home;T:WPA;P:secret123;;')),
      system: system,
    );
    await tapButton(tester, 'Join network');
    expect(button('Join network'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('an enterprise network is not joined from a code', (
    WidgetTester tester,
  ) async {
    await pumpResult(
      tester,
      ResultCode.read(code('WIFI:S:Office;T:WPA2-EAP;P:secret123;;')),
      system: FakeSystemActions(canJoinWifi: true),
    );
    expect(button('Join network'), findsNothing);
    expect(button('Copy password'), findsOneWidget);
  });

  testWidgets('Return does the main action', (WidgetTester tester) async {
    final FakeSystemActions system = FakeSystemActions();
    await pumpResult(
      tester,
      ResultCode.read(code('https://example.com')),
      system: system,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(system.opened, hasLength(1));
  });

  testWidgets('the technical details of a code just read', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions();
    await pumpResult(
      tester,
      ResultCode.read(
        code('Hello world', version: '2', ecLevel: 'M', aim: ']Q1'),
      ),
      system: system,
    );
    expect(find.text('QR Code · ]Q1'), findsOneWidget);
    final Finder details = find.text('Technical details');
    await tester.ensureVisible(details);
    await tester.pumpAndSettle();
    await tester.tap(details);
    await tester.pumpAndSettle();

    expect(find.byType(ResultDetailsView), findsOneWidget);
    expect(find.text('AIM ID', skipOffstage: false), findsOneWidget);
    expect(find.text('Version', skipOffstage: false), findsOneWidget);
    expect(find.text('M', skipOffstage: false), findsOneWidget);
    expect(find.text('BYTES · 11', skipOffstage: false), findsOneWidget);
  });

  testWidgets('on a wide window the history goes to a side column', (
    WidgetTester tester,
  ) async {
    await pumpResult(
      tester,
      ResultCode.read(code('Hello\nworld')),
      size: const Size(1100, 800),
    );
    final Offset title = tester.getTopLeft(find.text('Copy').first);
    final Offset details = tester.getTopLeft(find.text('Technical details'));
    expect(details.dx, greaterThan(title.dx + 300));
    expect(find.text('AS READ'), findsOneWidget);
  });

  testWidgets('Show as code draws a made code in its style', (
    WidgetTester tester,
  ) async {
    const String wifi = 'WIFI:T:WPA;S:Studio 5G;P:lagoon-guest-24;;';
    final CodeRow row = CodeRow(
      id: 'm',
      createdAt: DateTime.utc(2026, 12, 12),
      updatedAt: DateTime.utc(2026, 12, 12),
      origin: CodeOrigin.created,
      format: 'qrCode',
      payload: wifi,
      kind: 'wifi',
      title: 'Studio 5G',
      favourite: false,
      design: jsonEncode(<String, Object?>{
        'style': <String, Object?>{
          'modules': 'rounded',
          'frame': <String, Object?>{
            'above': 'Scan for Wi-Fi',
            'shadow': true,
            'lettering': 'spaced',
          },
        },
      }),
    );
    await pumpResult(tester, ResultCode.stored(row));
    await tester.tap(find.bySemanticsLabel('Show as code').first);
    await tester.pumpAndSettle();
    final BarcodeStyle style = tester
        .widget<BarcodeView>(find.byType(BarcodeView))
        .style;
    expect(style.moduleShape, ModuleShape.rounded);
    expect(style.title!.text, 'Scan for Wi-Fi');
    expect(style.title!.letterSpacing, 0.12);
    expect(style.card!.elevation, 0.04);
  });

  testWidgets('Show as code draws a scanned code plain', (
    WidgetTester tester,
  ) async {
    await pumpResult(
      tester,
      ResultCode.read(code('WIFI:T:WPA;S:Studio 5G;P:lagoon-guest-24;;')),
    );
    await tester.tap(find.bySemanticsLabel('Show as code').first);
    await tester.pumpAndSettle();
    expect(
      tester.widget<BarcodeView>(find.byType(BarcodeView)).style,
      BarcodeStyle.classic,
    );
  });
  testWidgets('Show as code draws a scanned code by the modules read', (
    WidgetTester tester,
  ) async {
    final BarcodeSymbol modules = BarcodeSymbol(
      format: BarcodeFormat.qrCode,
      width: 21,
      height: 21,
      modules: Uint8List(21 * 21)..[0] = 1,
    );
    final Barcode read = code('https://example.com');
    await pumpResult(
      tester,
      ResultCode.read(
        Barcode(
          format: read.format,
          text: read.text,
          bytes: read.bytes,
          contentType: read.contentType,
          position: read.position,
          symbologyIdentifier: read.symbologyIdentifier,
          symbol: modules,
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Show as code').first);
    await tester.pumpAndSettle();
    final BarcodeView view = tester.widget<BarcodeView>(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(BarcodeView),
      ),
    );
    expect(view.symbol, same(modules));
  });

  testWidgets('Show as code without modules keeps the read correction', (
    WidgetTester tester,
  ) async {
    await pumpResult(
      tester,
      ResultCode.read(code('https://example.com', version: '3', ecLevel: 'H')),
    );
    await tester.tap(find.bySemanticsLabel('Show as code').first);
    await tester.pumpAndSettle();
    final BarcodeWriter writer = tester
        .widget<BarcodeView>(find.byType(BarcodeView))
        .writer!;
    expect(writer.errorCorrection, ErrorCorrection.high);
    expect(writer.version, 3);
  });
}
