import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/online_facts.dart';
import 'package:zxscanner/platform/online_facts.dart';

import 'support.dart';

/// Answers from [answers]; throws [FactsUnavailable] while [offline].
class FakeFactsService implements FactsService {
  FakeFactsService(this.answers);

  final Map<String, Facts?> answers;
  bool offline = false;
  int asked = 0;

  @override
  Future<Facts?> lookUp(FactsQuery query) async {
    asked++;
    if (offline) {
      throw const FactsUnavailable('Open Food Facts');
    }
    return answers[query.number];
  }
}

void main() {
  late AppDatabase db;
  late FakeFactsService service;
  late OnlineFactsRepository facts;
  const Facts water = Facts(title: 'Water', source: 'Open Food Facts');
  const FactsQuery query = FactsQuery(FactsKind.product, '4850001234567');

  setUp(() {
    // The test clock moves 1 s a reading; a day apart is set by hand.
    db = testDatabase();
    service = FakeFactsService(<String, Facts?>{'4850001234567': water});
    facts = OnlineFactsRepository(db, service);
  });

  tearDown(() => db.close());

  test('an answer is asked once and kept', () async {
    expect(await facts.lookUp(query), water);
    expect(await facts.lookUp(query), water);
    expect(service.asked, 1);
  });

  test('"nobody knows" is kept too', () async {
    const FactsQuery unknown = FactsQuery(FactsKind.product, '0000');
    expect(await facts.lookUp(unknown), isNull);
    expect(await facts.lookUp(unknown), isNull);
    expect(service.asked, 1);
  });

  test('an old answer is asked again, and kept when offline', () async {
    await facts.lookUp(query);
    await db
        .update(db.onlineFacts)
        .write(
          OnlineFactsCompanion(fetchedAt: Value<DateTime>(DateTime.utc(2020))),
        );
    service.offline = true;
    expect(await facts.lookUp(query), water);
    expect(service.asked, 2);
  });

  test('offline with nothing kept says so', () async {
    service.offline = true;
    await expectLater(facts.lookUp(query), throwsA(isA<FactsUnavailable>()));
  });
}
