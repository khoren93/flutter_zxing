import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/create/create_draft.dart';
import 'package:zxscanner/features/create/create_form_page.dart';
import 'package:zxscanner/features/create/create_kinds.dart';
import 'package:zxscanner/features/create/phone_input.dart';
import 'package:zxscanner/features/create/scanned_draft.dart';

import '../../support/app.dart';
import '../../support/fake_code_maker.dart';
import '../result/support.dart' show code;
import 'samples.dart';
import 'style_test.dart' show endApp;

Finder _field(String kind, String id) =>
    find.byKey(ValueKey<String>('create-$kind-$id'));

Finder _input(String kind, String id) =>
    find.descendant(of: _field(kind, id), matching: find.byType(EditableText));

/// The text the phone field [id] of [kind] shows.
String _shown(WidgetTester tester, String kind, String id) =>
    tester.widget<EditableText>(_input(kind, id)).controller.text;

/// The country button of the phone field: its flag and calling code.
Finder _country(String kind, String id) => find.descendant(
  of: _field(kind, id),
  matching: find.byKey(const ValueKey<String>('phone-country')),
);

CreateFormPageState _form(WidgetTester tester) =>
    tester.state<CreateFormPageState>(find.byType(CreateFormPage));

/// Opens the form of [kind] on a device in [region].
Future<ProviderContainer> _open(
  WidgetTester tester,
  String kind, {
  String region = 'US',
  Size size = phoneSize,
  FakeCodeMaker? maker,
}) async {
  tester.platformDispatcher.localesTestValue = <Locale>[Locale('en', region)];
  tester.platformDispatcher.localeTestValue = Locale('en', region);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);
  final ProviderContainer c = await pumpApp(tester, size: size, maker: maker);
  c.read(routerProvider).go(createFormPath(kind));
  await tester.pumpAndSettle();
  return c;
}

Future<void> _type(WidgetTester tester, Finder input, String text) async {
  await tester.enterText(input, text);
  await tester.pumpAndSettle();
}

