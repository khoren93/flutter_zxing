import 'dart:typed_data';

import 'package:drift/drift.dart' show Batch;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/preferences.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/data/settings.dart';
import 'package:zxscanner/features/scan/camera_choice.dart';
import 'package:zxscanner/features/scan/code_formats.dart';
import 'package:zxscanner/features/scan/scan_behaviour.dart';
import 'package:zxscanner/features/scan/scan_mode.dart';
import 'package:zxscanner/features/settings/online.dart';
import 'package:zxscanner/features/settings/privacy.dart';
import 'package:zxscanner/platform/scan_sounds.dart';
import 'package:zxscanner/ui/tokens.dart';

import 'support.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = testDatabase());
  tearDown(() => db.close());

  /// A new app over the same database, its settings read as `main` does.
  Future<ProviderContainer> launch() async {
    final ProviderContainer container = ProviderContainer.test(
      overrides: <Override>[databaseProvider.overrideWithValue(db)],
    );
    await container.read(settingsStoreProvider).load();
    return container;
  }

  test('After a scan keeps its stored names, the new choice among them', () {
    final ScanBehaviourNotifier notifier = ScanBehaviourNotifier();
    AfterScan read(Object? name) =>
        notifier.decode(<String, Object?>{'afterScan': name}).afterScan;
    expect(read('showResult'), AfterScan.showResult);
    expect(read('openLinks'), AfterScan.openLinks);
    expect(read('openPage'), AfterScan.openPage);
    expect(read('gone'), AfterScan.showResult);
    expect(read(null), AfterScan.showResult);
    expect(
      notifier.encode(const ScanBehaviour(afterScan: AfterScan.openPage)),
      containsPair('afterScan', 'openPage'),
    );
  });

  test('a first launch has the defaults', () async {
    final ProviderContainer app = await launch();
    expect(app.read(themeModeProvider), ThemeMode.system);
    expect(app.read(accentProvider), ZxAccent.mint);
    expect(app.read(languageProvider), AppLanguage.system);
    expect(app.read(onboardedProvider), isFalse);
    expect(app.read(scanModeProvider), ScanMode.single);
    expect(app.read(scanBehaviourProvider).repeatGap.inSeconds, 10);
    expect(app.read(readFormatsProvider).formats, isNull);
    expect(app.read(cameraChoiceProvider), const CameraChoice());
    expect(app.read(privacyProvider), const PrivacySettings());
    expect(app.read(privacyProvider).place, isFalse);
    expect(app.read(onlineFeaturesProvider).on, isEmpty);
  });

  test('every setting survives a restart', () async {
    final ProviderContainer first = await launch();
    first.read(themeModeProvider.notifier).choose(ThemeMode.dark);
    first.read(accentProvider.notifier).choose(ZxAccent.coral);
    first.read(languageProvider.notifier).choose(AppLanguage.hy);
    first.read(onboardedProvider.notifier).finish();
    first.read(scanModeProvider.notifier).choose(ScanMode.batch);
    first
        .read(scanBehaviourProvider.notifier)
        .update(
          (ScanBehaviour b) => b.copyWith(
            sound: false,
            afterScan: AfterScan.openLinks,
            repeatGap: const Duration(minutes: 1),
            copy: true,
          ),
        );
    first.read(readFormatsProvider.notifier)
      ..readAllExcept(CodeFamily.maxiCode)
      ..toggle(CodeFamily.telepen)
      ..setInverted(false)
      ..setMirrored(true);
    first.read(cameraChoiceProvider.notifier)
      ..face(CameraFacing.front)
      ..chooseWebcam('cam-2')
      ..setMirror(PreviewMirror.off);
    await first.read(privacyProvider.notifier).setKeep(Retention.year);
    await first.read(privacyProvider.notifier).setImages(false);
    first.read(privacyProvider.notifier).setPlace(true);
    first.read(onlineFeaturesProvider.notifier)
      ..set(OnlineFeature.safeBrowsing, on: true)
      ..set(OnlineFeature.books, on: true)
      ..set(OnlineFeature.books, on: false);
    await first.read(settingsStoreProvider).flush();
    first.dispose();

    final ProviderContainer next = await launch();
    expect(next.read(themeModeProvider), ThemeMode.dark);
    expect(next.read(accentProvider), ZxAccent.coral);
    expect(next.read(languageProvider), AppLanguage.hy);
    expect(next.read(onboardedProvider), isTrue);
    expect(next.read(scanModeProvider), ScanMode.batch);
    expect(
      next.read(scanBehaviourProvider),
      isA<ScanBehaviour>()
          .having((ScanBehaviour b) => b.sound, 'sound', isFalse)
          .having((ScanBehaviour b) => b.vibration, 'vibration', isTrue)
          .having(
            (ScanBehaviour b) => b.afterScan,
            'after',
            AfterScan.openLinks,
          )
          .having(
            (ScanBehaviour b) => b.repeatGap,
            'gap',
            const Duration(minutes: 1),
          )
          .having((ScanBehaviour b) => b.copy, 'copy', isTrue),
    );
    final ReadFormats formats = next.read(readFormatsProvider);
    expect(formats.all, isFalse);
    expect(
      formats.chosen,
      CodeFamily.values.toSet()
        ..remove(CodeFamily.maxiCode)
        ..remove(CodeFamily.telepen),
    );
    expect(formats.formats, isNot(contains(BarcodeFormat.maxiCode)));
    expect(formats.formats, contains(BarcodeFormat.qrCodeModel2));
    expect(formats.cameraOptions.tryInvert, isFalse);
    expect(formats.mirrored, isTrue);
    expect(
      next.read(cameraChoiceProvider),
      const CameraChoice(
        facing: CameraFacing.front,
        webcam: 'cam-2',
        mirror: PreviewMirror.off,
      ),
    );
    expect(
      next.read(privacyProvider),
      const PrivacySettings(keep: Retention.year, images: false, place: true),
    );
    expect(next.read(onlineFeaturesProvider).on, <OnlineFeature>{
      OnlineFeature.safeBrowsing,
    });
  });

  test('a value this version cannot read gives the default', () async {
    await db.batch((Batch b) {
      b.insertAll(db.settingsEntries, <SettingsEntriesCompanion>[
        SettingsEntriesCompanion.insert(key: 'theme', value: '"sepia"'),
        SettingsEntriesCompanion.insert(key: 'accent', value: 'not json'),
        SettingsEntriesCompanion.insert(
          key: 'scan.behaviour',
          value: '{"repeatGapMs": 7, "sound": false}',
        ),
        SettingsEntriesCompanion.insert(
          key: 'scan.formats',
          value: '{"all": false, "chosen": ["gone"]}',
        ),
      ]);
    });
    final ProviderContainer app = await launch();
    expect(app.read(themeModeProvider), ThemeMode.system);
    expect(app.read(accentProvider), ZxAccent.mint);
    // The fields it can read stay; a gap the menu lacks is the default.
    expect(app.read(scanBehaviourProvider).sound, isFalse);
    expect(app.read(scanBehaviourProvider).repeatGap.inSeconds, 10);
    // No kind it knows: every kind, rather than none.
    expect(app.read(readFormatsProvider).formats, isNull);
  });

  test('the last kind of code stays on', () async {
    final ProviderContainer app = await launch();
    final ReadFormatsNotifier formats = app.read(readFormatsProvider.notifier);
    CodeFamily.values.forEach(formats.toggle);
    expect(app.read(readFormatsProvider).chosen, <CodeFamily>{
      CodeFamily.dxFilmEdge,
    });
    await app.read(settingsStoreProvider).flush();
  });

  test('a shorter retention deletes older codes, but not favourites or '
      'My codes', () async {
    final ProviderContainer app = await launch();
    final HistoryRepository history = app.read(historyProvider);
    final CodeRow old = await history.add(
      const NewCode(origin: CodeOrigin.camera, format: 'qrCode', payload: 'a'),
    );
    final CodeRow loved = await history.add(
      const NewCode(origin: CodeOrigin.camera, format: 'qrCode', payload: 'b'),
    );
    await history.edit(loved.id, favourite: true);
    final CodeRow mine = await history.add(
      const NewCode(origin: CodeOrigin.created, format: 'qrCode', payload: 'c'),
    );
    await app.read(libraryProvider).addMyCode(mine.id);
    // Make the three a year and a day old.
    await db.customStatement(
      'UPDATE codes SET created_at = created_at - ?',
      <Object>[const Duration(days: 366).inMilliseconds],
    );
    final CodeRow fresh = await history.add(
      const NewCode(origin: CodeOrigin.camera, format: 'qrCode', payload: 'd'),
    );

    await app.read(privacyProvider.notifier).setKeep(Retention.year);
    expect(
      <String>[for (final CodeRow c in await history.list()) c.id]..sort(),
      <String>[loved.id, mine.id, fresh.id]..sort(),
    );
    expect(await history.byId(old.id), isNull);
  });

  test('Clear History deletes every code', () async {
    final ProviderContainer app = await launch();
    final HistoryRepository history = app.read(historyProvider);
    await history.addAll(<NewCode>[
      for (final String p in <String>['a', 'b', 'c'])
        NewCode(origin: CodeOrigin.camera, format: 'qrCode', payload: p),
    ]);
    expect(await history.clear(), 3);
    expect(await history.list(), isEmpty);
    expect(await history.clear(), 0);
  });

  test(
    'cleared and expired codes keep nothing but the deletion mark',
    () async {
      final ProviderContainer app = await launch();
      final HistoryRepository history = app.read(historyProvider);
      final CodeRow old = await history.add(
        NewCode(
          origin: CodeOrigin.camera,
          format: 'qrCode',
          payload: 'WIFI:S:home;P:secret;;',
          bytes: Uint8List.fromList(<int>[1, 2]),
          title: 'home',
          note: 'the password',
          sourceDetail: 'photo.png',
          latitude: 40.18,
          longitude: 44.51,
        ),
      );
      await db.customStatement(
        'UPDATE codes SET created_at = created_at - ?',
        <Object>[const Duration(days: 366).inMilliseconds],
      );
      final CodeRow kept = await history.add(
        const NewCode(
          origin: CodeOrigin.camera,
          format: 'qrCode',
          payload: 'b',
        ),
      );
      await app.read(privacyProvider.notifier).setKeep(Retention.year);
      await history.clear();
      for (final String id in <String>[old.id, kept.id]) {
        final CodeRow row = await (db.select(
          db.codes,
        )..where(($CodesTable c) => c.id.equals(id))).getSingle();
        expect(row.deletedAt, isNotNull);
        expect(row.payload, isEmpty);
        expect(row.bytes, isNull);
        expect(row.title, isEmpty);
        expect(row.note, isNull);
        expect(row.sourceDetail, isNull);
        expect(row.latitude, isNull);
        expect(row.longitude, isNull);
      }
    },
  );

  test('the scan sound survives a restart; one no longer offered goes back '
      'to the classic beep', () async {
    final ProviderContainer first = await launch();
    expect(first.read(scanBehaviourProvider).tone, ScanSound.classic);
    first
        .read(scanBehaviourProvider.notifier)
        .update((ScanBehaviour b) => b.copyWith(tone: ScanSound.blip));
    await first.read(settingsStoreProvider).flush();
    first.dispose();
    final ProviderContainer next = await launch();
    expect(next.read(scanBehaviourProvider).tone, ScanSound.blip);

    final ScanBehaviourNotifier notifier = next.read(
      scanBehaviourProvider.notifier,
    );
    expect(
      notifier.decode(<String, Object?>{'tone': 'buzz'}).tone,
      ScanSound.classic,
    );
    expect(
      notifier.decode(<String, Object?>{'tone': 'gone'}).tone,
      ScanSound.classic,
    );
    next.dispose();
  });
}
