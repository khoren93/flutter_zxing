import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../features/settings/online.dart';
import '../platform/online_facts.dart';
import 'db/database.dart';
import 'providers.dart';

/// Facts by number, asked once and kept in the database: an answer is
/// reused for [maxAge]; without the internet an older one still shows.
class OnlineFactsRepository {
  OnlineFactsRepository(this._db, this._service);

  final AppDatabase _db;
  final FactsService _service;

  /// How long an answer is reused before it is asked again.
  static const Duration maxAge = Duration(days: 30);

  /// What is known about [query]: kept, or asked now. `null` when no
  /// service knows the number; throws [FactsUnavailable] when none could
  /// be asked and nothing is kept.
  Future<Facts?> lookUp(FactsQuery query) async {
    final OnlineFactRow? kept =
        await (_db.select(_db.onlineFacts)
              ..where(($OnlineFactsTable f) => f.key.equals(query.key)))
            .getSingleOrNull();
    final DateTime now = _db.now();
    if (kept != null && now.difference(kept.fetchedAt) < maxAge) {
      return _decode(kept.value);
    }
    final Facts? facts;
    try {
      facts = await _service.lookUp(query);
    } on FactsUnavailable {
      if (kept != null) {
        return _decode(kept.value);
      }
      rethrow;
    }
    await _db
        .into(_db.onlineFacts)
        .insertOnConflictUpdate(
          OnlineFactsCompanion.insert(
            key: query.key,
            value: Value<String?>(
              facts == null ? null : jsonEncode(facts.toJson()),
            ),
            fetchedAt: now,
          ),
        );
    return facts;
  }

  /// Forgets every kept answer.
  Future<void> clear() => _db.delete(_db.onlineFacts).go();

  static Facts? _decode(String? json) => json == null
      ? null
      : Facts.fromJson(
          (jsonDecode(json) as Map<Object?, Object?>).cast<String, Object?>(),
        );
}

/// The facts of every number, kept.
final Provider<OnlineFactsRepository> onlineFactsProvider =
    Provider<OnlineFactsRepository>(
      (Ref ref) => OnlineFactsRepository(
        ref.watch(databaseProvider),
        ref.watch(factsServiceProvider),
      ),
    );

/// The online feature that looks [kind] up.
OnlineFeature featureOf(FactsKind kind) => switch (kind) {
  FactsKind.product => OnlineFeature.products,
  FactsKind.book => OnlineFeature.books,
  FactsKind.vehicle => OnlineFeature.vehicles,
};

/// What is known about one number, asked only while its feature is on.
final FutureProviderFamily<Facts?, FactsQuery> factsProvider = FutureProvider
    .autoDispose
    .family<Facts?, FactsQuery>(
      (Ref ref, FactsQuery query) {
        if (!ref.watch(onlineFeaturesProvider).allows(featureOf(query.kind))) {
          return Future<Facts?>.value();
        }
        return ref.watch(onlineFactsProvider).lookUp(query);
      },
      // The page offers Try again; nothing is asked behind the user's back.
      retry: (int count, Object error) => null,
    );
