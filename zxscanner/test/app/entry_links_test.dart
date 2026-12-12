import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zxscanner/app/entry_links.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/features/history/history_state.dart';
import 'package:zxscanner/platform/entry_links.dart';

import '../support/app.dart';
import '../support/fake_import.dart';

EntryTarget target(String link) => entryTarget(Uri.parse(link));

/// Links a test hands over as the system would.
class FakeEntryLinks implements EntryLinks {
  FakeEntryLinks({this.first});

  final Uri? first;
  final StreamController<Uri> opened = StreamController<Uri>.broadcast();

  @override
  Future<Uri?> initial() async => first;

  @override
  Stream<Uri> get links => opened.stream;
}

void main() {
  group('the link table', () {
    test('every link leads to its screen', () {
      final Map<String, EntryTarget> table = <String, EntryTarget>{
        'zxscanner://scan': EntryTarget.home,
        'zxscanner://': EntryTarget.home,
        'zxscanner://scan/photo': const EntryTarget(
          '/scan',
          action: EntryAction.photos,
        ),
        'zxscanner://scan/files': const EntryTarget(
          '/scan',
          action: EntryAction.files,
        ),
        'zxscanner://scan/paste': const EntryTarget(
          '/scan',
          action: EntryAction.paste,
        ),
        'zxscanner://scan/area': const EntryTarget(
          '/scan',
          action: EntryAction.screenArea,
        ),
        'zxscanner://scan/webcam': const EntryTarget('/scan', push: webcamPath),
        'zxscanner://shared': const EntryTarget(sharedPath),
        'zxscanner://history': const EntryTarget('/history'),
        'zxscanner://history?q=wi-fi%20home': const EntryTarget(
          '/history',
          search: 'wi-fi home',
        ),
        'zxscanner://history?q=%20%20': const EntryTarget('/history'),
        'zxscanner://history/folders': const EntryTarget(historyFoldersPath),
        'zxscanner://create': const EntryTarget('/create'),
        'zxscanner://mine': const EntryTarget('/create'),
        'zxscanner://create/kinds': const EntryTarget(createKindsPath),
        'zxscanner://create/app': EntryTarget(createAppPath),
        'zxscanner://create/wifi': EntryTarget(createFormPath('wifi')),
        'zxscanner://create/wifi-dpp': EntryTarget(createFormPath('wifiDpp')),
        'zxscanner://create/link?service=instagram': EntryTarget(
          createFormPath('link', service: 'instagram'),
        ),
        'zxscanner://create/link?service=nope': EntryTarget(
          createFormPath('link'),
        ),
        'zxscanner://mine/abc-123': EntryTarget(
          '/create',
          push: myCodePath('abc-123'),
        ),
        'zxscanner://result/A1_b2': EntryTarget(
          '/history',
          push: resultPath('A1_b2', fromHistory: true),
        ),
        'zxscanner://result/A1/details': EntryTarget(
          '/history',
          push: resultDetailsPath('A1', fromHistory: true),
        ),
        'zxscanner://batch/f1': EntryTarget(
          '/history',
          push: batchPath('f1', fromHistory: true),
        ),
        'zxscanner://settings': const EntryTarget('/scan', push: settingsPath),
        'zxscanner://settings/about': const EntryTarget(
          '/scan',
          push: settingsAboutPath,
        ),
        'zxscanner://settings/formats': const EntryTarget(
          '/scan',
          push: settingsFormatsPath,
        ),
      };
      for (final MapEntry<String, EntryTarget> e in table.entries) {
        expect(target(e.key), e.value, reason: e.key);
      }
    });

    test('the other ways to write a link lead to the same place', () {
      const EntryTarget photos = EntryTarget(
        '/scan',
        action: EntryAction.photos,
      );
      for (final String link in <String>[
        'zxscanner:///scan/photo',
        'zxscanner:scan/photo',
        'ZXSCANNER://SCAN/PHOTO/',
        'web+zxscanner://scan/photo',
        '/open/scan/photo',
        '/open?link=zxscanner%3A%2F%2Fscan%2Fphoto',
        '/open?link=web%2Bzxscanner%3A%2F%2Fscan%2Fphoto',
      ]) {
        expect(target(link), photos, reason: link);
      }
      expect(
        target('/open/history?q=tea'),
        const EntryTarget('/history', search: 'tea'),
      );
    });

    test('anything else opens Scan', () {
      for (final String link in <String>[
        'zxscanner://nope',
        'zxscanner://scan/nope',
        'zxscanner://history/nope',
        'zxscanner://create/nope',
        'zxscanner://create/wifi/extra',
        'zxscanner://settings/nope',
        'zxscanner://result',
        'zxscanner://result/..',
        'zxscanner://result/a%2Fb',
        'zxscanner://result/a b',
        'zxscanner://result/${'x' * 65}',
        'zxscanner://mine/<script>',
        'zxscanner://result/%E0%A4',
        'https://example.com/result/abc',
        '/open?link=https%3A%2F%2Fexample.com',
        '/open?link=',
        '/open',
      ]) {
        expect(target(link), EntryTarget.home, reason: link);
      }
    });

    test('a search that cannot be read is left out', () {
      expect(
        target('zxscanner://history?q=%E0%A4%A'),
        const EntryTarget('/history'),
      );
    });

    test('a long search is cut', () {
      expect(target('zxscanner://history?q=${'a' * 500}').search!.length, 200);
    });

    test('only links from outside are taken for links', () {
      expect(isEntryLink(Uri.parse('zxscanner://scan')), isTrue);
      expect(isEntryLink(Uri.parse('web+zxscanner://scan')), isTrue);
      expect(isEntryLink(Uri.parse('/open?link=x')), isTrue);
      expect(isEntryLink(Uri.parse('/open/scan')), isTrue);
      expect(isEntryLink(Uri.parse('/scan')), isFalse);
      expect(isEntryLink(Uri.parse('/opener')), isFalse);
      expect(isEntryLink(Uri.parse('https://example.com/open')), isFalse);
    });

    test('the command line gives the first link', () async {
      expect(
        await const ArgumentEntryLinks(<String>[
          '--verbose',
          'https://example.com',
          'zxscanner://history',
          'zxscanner://create',
        ]).initial(),
        Uri.parse('zxscanner://history'),
      );
      expect(
        await const ArgumentEntryLinks(<String>['notes.txt']).initial(),
        isNull,
      );
      expect(
        await const ArgumentEntryLinks(<String>['/tmp/file.png']).initial(),
        Uri.parse(sharedLink),
        reason: 'Open with: the files are read on the shared page',
      );
    });
  });

  group('the router', () {
    GoRouter routerOf(ProviderContainer c) => c.read(routerProvider);
    String location(ProviderContainer c) => routerOf(c).state.uri.toString();

    testWidgets('a link opens its page over its section', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await pumpApp(tester);

      routerOf(c).go('zxscanner://result/abc');
      await tester.pumpAndSettle();
      expect(location(c), resultPath('abc', fromHistory: true));

      routerOf(c).pop();
      await tester.pumpAndSettle();
      expect(location(c), AppSection.history.path, reason: 'Back');
    });

    testWidgets('a section link opens its section', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await pumpApp(tester);

      routerOf(c).go('zxscanner://create/wifi');
      await tester.pumpAndSettle();
      expect(location(c), createFormPath('wifi'));

      routerOf(c).go('zxscanner://history/folders');
      await tester.pumpAndSettle();
      expect(location(c), historyFoldersPath);
    });

    testWidgets('a search link searches History', (WidgetTester tester) async {
      final ProviderContainer c = await pumpApp(tester);

      routerOf(c).go('zxscanner://history?q=coffee');
      await tester.pumpAndSettle();
      expect(location(c), AppSection.history.path);
      expect(c.read(historyQueryProvider).text, 'coffee');
    });

    testWidgets('Scan a photo opens the photo picker on Scan', (
      WidgetTester tester,
    ) async {
      final FakeImportSources sources = FakeImportSources();
      final ProviderContainer c = await pumpApp(tester, sources: sources);
      routerOf(c).go(AppSection.history.path);
      await tester.pumpAndSettle();

      routerOf(c).go('zxscanner://scan/photo');
      await tester.pumpAndSettle();
      expect(location(c), AppSection.scan.path);
      expect(sources.photosAsked, 1);

      routerOf(c).go('/open/scan/paste');
      await tester.pumpAndSettle();
      expect(sources.clipboardAsked, 1);
      expect(sources.photosAsked, 1, reason: 'once per link');
    });

    testWidgets('bad links and unknown addresses open Scan', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await pumpApp(tester);

      for (final String link in <String>[
        'zxscanner://nope/nope',
        'zxscanner://result/..%2F..',
        '/nope',
        '/result',
        '/create/new',
      ]) {
        routerOf(c).go(AppSection.history.path);
        await tester.pumpAndSettle();
        routerOf(c).go(link);
        await tester.pumpAndSettle();
        expect(location(c), AppSection.scan.path, reason: link);
        expect(tester.takeException(), isNull, reason: link);
      }
    });

    testWidgets('before onboarding a link waits for it', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await pumpApp(tester, onboarded: false);

      routerOf(c).go('zxscanner://result/abc');
      await tester.pumpAndSettle();
      expect(location(c), welcomePath);
      expect(routerOf(c).canPop(), isFalse);
    });

    testWidgets('links the system hands over are opened', (
      WidgetTester tester,
    ) async {
      final FakeEntryLinks links = FakeEntryLinks(
        first: Uri.parse('zxscanner://create'),
      );
      final ProviderContainer c = await pumpApp(tester, links: links);
      await tester.pumpAndSettle();
      expect(location(c), AppSection.create.path, reason: 'the start link');

      links.opened.add(Uri.parse('zxscanner://settings/about'));
      await tester.pumpAndSettle();
      expect(location(c), settingsAboutPath);
      await links.opened.close();
    });
  });
}
