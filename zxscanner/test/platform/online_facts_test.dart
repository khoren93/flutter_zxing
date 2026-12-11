import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zxscanner/platform/online_facts.dart';

/// A client that answers each host from [answers]: a JSON body, a status
/// code, or a thrown error for `null`.
MockClient _client(Map<String, Object?> answers, {List<Uri>? asked}) =>
    MockClient((http.Request request) async {
      asked?.add(request.url);
      expect(request.headers['User-Agent'], startsWith('ZXScanner/'));
      final Object? answer = answers[request.url.host];
      return switch (answer) {
        final int status => http.Response('', status),
        final Map<String, Object?> json => http.Response.bytes(
          utf8.encode(jsonEncode(json)),
          200,
        ),
        _ => throw http.ClientException('offline'),
      };
    });

void main() {
  test('a product from Open Food Facts', () async {
    final List<Uri> asked = <Uri>[];
    final Facts? facts = await HttpFactsService(
      _client(<String, Object?>{
        'world.openfoodfacts.org': <String, Object?>{
          'status': 1,
          'product': <String, Object?>{
            'product_name': 'Mineral water',
            'brands': 'Jermuk',
            'quantity': '500 ml',
            'nutriscore_grade': 'a',
            'categories': 'Beverages, Waters, Mineral waters, Sparkling',
          },
        },
      }, asked: asked),
    ).lookUp(const FactsQuery(FactsKind.product, '4850001234567'));
    expect(facts!.title, 'Mineral water');
    expect(facts.subtitle, 'Jermuk · 500 ml');
    expect(facts.details, <String>[
      'Nutri-Score A',
      'Beverages, Waters, Mineral waters',
    ]);
    expect(facts.source, 'Open Food Facts');
    // Only the number goes out.
    expect(asked.single.path, '/api/v2/product/4850001234567.json');
  });

  test(
    'a product Open Food Facts lacks comes from Open Beauty Facts',
    () async {
      final Facts? facts = await HttpFactsService(
        _client(<String, Object?>{
          'world.openfoodfacts.org': <String, Object?>{'status': 0},
          'world.openbeautyfacts.org': <String, Object?>{
            'status': 1,
            'product': <String, Object?>{'product_name': 'Sun cream SPF 50'},
          },
        }),
      ).lookUp(const FactsQuery(FactsKind.product, '3600523000000'));
      expect(facts!.title, 'Sun cream SPF 50');
      expect(facts.source, 'Open Beauty Facts');
    },
  );

  test('a book from Open Library, else Google Books', () async {
    final Facts? library = await HttpFactsService(
      _client(<String, Object?>{
        'openlibrary.org': <String, Object?>{
          'docs': <Object?>[
            <String, Object?>{
              'title': 'The Pragmatic Programmer',
              'author_name': <String>['Andrew Hunt', 'David Thomas'],
              'publisher': <String>['Addison-Wesley', 'Other'],
              'first_publish_year': 1999,
              'number_of_pages_median': 321,
            },
          ],
        },
      }),
    ).lookUp(const FactsQuery(FactsKind.book, '9780201616224'));
    expect(library!.subtitle, 'Andrew Hunt, David Thomas');
    expect(library.details, <String>['Addison-Wesley · 1999', '321 p.']);

    final Facts? google = await HttpFactsService(
      _client(<String, Object?>{
        'openlibrary.org': <String, Object?>{'docs': <Object?>[]},
        'www.googleapis.com': <String, Object?>{
          'items': <Object?>[
            <String, Object?>{
              'volumeInfo': <String, Object?>{
                'title': 'Mathematical Methods',
                'authors': <String>['A. Author'],
                'publishedDate': '1989',
              },
            },
          ],
        },
      }),
    ).lookUp(const FactsQuery(FactsKind.book, '9780306406157'));
    expect(google!.title, 'Mathematical Methods');
    expect(google.source, 'Google Books');
  });

  test('a vehicle from NHTSA vPIC', () async {
    final Facts? facts = await HttpFactsService(
      _client(<String, Object?>{
        'vpic.nhtsa.dot.gov': <String, Object?>{
          'Results': <Object?>[
            <String, Object?>{
              'Make': 'HONDA',
              'Model': 'Civic',
              'ModelYear': '2003',
              'BodyClass': 'Coupe',
              'FuelTypePrimary': 'Gasoline',
              'PlantCity': 'Alliston',
              'PlantCountry': 'Canada',
            },
          ],
        },
      }),
    ).lookUp(const FactsQuery(FactsKind.vehicle, '1HGCM82633A004352'));
    expect(facts!.title, 'HONDA Civic');
    expect(facts.subtitle, '2003');
    expect(facts.details, <String>['Coupe · Gasoline', 'Alliston, Canada']);
  });

  test('nobody knows it, or nobody can be asked', () async {
    expect(
      await HttpFactsService(
        _client(<String, Object?>{'vpic.nhtsa.dot.gov': 404}),
      ).lookUp(const FactsQuery(FactsKind.vehicle, 'X')),
      isNull,
    );
    await expectLater(
      HttpFactsService(_client(<String, Object?>{}))
          .lookUp(const FactsQuery(FactsKind.product, '1')),
      throwsA(isA<FactsUnavailable>()),
    );
  });

  test('facts survive JSON', () {
    final Facts facts = Facts(
      title: 'T',
      subtitle: 'S',
      details: const <String>['a', 'b'],
      source: 'Open Library',
      link: Uri.parse('https://openlibrary.org/isbn/1'),
    );
    expect(Facts.fromJson(facts.toJson()), facts);
  });
}
