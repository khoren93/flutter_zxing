import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon;
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/create/code_design.dart';
import 'package:zxscanner/features/create/code_image.dart';
import 'package:zxscanner/features/create/create_data.dart';
import 'package:zxscanner/features/create/create_kinds.dart';
import 'package:zxscanner/features/create/create_page.dart';
import 'package:zxscanner/features/history/kept_thumbnail.dart';

import '../../support/app.dart';
import '../../support/fake_capabilities.dart';

/// Runs [work] on the database: drift needs real time, not the test's.
Future<T> _db<T>(WidgetTester tester, Future<T> Function() work) async =>
    (await tester.runAsync(work)) as T;

/// Pumps until [finder] finds something: History's streams answer in real
/// time.
Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  await tester.runAsync(() async {
    for (int i = 0; i < 300 && finder.evaluate().isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await tester.pump();
    }
  });
  await tester.pumpAndSettle();
}

/// Closes the app so drift's stream timers run out.
Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// A Telegram link made in Create with a link sign in the middle, as
/// History keeps it.
NewCode _telegram({String title = 't.me/durov'}) => NewCode(
  origin: CodeOrigin.created,
  format: 'qrCode',
  payload: 'https://t.me/durov',
  kind: 'url',
  title: title,
  design: const SavedDesign(
    style: CodeDesign(
      color: Color(0xFF229ED9),
      logo: LogoDesign(sign: LogoSign.link),
    ),
    kind: CreateKind.link,
    values: <String, String>{
      'linkTo': 'service',
      'service': 'telegram',
      'value': '@durov',
    },
  ).encode(),
);

void main() {
  testWidgets('a Telegram link made in Create is named by its user name', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(
      tester,
      capabilities: FakeCapabilities(startsOnCamera: false),
    );
    c.read(routerProvider).go(createFormPath('link', service: 'telegram'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey<String>('create-link-value')),
        matching: find.byType(EditableText),
      ),
      '@durov',
    );
    await tester.pumpAndSettle();
    // The field's selection handle would cover the button under the
    // taller profile card.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Save to My codes'));
    await tester.pumpAndSettle();
    final AppDatabase db = c.read(databaseProvider);
    final CodeRow saved = (await _db(
      tester,
      () => db.select(db.codes).get(),
    )).single;
    expect(saved.payload, 'https://t.me/durov');
    expect(saved.title, 't.me/durov');

    c.read(routerProvider).go(AppSection.history.path);
    await _waitFor(tester, find.text('t.me/durov'));
    expect(find.text('t.me/durov'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('a link kept as its host alone shows the user name in History', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(
      tester,
      capabilities: FakeCapabilities(startsOnCamera: false),
    );
    await _db(
      tester,
      () => c.read(historyProvider).add(_telegram(title: 't.me')),
    );
    c.read(routerProvider).go(AppSection.history.path);
    await _waitFor(tester, find.text('t.me/durov'));
    expect(find.text('t.me/durov'), findsOneWidget);
    expect(find.text('t.me'), findsNothing);
    await _end(tester);
  });

  testWidgets('the result page draws a made code with its design', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    final CodeRow row = await _db(
      tester,
      () => c.read(historyProvider).add(_telegram()),
    );
    c.read(routerProvider).go(resultPath(row.id));
    await _waitFor(tester, find.byType(BarcodeView));

    final Finder thumb = find.byType(CodeThumb);
    expect(thumb, findsOneWidget);
    expect(find.byType(KeptThumbnail), findsNothing);
    final Finder drawn = find.descendant(
      of: thumb,
      matching: find.byType(BarcodeView),
    );
    expect(drawn, findsOneWidget, reason: 'the code, not an icon');
    expect(
      find.descendant(of: thumb, matching: find.byType(ScannerIcon)),
      findsNothing,
    );
    final CodeImage image = tester.widget(
      find.descendant(of: thumb, matching: find.byType(CodeImage)),
    );
    expect(image.spec.payload, 'https://t.me/durov');
    expect(image.style.logo, isNotNull, reason: 'the logo in the middle');
    expect(image.style.color, const Color(0xFF229ED9));

    // The details page shows it the same way.
    c.read(routerProvider).go(resultDetailsPath(row.id));
    await _waitFor(tester, find.byType(CodeThumb));
    expect(
      find.descendant(
        of: find.byType(CodeThumb),
        matching: find.byType(BarcodeView),
      ),
      findsOneWidget,
    );
    await _end(tester);
  });
}
