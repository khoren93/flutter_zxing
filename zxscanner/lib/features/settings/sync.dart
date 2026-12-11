import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/settings.dart';
import '../../data/sync/sync_engine.dart';
import '../../data/sync/sync_format.dart';
import '../../platform/sync/google_auth.dart';
import '../../platform/sync/sync_services.dart';
import '../scan/check_in.dart';
import 'privacy.dart';

/// Sync (Settings › Sync, board ZxsHistorySync): off until the user turns
/// it on, then History, folders, tags, styles, My codes and check-ins go to
/// the user's own iCloud or Google Drive, never to a server of ours.
@immutable
final class SyncSettings {
  const SyncSettings({
    this.on = false,
    this.place,
    this.account,
    this.lastSync,
    this.problem,
    this.peers = const <SyncPeer>[],
    this.codes,
    this.running = false,
  });

  /// Whether sync is on.
  final bool on;

  /// The place chosen; `null` for the first one offered.
  final SyncPlace? place;

  /// The signed-in Google account's address, when known.
  final String? account;

  /// When the last sync finished.
  final DateTime? lastSync;

  /// Why the last sync did not finish; `null` when it did.
  final SyncProblem? problem;

  /// The devices that sync, this one first, as of the last sync.
  final List<SyncPeer> peers;

  /// Codes in History after the last sync.
  final int? codes;

  /// A sync is going on now; not kept.
  final bool running;

  SyncSettings copyWith({
    bool? on,
    SyncPlace? place,
    String? Function()? account,
    DateTime? Function()? lastSync,
    SyncProblem? Function()? problem,
    List<SyncPeer>? peers,
    int? Function()? codes,
    bool? running,
  }) => SyncSettings(
    on: on ?? this.on,
    place: place ?? this.place,
    account: account == null ? this.account : account(),
    lastSync: lastSync == null ? this.lastSync : lastSync(),
    problem: problem == null ? this.problem : problem(),
    peers: peers ?? this.peers,
    codes: codes == null ? this.codes : codes(),
    running: running ?? this.running,
  );

  @override
  bool operator ==(Object other) =>
      other is SyncSettings &&
      other.on == on &&
      other.place == place &&
      other.account == account &&
      other.lastSync == lastSync &&
      other.problem == problem &&
      listEquals(other.peers, peers) &&
      other.codes == codes &&
      other.running == running;

  @override
  int get hashCode => Object.hash(
    on,
    place,
    account,
    lastSync,
    problem,
    Object.hashAll(peers),
    codes,
    running,
  );
}

/// Sync's settings and state. Kept between launches.
final NotifierProvider<SyncNotifier, SyncSettings> syncProvider =
    NotifierProvider<SyncNotifier, SyncSettings>(SyncNotifier.new);

/// The place in use: the chosen one if this system offers it, else the
/// first this build can use, else the first offered.
final Provider<SyncPlace> syncPlaceProvider = Provider<SyncPlace>(
  (Ref ref) => placeIn(
    ref.watch(syncServicesProvider),
    ref.watch(syncProvider.select((SyncSettings s) => s.place)),
  ),
);

/// See [syncPlaceProvider].
SyncPlace placeIn(SyncServices services, SyncPlace? chosen) {
  final List<SyncPlace> offered = services.places;
  if (offered.contains(chosen)) {
    return chosen!;
  }
  return offered.firstWhere(services.isSetUp, orElse: () => offered.first);
}

/// Turns sync on and off and runs it.
class SyncNotifier extends StoredNotifier<SyncSettings> {
  SyncNotifier() : super('sync', const SyncSettings());

  /// Where the engine keeps its marks: separate from [SyncSettings], and
  /// tied to the place and account it was made for.
  static const String _journalKey = 'sync.journal';

  bool _busy = false;

  @override
  SyncSettings decode(Object json) {
    final Map<String, Object?> map = json as Map<String, Object?>;
    return SyncSettings(
      on: readBool(map, 'on', false),
      place: SyncPlace.values.asNameMap()[map['place']],
      account: map['account'] as String?,
      lastSync: switch (map['lastSync']) {
        final int ms => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
        _ => null,
      },
      problem: SyncProblem.values.asNameMap()[map['problem']],
      peers: <SyncPeer>[
        for (final Object? p in (map['peers'] as List<Object?>?) ?? <Object?>[])
          ?SyncPeer.fromJson(p),
      ],
      codes: map['codes'] as int?,
    );
  }

  @override
  Object encode(SyncSettings value) => <String, Object?>{
    'on': value.on,
    'place': ?value.place?.name,
    'account': ?value.account,
    'lastSync': ?value.lastSync?.millisecondsSinceEpoch,
    'problem': ?value.problem?.name,
    'peers': <Object?>[for (final SyncPeer p in value.peers) p.toJson()],
    'codes': ?value.codes,
  };

  SyncServices get _services => ref.read(syncServicesProvider);

  SyncPlace get _place => placeIn(_services, state.place);

