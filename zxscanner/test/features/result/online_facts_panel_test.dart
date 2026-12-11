import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:zxscanner/features/result/result_code.dart';
import 'package:zxscanner/platform/online_facts.dart';

import 'support.dart';

class _Facts implements FactsService {
  final List<FactsQuery> asked = <FactsQuery>[];
  bool offline = false;

  @override
  Future<Facts?> lookUp(FactsQuery query) async {
    asked.add(query);
    if (offline) {
      throw const FactsUnavailable('Open Food Facts');
    }
    return Facts(
      title: 'Pencil HB',
      subtitle: 'Faber-Castell',
      source: 'Open Food Facts',
      link: Uri.parse('https://world.openfoodfacts.org/product/1'),
    );
  }
}

/// Lets the lookup answer, then the frames settle.
Future<void> _answer(WidgetTester tester) async {
  for (int i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('Look up asks once, then shows what the service knows', (
    WidgetTester tester,
  ) async {
    final _Facts facts = _Facts();
    await pumpResult(
      tester,
      ResultCode.read(code('4006381333931', format: BarcodeFormat.ean13)),
      overrides: <Override>[factsServiceProvider.overrideWithValue(facts)],
    );
    expect(find.text('Online details are off', skipOffstage: false), findsOne);
    await tapButton(tester, 'Look up');
    expect(find.text('Look up products online?'), findsOneWidget);
    // Not now leaves it off and asks nothing.
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(facts.asked, isEmpty);

    await tapButton(tester, 'Look up');
    await tester.tap(find.text('Turn on'));
    await _answer(tester);
    expect(
      facts.asked.single,
      const FactsQuery(FactsKind.product, '4006381333931'),
    );
    expect(find.text('Pencil HB', skipOffstage: false), findsOneWidget);
    expect(find.text('Faber-Castell', skipOffstage: false), findsOneWidget);
    expect(
      find.text('Open on Open Food Facts', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('a book is looked up by its ISBN; offline offers Try again', (
    WidgetTester tester,
  ) async {
    final _Facts facts = _Facts()..offline = true;
    await pumpResult(
      tester,
      ResultCode.read(code('9780306406157', format: BarcodeFormat.ean13)),
      overrides: <Override>[factsServiceProvider.overrideWithValue(facts)],
    );
    await tapButton(tester, 'Look up');
    await tester.tap(find.text('Turn on'));
    await _answer(tester);
    expect(facts.asked.single.kind, FactsKind.book);
    expect(
      find.text("Can't reach Open Library now", skipOffstage: false),
      findsOneWidget,
    );
    facts.offline = false;
    await tapButton(tester, 'Try again');
    await _answer(tester);
    expect(find.text('Pencil HB', skipOffstage: false), findsOneWidget);
  });

  testWidgets('a periodical has no service, so nothing says it is off', (
    WidgetTester tester,
  ) async {
    // ISSN 0317-8471 as an EAN-13.
    await pumpResult(
      tester,
      ResultCode.read(code('9770317847001', format: BarcodeFormat.ean13)),
    );
    expect(find.text('ISSN 0317-8471', skipOffstage: false), findsWidgets);
    expect(
      find.text('Online details are off', skipOffstage: false),
      findsNothing,
    );
    expect(find.text('Look up', skipOffstage: false), findsNothing);
  });
}
