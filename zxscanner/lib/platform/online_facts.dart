import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// What a number is looked up as.
enum FactsKind {
  /// A product barcode (EAN, UPC): Open Food Facts, then Open Beauty Facts.
  product,

  /// An ISBN: Open Library, then Google Books.
  book,

  /// A VIN: NHTSA vPIC.
  vehicle,
}

/// One number to look up.
@immutable
final class FactsQuery {
  const FactsQuery(this.kind, this.number);

  final FactsKind kind;
  final String number;

  /// The key of its answer in the database.
  String get key => '${kind.name}:$number';

  @override
  bool operator ==(Object other) =>
      other is FactsQuery && other.kind == kind && other.number == number;

  @override
  int get hashCode => Object.hash(kind, number);
}

/// What a service knows about a number: a [title], a [subtitle] such as
/// the brand or the author, a few [details], the [source] that answered
/// and a [link] to its page.
@immutable
final class Facts {
  const Facts({
    required this.title,
    required this.source,
    this.subtitle,
    this.details = const <String>[],
    this.link,
  });

  factory Facts.fromJson(Map<String, Object?> json) => Facts(
    title: json['title']! as String,
    source: json['source']! as String,
    subtitle: json['subtitle'] as String?,
    details: <String>[
      for (final Object? d in json['details'] as List<Object?>? ?? <Object?>[])
        d! as String,
    ],
    link: switch (json['link']) {
      final String l => Uri.tryParse(l),
      _ => null,
    },
  );

  final String title;
  final String? subtitle;
  final List<String> details;

  /// The service: "Open Food Facts".
  final String source;
  final Uri? link;

  Map<String, Object?> toJson() => <String, Object?>{
    'title': title,
    'source': source,
    if (subtitle != null) 'subtitle': subtitle,
    if (details.isNotEmpty) 'details': details,
    if (link != null) 'link': link.toString(),
  };

  @override
  bool operator ==(Object other) =>
      other is Facts &&
      other.title == title &&
      other.subtitle == subtitle &&
      listEquals(other.details, details) &&
      other.source == source &&
      other.link == link;

  @override
  int get hashCode =>
      Object.hash(title, subtitle, Object.hashAll(details), source, link);
}

/// A service could not be reached, or answered with an error.
class FactsUnavailable implements Exception {
  const FactsUnavailable(this.source);

  final String source;

  @override
  String toString() => 'FactsUnavailable($source)';
}

/// Asks the services on the internet. Only called for a feature the user
/// turned on.
abstract class FactsService {
  /// What the services know about [query]; `null` when none knows it.
  /// Throws [FactsUnavailable] when none could be asked.
  Future<Facts?> lookUp(FactsQuery query);

  /// The first service [query] goes to, for the page: "Open Food Facts".
  static String sourceOf(FactsKind kind) => switch (kind) {
    FactsKind.product => 'Open Food Facts',
    FactsKind.book => 'Open Library',
    FactsKind.vehicle => 'NHTSA vPIC',
  };
}

/// [FactsService] over HTTPS. It names itself only by the app, never by the
/// user, and sends nothing but the number.
class HttpFactsService implements FactsService {
  HttpFactsService([http.Client? client]) : _client = client ?? http.Client();

  final http.Client _client;

  static const Map<String, String> _headers = <String, String>{
    'User-Agent': 'ZXScanner/2.0 (+https://github.com/khoren93/flutter_zxing)',
    'Accept': 'application/json',
  };

  @override
  Future<Facts?> lookUp(FactsQuery query) => switch (query.kind) {
    FactsKind.product => _first(<Future<Facts?> Function()>[
      () => _openFacts('Open Food Facts', 'world.openfoodfacts.org', query),
      () => _openFacts('Open Beauty Facts', 'world.openbeautyfacts.org', query),
    ]),
    FactsKind.book => _first(<Future<Facts?> Function()>[
      () => _openLibrary(query.number),
      () => _googleBooks(query.number),
    ]),
    FactsKind.vehicle => _nhtsa(query.number),
  };

  /// The first answer of [services] in turn; unavailable only when every
  /// one that did not answer was unreachable.
  Future<Facts?> _first(List<Future<Facts?> Function()> services) async {
    FactsUnavailable? failed;
    for (final Future<Facts?> Function() service in services) {
      try {
        if (await service() case final Facts facts) {
          return facts;
        }
      } on FactsUnavailable catch (e) {
        failed ??= e;
      }
    }
    if (failed != null) {
      throw failed;
    }
    return null;
  }

  Future<Map<String, Object?>?> _get(String source, Uri url) async {
    final http.Response response;
    try {
      response = await _client
          .get(url, headers: _headers)
          .timeout(const Duration(seconds: 10));
    } on Object {
      throw FactsUnavailable(source);
    }
    if (response.statusCode == 404) {
      return null;
    }
    if (response.statusCode != 200) {
      throw FactsUnavailable(source);
    }
    try {
      return (jsonDecode(
        utf8.decode(response.bodyBytes),
      ) as Map<Object?, Object?>).cast<String, Object?>();
    } on Object {
      throw FactsUnavailable(source);
    }
  }