  /// Chooses where to sync; only while sync is off.
  void choose(SyncPlace place) {
    if (!state.on) {
      save(state.copyWith(place: place));
    }
  }

  /// Signs in when the place needs it, turns sync on, keeps History
  /// forever ([Retention.forever]), and syncs; also
  /// signs in again after [SyncProblem.signedOut]. Does nothing when the
  /// user cancels the sign-in.
  Future<void> turnOn() async {
    final SyncPlace at = _place;
    if (!_services.isSetUp(at)) {
      save(state.copyWith(problem: () => SyncProblem.notSetUp));
      return;
    }
    state = state.copyWith(running: true);
    final String? account;
    try {
      account = await _services.signIn(at);
    } on SignInCanceled {
      state = state.copyWith(running: false);
      return;
    } on SyncException catch (e) {
      state = state.copyWith(running: false);
      save(state.copyWith(problem: () => e.problem));
      return;
    } on Object {
      state = state.copyWith(running: false);
      save(state.copyWith(problem: () => SyncProblem.failed));
      return;
    }
    save(
      state.copyWith(
        on: true,
        place: at,
        account: () => account,
        problem: () => null,
        running: false,
      ),
    );
    // Synced History stays until the user deletes codes.
    await ref.read(privacyProvider.notifier).setKeep(Retention.forever);
    await syncNow();
  }

  /// Syncs now. [interactive] lets the place ask the user to sign in
  /// again: true for a tap, false at launch.
  Future<void> syncNow({bool interactive = true}) async {
    if (!state.on || _busy) {
      return;
    }
    _busy = true;
    state = state.copyWith(running: true);
    final SyncPlace at = _place;
    final AppDatabase db = ref.read(databaseProvider);
    final SettingsStore store = ref.read(settingsStoreProvider);
    final String owner = '${at.name}:${state.account ?? ''}';
    final Object? kept = store[_journalKey];
    final SyncJournal journal =
        kept is Map<String, Object?> && kept['owner'] == owner
        ? SyncJournal.fromJson(kept)
        : const SyncJournal();
    if (journal.mark case final DateTime mark) {
      db.keepClockPast(mark);
    }
    if (journal.floor case final DateTime floor) {
      db.keepClockPast(floor);
    }
    try {
      final SyncOutcome outcome = await SyncEngine(
        db,
        device: ref.read(deviceIdProvider),
        platform: _services.platform,
        keepPictures: ref.read(privacyProvider).images,
      ).run(_services.store(at, interactive: interactive), journal);
      store.write(_journalKey, <String, Object?>{
        ...outcome.journal.toJson(),
        'owner': owner,
      });
      if (!ref.mounted) {
        return;
      }
      save(
        state.copyWith(
          lastSync: () => clock.now().toUtc(),
          problem: () => null,
          peers: outcome.peers,
          codes: () => outcome.codes,
          running: false,
        ),
      );
    } on Object catch (e, stack) {
      if (e is! SyncException) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: e,
            stack: stack,
            library: 'zxscanner sync',
          ),
        );
      }
      if (ref.mounted) {
        save(
          state.copyWith(
            problem: () => e is SyncException ? e.problem : SyncProblem.failed,
            running: false,
          ),
        );
      }
    } finally {
      _busy = false;
    }
  }

  /// At launch: brings back the clock floor of the last sync, so that
  /// edits made before this launch's sync still come after what other
  /// devices sent; then syncs quietly when sync is on.
  Future<void> syncOnLaunch() {
    final Object? kept = ref.read(settingsStoreProvider)[_journalKey];
    if (kept is Map<String, Object?>) {
      if (SyncJournal.fromJson(kept).floor case final DateTime floor) {
        ref.read(databaseProvider).keepClockPast(floor);
      }
    }
    return syncNow(interactive: false);
  }

  /// How long after a sync coming back or leaving syncs again: often
  /// enough that two devices in use meet, rarely enough to spare the
  /// battery and the user's storage quota.
  static const Duration quietGap = Duration(minutes: 2);

  /// The app came back or is being left: syncs quietly when the last sync
  /// is older than [quietGap], so the other devices see what changed here.
  Future<void> syncQuietly() {
    final DateTime? last = state.lastSync;
    if (last != null && clock.now().toUtc().difference(last) < quietGap) {
      return Future<void>.value();
    }
    return syncNow(interactive: false);
  }

  /// Stops syncing. The account and the marks stay, so turning sync on
  /// again sends only what changed meanwhile.
  void turnOff() =>
      save(state.copyWith(on: false, problem: () => null, running: false));

  /// Signs out of the account and stops syncing. What was synced stays on
  /// this device and in the user's storage.
  Future<void> signOut() async {
    final SyncPlace at = _place;
    save(SyncSettings(place: state.place));
    ref.read(settingsStoreProvider).write(_journalKey, null);
    try {
      await _services.signOut(at);
    } on Object {
      // Forgotten here anyway.
    }
  }
}
