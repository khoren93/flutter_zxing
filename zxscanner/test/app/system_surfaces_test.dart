import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/system_surfaces_host.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/settings/lock.dart';
import 'package:zxscanner/l10n/app_localizations.dart';
import 'package:zxscanner/platform/code_maker.dart';
import 'package:zxscanner/platform/system_search.dart';
import 'package:zxscanner/platform/system_widgets.dart';

import '../data/support.dart';
import '../support/fake_code_maker.dart';
import '../support/fake_system_surfaces.dart';

void main() {
  late FakeSystemSearch search;
  late FakeSystemWidgets widgets;

  /// Lets drift's streams and the host's timers run, outside fake time.
  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<ProviderContainer> pumpHost(WidgetTester tester) async {
    final AppDatabase db = testDatabase();
    addTearDown(db.close);
    search = FakeSystemSearch();
    widgets = FakeSystemWidgets();
    final ProviderContainer container = ProviderContainer.test(
      overrides: <Override>[
        databaseProvider.overrideWithValue(db),
        systemSearchProvider.overrideWithValue(search),
        systemWidgetsProvider.overrideWithValue(widgets),
        codeMakerProvider.overrideWithValue(FakeCodeMaker()),
      ],
    );
    final HistoryRepository history = container.read(historyProvider);
    await tester.runAsync(() async {
      final CodeRow wifi = await history.add(
        const NewCode(
          origin: CodeOrigin.created,
          format: 'qrCode',
          payload: 'WIFI:S:Studio 5G;T:WPA;P:secret;;',
          kind: 'wifi',
          title: 'Studio 5G',
        ),
      );
      await container.read(libraryProvider).addMyCode(wifi.id);
      await history.add(
        const NewCode(
          origin: CodeOrigin.camera,
          format: 'qrCode',
          payload: 'https://pub.dev',
          kind: 'url',
          title: 'pub.dev',
        ),
      );
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: <LocalizationsDelegate<Object?>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: SystemSurfacesHost(child: SizedBox()),
        ),
      ),
    );
    await settle(tester);
    return container;
  }

  /// drift's streams end before the test does, or teardown waits on them.
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  testWidgets('History goes to Spotlight and My codes to the widgets', (
    WidgetTester tester,
  ) async {
    await pumpHost(tester);
    expect(search.calls.first, 'replace');
    expect(
      search.indexed.values.map((SearchEntry e) => e.title),
      unorderedEquals(<String>['Studio 5G', 'pub.dev']),
    );
    // Kinds in the app's language; a Wi‑Fi password is never indexed.
    final SearchEntry wifi = search.indexed.values.firstWhere(
      (SearchEntry e) => e.title == 'Studio 5G',
    );
    expect(wifi.description, 'Wi‑Fi network · QR Code');
    expect(widgets.shown!.favourite!.title, 'Studio 5G');
    expect(widgets.shown!.favourite!.picture, isNotNull);
    await finish(tester);
  });

  testWidgets('the History lock takes everything back', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpHost(tester);
    container.read(lockSettingsProvider.notifier).setOn(true);
    await settle(tester);
    expect(search.calls.last, 'removeAll');
    expect(search.indexed, isEmpty);
    expect(widgets.shown, isNull);
    expect(widgets.clears, 1);

    // Nothing goes out while it is on.
    final int shelves = widgets.shelves.length;
    await tester.runAsync(
      () => container
          .read(historyProvider)
          .add(
            const NewCode(
              origin: CodeOrigin.camera,
              format: 'qrCode',
              payload: 'https://flutter.dev',
            ),
          ),
    );
    await settle(tester);
    expect(search.indexed, isEmpty);
    expect(widgets.shelves, hasLength(shelves));

    container.read(lockSettingsProvider.notifier).setOn(false);
    await settle(tester);
    expect(search.indexed, hasLength(3));
    expect(widgets.shown, isNotNull);
    await finish(tester);
  });
}