  Future<Facts?> _openFacts(
    String source,
    String host,
    FactsQuery query,
  ) async {
    final Map<String, Object?>? json = await _get(
      source,
      Uri.https(host, '/api/v2/product/${query.number}.json', <String, String>{
        'fields': 'product_name,brands,quantity,nutriscore_grade,categories',
      }),
    );
    final Object? product = json?['product'];
    if (json?['status'] != 1 || product is! Map) {
      return null;
    }
    final Map<String, Object?> p = product.cast<String, Object?>();
    final String? name = _text(p['product_name']);
    if (name == null) {
      return null;
    }
    final String? grade = _text(p['nutriscore_grade']);
    return Facts(
      title: name,
      subtitle: _join(<String?>[_text(p['brands']), _text(p['quantity'])]),
      details: <String>[
        if (grade != null && RegExp(r'^[a-e]$').hasMatch(grade))
          'Nutri-Score ${grade.toUpperCase()}',
        if (_text(p['categories']) case final String c)
          c.split(',').take(3).map((String s) => s.trim()).join(', '),
      ],
      source: source,
      link: Uri.https(host, '/product/${query.number}'),
    );
  }

  Future<Facts?> _openLibrary(String isbn) async {
    const String source = 'Open Library';
    final Map<String, Object?>? json = await _get(
      source,
      Uri.https('openlibrary.org', '/search.json', <String, String>{
        'isbn': isbn,
        'fields':
            'title,author_name,first_publish_year,publisher,'
            'number_of_pages_median,key',
        'limit': '1',
      }),
    );
    final Object? docs = json?['docs'];
    if (docs is! List || docs.isEmpty || docs.first is! Map) {
      return null;
    }
    final Map<String, Object?> d = (docs.first as Map<Object?, Object?>)
        .cast<String, Object?>();
    final String? title = _text(d['title']);
    if (title == null) {
      return null;
    }
    return Facts(
      title: title,
      subtitle: _names(d['author_name']),
      details: <String>[
        ?_join(<String?>[
          _names(d['publisher'], max: 1),
          _text(d['first_publish_year']),
        ]),
        if (d['number_of_pages_median'] case final int pages) '$pages p.',
      ],
      source: source,
      link: Uri.https('openlibrary.org', '/isbn/$isbn'),
    );
  }

  Future<Facts?> _googleBooks(String isbn) async {
    const String source = 'Google Books';
    final Map<String, Object?>? json = await _get(
      source,
      Uri.https('www.googleapis.com', '/books/v1/volumes', <String, String>{
        'q': 'isbn:$isbn',
        'maxResults': '1',
      }),
    );
    final Object? items = json?['items'];
    if (items is! List || items.isEmpty || items.first is! Map) {
      return null;
    }
    final Object? info = (items.first as Map<Object?, Object?>)['volumeInfo'];
    if (info is! Map) {
      return null;
    }
    final Map<String, Object?> v = info.cast<String, Object?>();
    final String? title = _text(v['title']);
    if (title == null) {
      return null;
    }
    return Facts(
      title: title,
      subtitle: _names(v['authors']),
      details: <String>[
        ?_join(<String?>[_text(v['publisher']), _text(v['publishedDate'])]),
        if (v['pageCount'] case final int pages) '$pages p.',
      ],
      source: source,
      link: switch (v['infoLink']) {
        final String l => Uri.tryParse(l),
        _ => null,
      },
    );
  }

  Future<Facts?> _nhtsa(String vin) async {
    const String source = 'NHTSA vPIC';
    final Map<String, Object?>? json = await _get(
      source,
      Uri.https(
        'vpic.nhtsa.dot.gov',
        '/api/vehicles/DecodeVinValues/$vin',
        <String, String>{'format': 'json'},
      ),
    );
    final Object? results = json?['Results'];
    if (results is! List || results.isEmpty || results.first is! Map) {
      return null;
    }
    final Map<String, Object?> r = (results.first as Map<Object?, Object?>)
        .cast<String, Object?>();
    final String? make = _text(r['Make']);
    if (make == null) {
      return null;
    }
    return Facts(
      title: _join(<String?>[make, _text(r['Model'])], ' ')!,
      subtitle: _text(r['ModelYear']),
      details: <String>[
        ?_join(<String?>[_text(r['BodyClass']), _text(r['FuelTypePrimary'])]),
        ?_join(<String?>[
          _text(r['PlantCity']),
          _text(r['PlantCountry']),
        ], ', '),
      ],
      source: source,
      link: Uri.https(
        'vpic.nhtsa.dot.gov',
        '/decoder/Decoder',
        <String, String>{'VIN': vin},
      ),
    );
  }

  static String? _text(Object? value) => switch (value) {
    final String s when s.trim().isNotEmpty && s.trim() != 'Not Applicable' =>
      s.trim(),
    final int n => '$n',
    _ => null,
  };

  static String? _names(Object? value, {int max = 3}) => switch (value) {
    final List<Object?> names when names.isNotEmpty =>
      names.whereType<String>().take(max).join(', '),
    _ => null,
  };

  static String? _join(List<String?> parts, [String by = ' · ']) {
    final List<String> present = parts.whereType<String>().toList();
    return present.isEmpty ? null : present.join(by);
  }
}

/// The services; tests replace them with a fake.
final Provider<FactsService> factsServiceProvider = Provider<FactsService>(
  (Ref ref) => HttpFactsService(),
);