/// Leaves the field: the keyboard's Done.
Future<void> _leave(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

/// The formatter's answer to typing [typed] over [before].
TextEditingValue _edit(
  IsoCode? country,
  String before,
  String typed, {
  int? caret,
}) => PhoneInputFormatter(() => country).formatEditUpdate(
  TextEditingValue(
    text: before,
    selection: TextSelection.collapsed(offset: before.length),
  ),
  TextEditingValue(
    text: typed,
    selection: TextSelection.collapsed(offset: caret ?? typed.length),
  ),
);

void main() {
  group('phone numbers', () {
    test('digits are grouped as their country writes them', () {
      expect(formatPhoneDigits('91234567', IsoCode.AM), '91 234567');
      expect(formatPhoneDigits('091234567', IsoCode.AM), '091 234567');
      expect(formatPhoneDigits('2025550119', IsoCode.US), '(202) 555-0119');
      expect(formatPhoneDigits('202555', IsoCode.US), contains('202'));
      expect(formatPhoneDigits('9161234567', IsoCode.RU), '916 123-45-67');
      expect(formatPhoneDigits('91234567', null), '91234567');
      expect(formatPhoneDigits('', IsoCode.AM), '');
    });

    test('a code holds the number in E.164', () {
      expect(phoneE164('91 234567', IsoCode.AM), '+37491234567');
      expect(phoneE164('091 234567', IsoCode.AM), '+37491234567');
      expect(phoneE164('+374 91 234567', IsoCode.US), '+37491234567');
      expect(phoneE164('(202) 555-0119', IsoCode.US), '+12025550119');
      // No country and no + code: as typed.
      expect(phoneE164(' 91234567 ', null), '91234567');
      expect(phoneE164('+374 91 234567', null), '+37491234567');
    });

    test('a whole number is split into its country and its digits', () {
      expect(phoneFieldOf('+37491234567'), ('91 234567', 'AM'));
      expect(phoneFieldOf('+1 202 555 0119'), ('(202) 555-0119', 'US'));
      expect(phoneFieldOf('091234567'), ('091234567', ''));
      expect(phoneFieldOf('+'), ('+', ''));
    });

    test('validity is checked against the country', () {
      expect(phoneValid('91 234567', IsoCode.AM), isTrue);
      expect(phoneValid('123', IsoCode.AM), isFalse);
      expect(phoneValid('91234567', null), isFalse);
      expect(phoneValid('', IsoCode.AM), isNull);
    });

    test('flags and calling codes', () {
      expect(countryFlag(IsoCode.AM), '🇦🇲');
      expect(callingCode(IsoCode.AM), '+374');
      expect(countryName(IsoCode.AM), 'Armenia');
      // Every country has a name.
      for (final IsoCode c in IsoCode.values) {
        expect(countryName(c), isNot(c.name), reason: c.name);
      }
    });

    test('the device region is the first country', () {
      expect(phoneCountry('AM'), IsoCode.AM);
      expect(phoneCountry(''), isNull);
      expect(phoneCountry('ZZ'), isNull);
    });

    test('the formatter groups as it is typed and keeps the caret', () {
      final TextEditingValue v = _edit(IsoCode.AM, '91 23456', '91 234567');
      expect(v.text, '91 234567');
      expect(v.selection.baseOffset, v.text.length);
      // A digit typed in the middle: the caret stays after it.
      final TextEditingValue mid = _edit(
        IsoCode.AM,
        '91 23456',
        '981 23456',
        caret: 2,
      );
      expect(mid.text, '98 123456');
      expect(mid.selection.baseOffset, 2);
      // A separator deleted alone takes the digit before it.
      final TextEditingValue back = _edit(
        IsoCode.AM,
        '91 234567',
        '91234567',
        caret: 2,
      );
      expect(digitsOf(back.text), '9234567');
      expect(back.selection.baseOffset, 1);
      // A whole number is left as typed, for the field to read.
      expect(_edit(IsoCode.AM, '', '+1 202').text, '+1 202');
      // Letters are dropped.
      expect(_edit(null, '', '+374abc').text, '+374');
    });
  });

  group('the drafts', () {
    test('Phone, SMS and contact hold E.164', () {
      final DraftBuild phone = buildDraft(
        draftOf(CreateKind.phone, <String, String>{
          'number': '91 234567',
          'numberCountry': 'AM',
        }),
      );
      expect(phone.payload, 'tel:+37491234567');
      final DraftBuild sms = buildDraft(
        draftOf(CreateKind.sms, <String, String>{
          'number': '91 234567',
          'numberCountry': 'AM',
          'message': 'Hi',
        }),
      );
      expect(sms.payload, startsWith('SMSTO:+37491234567'));
      final DraftBuild contact = buildDraft(
        draftOf(CreateKind.contact, <String, String>{
          'name': 'Lilit',
          'phones': '91 234567',
          'phonesCountry': 'AM',
        }),
      );
      expect(contact.payload, contains('TEL:+37491234567'));
    });

    test('a number that is not valid still makes a code', () {
      final DraftBuild b = buildDraft(
        draftOf(CreateKind.phone, <String, String>{
          'number': '123',
          'numberCountry': 'AM',
        }),
      );
      expect(b.ok, isTrue);
      expect(b.payload, 'tel:+374123');
    });

    test('Edit a copy gives the country and the grouped number', () {
      CreateDraft copy(String text) => draftOfScan(code(text))!;
      final CreateDraft tel = copy('tel:+37491234567');
      expect(tel.kind, CreateKind.phone);
      expect(tel.value('number'), '91 234567');
      expect(tel.value('numberCountry'), 'AM');
      expect(buildDraft(tel).payload, 'tel:+37491234567');

      final CreateDraft sms = copy('SMSTO:+12025550119:Hi');
      expect(sms.value('number'), '(202) 555-0119');
      expect(sms.value('numberCountry'), 'US');
      expect(buildDraft(sms).payload, startsWith('SMSTO:+12025550119'));

      // A number without its + code is kept as read, with no country.
      final CreateDraft local = copy('tel:091234567');
      expect(local.value('number'), '091234567');
      expect(local.value('numberCountry'), '');
      expect(buildDraft(local).payload, 'tel:091234567');
    });
  });

  group('the phone field', () {
    testWidgets('starts in the device region and groups as it is typed', (
      WidgetTester tester,
    ) async {
      final FakeCodeMaker maker = FakeCodeMaker();
      await _open(tester, 'phone', maker: maker);
      expect(
        find.descendant(
          of: _country('phone', 'number'),
          matching: find.text('🇺🇸 +1'),
        ),
        findsOneWidget,
      );
      await _type(tester, _input('phone', 'number'), '2025550119');
      expect(_shown(tester, 'phone', 'number'), '(202) 555-0119');
      expect(maker.encoded.last.payload, 'tel:+12025550119');
      expect(_form(tester).draft.value('numberCountry'), 'US');
      await endApp(tester);
    });

    testWidgets('a pasted whole number switches the country', (
      WidgetTester tester,
    ) async {
      final FakeCodeMaker maker = FakeCodeMaker();
      await _open(tester, 'phone', maker: maker);
      await _type(tester, _input('phone', 'number'), '+374 91 234567');
      expect(_shown(tester, 'phone', 'number'), '91 234567');
      expect(
        find.descendant(
          of: _country('phone', 'number'),
          matching: find.text('🇦🇲 +374'),
        ),
        findsOneWidget,
      );
      expect(_form(tester).draft.value('numberCountry'), 'AM');
      expect(maker.encoded.last.payload, 'tel:+37491234567');
      await endApp(tester);
    });

    testWidgets('a country picked from the searched list regroups the '
        'number', (WidgetTester tester) async {
      final FakeCodeMaker maker = FakeCodeMaker();
      await _open(tester, 'sms', maker: maker);
      await _type(tester, _input('sms', 'number'), '91234567');

      await tester.tap(_country('sms', 'number'));
      await tester.pumpAndSettle();
      final Finder search = find.descendant(
        of: find.byKey(const ValueKey<String>('zx-dropdown-search')),
        matching: find.byType(EditableText),
      );
      expect(search, findsOneWidget);
      await tester.enterText(search, 'armen');
      await tester.pumpAndSettle();
      expect(find.text('🇦🇲  Armenia'), findsOneWidget);
      expect(find.text('🇺🇸  United States'), findsNothing);
      // The keyboard picks the first match.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(_form(tester).draft.value('numberCountry'), 'AM');
      expect(_shown(tester, 'sms', 'number'), '91 234567');
      expect(maker.encoded.last.payload, startsWith('SMSTO:+37491234567'));

      // A search by calling code finds the country too.
      await tester.tap(_country('sms', 'number'));
      await tester.pumpAndSettle();
      await tester.enterText(search, '+7');
      await tester.pumpAndSettle();
      expect(find.text('🇷🇺  Russia'), findsOneWidget);
      await tester.tap(find.text('🇷🇺  Russia'));
      await tester.pumpAndSettle();
      expect(_form(tester).draft.value('numberCountry'), 'RU');
      await endApp(tester);
    });

    testWidgets('a number that is not valid is pointed out, the code is '
        'still made', (WidgetTester tester) async {
      final FakeCodeMaker maker = FakeCodeMaker();
      await _open(tester, 'phone', region: 'AM', maker: maker);
      await _type(tester, _input('phone', 'number'), '123');
      // Not while typing.
      expect(
        find.text("This doesn't look like a number of this country"),
        findsNothing,
      );
      await _leave(tester);
      expect(
        find.text("This doesn't look like a number of this country"),
        findsOneWidget,
      );
      expect(maker.encoded.last.payload, 'tel:+374123');

      await _type(tester, _input('phone', 'number'), '91234567');
      await _leave(tester);
      expect(
        find.text("This doesn't look like a number of this country"),
        findsNothing,
      );
      await endApp(tester);
    });

    testWidgets('a contact keeps its phone in E.164', (
      WidgetTester tester,
    ) async {
      final FakeCodeMaker maker = FakeCodeMaker();
      await _open(tester, 'contact', region: 'AM', maker: maker);
      await _type(tester, _input('contact', 'name'), 'Lilit Ohanyan');
      await tester.ensureVisible(_field('contact', 'phones'));
      await _type(tester, _input('contact', 'phones'), '091234567');
      expect(_shown(tester, 'contact', 'phones'), '091 234567');
      expect(maker.encoded.last.payload, contains('TEL:+37491234567'));
      await endApp(tester);
    });

    testWidgets('a made code opens again with its country and number', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await _open(tester, 'phone');
      await _type(tester, _input('phone', 'number'), '+374 91 234567');
      await tester.tap(find.bySemanticsLabel('Save to My codes'));
      await tester.pumpAndSettle();
      final AppDatabase db = c.read(databaseProvider);
      final CodeRow row = (await tester.runAsync(
        () => db.select(db.codes).getSingle(),
      ))!;
      expect(row.payload, 'tel:+37491234567');

      c.read(routerProvider).go(createFormPath('phone', from: row.id));
      for (int i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.pumpAndSettle();
      expect(_form(tester).editing, isTrue);
      expect(_form(tester).draft.value('numberCountry'), 'AM');
      expect(_shown(tester, 'phone', 'number'), '91 234567');
      expect(
        find.descendant(
          of: _country('phone', 'number'),
          matching: find.text('🇦🇲 +374'),
        ),
        findsOneWidget,
      );
      await endApp(tester);
    });

    for (final (String name, Size size, double scale)
        in <(String, Size, double)>[
          ('portrait', phoneSize, 1),
          ('landscape', const Size(844, 390), 1),
          ('portrait, text 200 %', phoneSize, 2),
          ('narrow, text 200 %', const Size(320, 640), 2),
          ('wide', desktopSize, 1),
        ]) {
      testWidgets('the field and its list fit: $name', (
        WidgetTester tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _open(tester, 'phone', region: 'AM', size: size);
        await _type(tester, _input('phone', 'number'), '91234567');
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(_country('phone', 'number'));
        await tester.pumpAndSettle();
        await tester.tap(_country('phone', 'number'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('zx-dropdown-search')),
          findsOneWidget,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('zx-dropdown-search')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
        await endApp(tester);
      });
    }
  });
}
