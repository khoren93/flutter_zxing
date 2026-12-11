import 'package:zxscanner/data/sync/sync_format.dart';
import 'package:zxscanner/data/sync/sync_store.dart';
import 'package:zxscanner/platform/sync/google_auth.dart';
import 'package:zxscanner/platform/sync/sync_services.dart';

import 'memory_sync_store.dart';

/// [SyncServices] over a [MemorySyncStore], set up as a test needs.
class FakeSyncServices implements SyncServices {
  FakeSyncServices({
    this.places = const <SyncPlace>[SyncPlace.drive],
    Set<SyncPlace>? setUp,
    this.account = 'user@example.com',
    MemorySyncStore? store,
  }) : setUp = setUp ?? <SyncPlace>{SyncPlace.drive},
       store_ = store ?? MemorySyncStore();

  @override
  final List<SyncPlace> places;

  final Set<SyncPlace> setUp;

  /// What sign-in gives; `null` cancels it.
  String? account;

  /// The storage every place writes to.
  final MemorySyncStore store_;

  int signIns = 0;
  int signOuts = 0;

  /// Whether the last store asked for could ask the user to sign in.
  bool? interactive;

  @override
  bool isSetUp(SyncPlace place) => setUp.contains(place);

  @override
  Future<String?> signIn(SyncPlace place) async {
    signIns++;
    if (account == null) {
      throw const SignInCanceled();
    }
    return account;
  }

  @override
  Future<void> signOut(SyncPlace place) async => signOuts++;

  @override
  SyncStore store(SyncPlace place, {required bool interactive}) {
    this.interactive = interactive;
    if (!isSetUp(place)) {
      throw const SyncException(SyncProblem.notSetUp);
    }
    return store_;
  }

  @override
  String get platform => 'android';
}
