import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/import/import_models.dart';
import 'package:zxscanner/features/import/import_session.dart';
import 'package:zxscanner/features/import/sources_sheet.dart';
import 'package:zxscanner/features/scan/scan_page.dart';
import 'package:zxscanner/platform/code_readers.dart';

import '../data/support.dart';
import '../support/app.dart';
import '../support/codes.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_import.dart';
import '../support/fake_scanners.dart';
import '../support/fake_system_actions.dart';

final ImportLabels _labels = ImportLabels(
  where: (FoundCode code) => code.part
      ? '${code.file} part'
      : code.page == null
      ? code.file
      : '${code.file} p${code.page}',
  folder: (List<String> files) =>
      files.length == 1 ? files.single : 'Files ${files.length}',
);

String path(ProviderContainer container) =>
    container.read(routerProvider).state.uri.path;

void main() {
  group('an import', () {
    late AppDatabase db;
    late ProviderContainer container;

    ProviderContainer make(FakeCodeReaders readers) {
      db = testDatabase();
      addTearDown(db.close);
      return container = ProviderContainer.test(
        overrides: <Override>[
          databaseProvider.overrideWithValue(db),
          codeReadersProvider.overrideWithValue(readers),
        ],
      );
    }

    ImportSession session() => container.read(importSessionProvider.notifier);
    ImportState state() => container.read(importSessionProvider);
    Future<List<CodeRow>> rows() => db.select(db.codes).get();

    test('of one photo with one code saves it, without a folder', () async {
      make(
        FakeCodeReaders(
          images: <String, List<Barcode>>{
            'label.jpg': <Barcode>[qr('LOT-42')],
          },
        ),
      );
      await session().start(<ImportFile>[fakeFile('label.jpg')], _labels);

      expect(state().phase, ImportPhase.done);
      expect(state().found.single.id, isNotNull);
      expect(state().folder, isNull);
      final CodeRow row = (await rows()).single;
      expect(row.origin, CodeOrigin.image);
      expect(row.sourceDetail, 'label.jpg');
      expect(row.folderId, isNull);
    });

    test('reads a part of a photo without codes and saves it as a '
        'part', () async {
      final FakeCodeReaders readers = FakeCodeReaders(
        images: <String, List<Barcode>>{'label.jpg': <Barcode>[]},
        parts: <String, List<Barcode>>{
          'label.jpg': <Barcode>[qr('SMALL-7')],
        },
      );
      make(readers);
      await session().start(<ImportFile>[fakeFile('label.jpg')], _labels);
      expect(state().found, isEmpty);
      expect(state().croppable?.name, 'label.jpg');

      const Rect part = Rect.fromLTRB(0.5, 0.1, 0.9, 0.4);
      expect(await session().readPart(part, _labels), 1);

      expect(readers.lastPart, part);
      expect(state().found.single.part, isTrue);
      expect(state().found.single.id, isNotNull);
      expect(state().croppable, isNull, reason: 'codes were found');
      final CodeRow row = (await rows()).single;
      expect(row.origin, CodeOrigin.image);
      expect(row.sourceDetail, 'label.jpg part');
    });

    test('a part without codes leaves the import as it was', () async {
      make(
        FakeCodeReaders(
          images: <String, List<Barcode>>{'label.jpg': <Barcode>[]},
        ),
      );
      await session().start(<ImportFile>[fakeFile('label.jpg')], _labels);

      expect(
        await session().readPart(const Rect.fromLTRB(0, 0, 1, 1), _labels),
        0,
      );
      expect(state().found, isEmpty);
      expect(state().croppable, isNotNull);
      expect(await rows(), isEmpty);
    });

    test('keeps no picture that had codes', () async {
      make(
        FakeCodeReaders(
          images: <String, List<Barcode>>{
            'label.jpg': <Barcode>[qr('A')],
          },
        ),
      );
      await session().start(<ImportFile>[fakeFile('label.jpg')], _labels);
      expect(state().files.single.bytes, isNull);
    });

    test('of a PDF reads every page and saves to a folder named after '
        'it', () async {
      make(
        FakeCodeReaders(
          pdfs: <String, List<List<Barcode>>>{
            'invoice.pdf': <List<Barcode>>[
              <Barcode>[qr('https://pub.dev'), qr('INV-42')],
              <Barcode>[],
              <Barcode>[qr('5901234123457')],
            ],
          },
        ),
      );
      await session().start(<ImportFile>[fakeFile('invoice.pdf')], _labels);

      expect(state().found.map((FoundCode c) => c.page), <int>[1, 1, 3]);
      expect(state().singlePdf!.pages, hasLength(3));
      expect(state().folder, 'invoice.pdf');
      final List<CodeRow> saved = await rows();
      expect(saved, hasLength(3));
      expect(saved.every((CodeRow r) => r.origin == CodeOrigin.pdf), isTrue);
      expect(
        saved.map((CodeRow r) => r.sourceDetail),
        containsAll(<String>['invoice.pdf p1', 'invoice.pdf p3']),
      );
      final FolderRow folder = (await db.select(db.folders).get()).single;
      expect(folder.name, 'invoice.pdf');
    });

    test('of several files names the folder for all; a file that is not a '
        'picture is told', () async {
      make(
        FakeCodeReaders(
          images: <String, List<Barcode>>{
            'a.png': <Barcode>[qr('A')],
            'b.png': <Barcode>[qr('B')],
          },
        ),
      );
      await session().start(<ImportFile>[
        fakeFile('a.png'),
        fakeFile('broken.png'),
        fakeFile('b.png'),
      ], _labels);

      expect(state().folder, 'Files 3');
      expect(state().files[1].problem, FileProblem.unreadable);
      expect(await rows(), hasLength(2));
    });

    test('of copied text reads it as the content of a code', () async {
      make(FakeCodeReaders());
      await session().start(<ImportFile>[
        const ImportFile.text('WIFI:S:Studio;T:WPA;P:secret;;', name: 'Clip'),
      ], _labels);

      final FoundCode code = state().found.single;
      expect(code.barcode.content, isA<WifiContent>());
      expect((await rows()).single.origin, CodeOrigin.shared);
    });

    test('asks for the password of a locked PDF until it is right', () async {
      make(
        FakeCodeReaders(
          pdfs: <String, List<List<Barcode>>>{
            'locked.pdf': <List<Barcode>>[
              <Barcode>[qr('A')],
            ],
          },
          passwords: <String, String>{'locked.pdf': 'right'},
        ),
      );
      final Future<void> done = session().start(<ImportFile>[
        fakeFile('locked.pdf'),
      ], _labels);
      await pumpEventQueue();
      expect(state().password?.file, 'locked.pdf');
      expect(state().password!.wrong, isFalse);

      session().answerPassword('wrong');
      await pumpEventQueue();
      expect(state().password!.wrong, isTrue);

      session().answerPassword('right');
      await done;
      expect(state().password, isNull);
      expect(state().found, hasLength(1));
    });

    test('skips a locked PDF without its password', () async {
      make(
        FakeCodeReaders(
          pdfs: <String, List<List<Barcode>>>{
            'locked.pdf': <List<Barcode>>[
              <Barcode>[qr('A')],
            ],
          },
          passwords: <String, String>{'locked.pdf': 'right'},
        ),
      );
      final Future<void> done = session().start(<ImportFile>[
        fakeFile('locked.pdf'),
      ], _labels);
      await pumpEventQueue();
      session().answerPassword(null);
      await done;
      expect(state().files.single.problem, FileProblem.locked);
      expect(state().found, isEmpty);
    });

    test('Stop keeps and saves what was found', () async {
      final FakeCodeReaders readers = FakeCodeReaders(
        pdfs: <String, List<List<Barcode>>>{
          'long.pdf': <List<Barcode>>[
            for (int i = 0; i < 10; i++) <Barcode>[qr('P$i')],
          ],
        },
      );
      make(readers);
      readers.beforePage = (int page) {
        if (page == 3) {
          session().stop();
        }
      };
      await session().start(<ImportFile>[fakeFile('long.pdf')], _labels);

      expect(state().stopped, isTrue);
      expect(state().phase, ImportPhase.done);
      expect(state().found, hasLength(4));
      expect(await rows(), hasLength(4));
    });
  });

  group('on a computer', () {
    testWidgets('Open files reads them into a table, saved to History; Copy '
        'all copies the codes', (WidgetTester tester) async {
      final FakeImportSources sources = FakeImportSources()
        ..nextFiles = <ImportFile>[fakeFile('label.png'), fakeFile('b.png')];
      final FakeSystemActions system = FakeSystemActions();
      final ProviderContainer container = await pumpApp(
        tester,
        size: desktopSize,
        capabilities: FakeCapabilities(startsOnCamera: false),
        sources: sources,
        system: system,
        readers: FakeCodeReaders(
          images: <String, List<Barcode>>{
            'label.png': <Barcode>[qr('https://pub.dev'), qr('LOT-42')],
            'b.png': <Barcode>[],
          },
        ),
      );
      await tester.runAsync(() async {
        await tester.tap(find.text('Open files'));
        await tester.pump();
        while (container.read(importSessionProvider).phase !=
            ImportPhase.done) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();

      expect(path(container), importPath);
      expect(find.text('2 codes'), findsOneWidget);
      expect(find.text('2 codes in 2 files'), findsOneWidget);
      expect(find.text('CODE'), findsOneWidget, reason: 'a table');
      expect(find.text('pub.dev'), findsOneWidget);
      expect(find.text('Nothing was found in b.png.'), findsOneWidget);
      expect(find.textContaining('Saved to History in the folder'), findsOne);

      await tester.tap(find.text('Copy all'));
      await tester.pump();
      expect(system.copied.single, 'https://pub.dev\nLOT-42');
    });

    testWidgets('a file too large to read is named, the others are read', (
      WidgetTester tester,
    ) async {
      final FakeImportSources sources = FakeImportSources()
        ..nextFiles = <ImportFile>[
          const ImportFile.tooLarge(name: 'huge.pdf', kind: ImportKind.pdf),
          fakeFile('label.png'),
        ];
      final ProviderContainer container = await pumpApp(
        tester,
        size: desktopSize,
        capabilities: FakeCapabilities(startsOnCamera: false),
        sources: sources,
        readers: FakeCodeReaders(
          images: <String, List<Barcode>>{
            'label.png': <Barcode>[qr('LOT-42')],
          },
        ),
      );
      await tester.runAsync(() async {
        await tester.tap(find.text('Open files'));
        await tester.pump();
        while (container.read(importSessionProvider).phase !=
            ImportPhase.done) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();
      expect(
        container.read(importSessionProvider).files.first.problem,
        FileProblem.tooLarge,
      );
      expect(find.text('1 code'), findsOneWidget);
      expect(
        find.text('huge.pdf is larger than 50 MB, the most ZXScanner reads.'),
        findsOneWidget,
      );
    });

    testWidgets('Paste with nothing to read says so', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        size: desktopSize,
        capabilities: FakeCapabilities(startsOnCamera: false),
      );
      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();
      expect(find.text('The clipboard has no image or text'), findsOneWidget);
    });
  });

  group('on a phone', () {
    testWidgets('the photo button of the camera opens the sources', (
      WidgetTester tester,
    ) async {
      final FakeScanners scanners = FakeScanners();
      await pumpApp(tester, scanners: scanners);
      scanners.onPickImage!(scanners.controller!);
      await tester.pumpAndSettle();
      expect(find.text('Read codes from'), findsOneWidget);
      expect(find.text('Photos'), findsOneWidget);
      expect(find.text('Files'), findsOneWidget);
      expect(find.text('Clipboard'), findsOneWidget);
    });

    Future<ProviderContainer> openSources(
      WidgetTester tester,
      FakeImportSources sources,
      FakeCodeReaders readers,
    ) async {
      final ProviderContainer container = await pumpApp(
        tester,
        sources: sources,
        readers: readers,
      );
      // As the camera's photo button does: with the camera page's context
      // and ref (its element is both).
      final Element camera = tester.element(find.byType(CameraScan));
      unawaited(showImportSources(camera, camera as WidgetRef));
      await tester.pumpAndSettle();
      expect(find.text('Read codes from'), findsOneWidget);
      // Its own grab handle only, not Material's over the gap above it.
      expect(
        find.byWidgetPredicate(
          (Widget w) => w.runtimeType.toString() == '_DragHandle',
        ),
        findsNothing,
      );
      return container;
    }

    Future<void> pick(
      WidgetTester tester,
      ProviderContainer container,
      String source,
    ) async {
      await tester.runAsync(() async {
        await tester.tap(find.text(source));
        await tester.pump();
        while (container.read(importSessionProvider).phase !=
            ImportPhase.done) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();
    }

    testWidgets('a PDF shows its pages first; the pages with codes are '
        'chosen, and a tap leaves one out', (WidgetTester tester) async {
      final FakeImportSources sources = FakeImportSources()
        ..nextFiles = <ImportFile>[fakeFile('invoice.pdf')];
      final ProviderContainer container = await openSources(
        tester,
        sources,
        FakeCodeReaders(
          pdfs: <String, List<List<Barcode>>>{
            'invoice.pdf': <List<Barcode>>[
              <Barcode>[qr('https://pub.dev'), qr('INV-42')],
              <Barcode>[],
              <Barcode>[qr('5901234123457')],
            ],
          },
        ),
      );
      await pick(tester, container, 'Files');

      expect(find.text('invoice.pdf'), findsOneWidget);
      expect(find.text('3 pages · 3 codes on 2 pages'), findsOneWidget);
      expect(find.text('Show 3 codes'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Page 3, 1 code'));
      await tester.pumpAndSettle();
      expect(find.text('Show 2 codes'), findsOneWidget);

      await tester.tap(find.text('With codes'));
      await tester.pumpAndSettle();
      expect(find.text('Page 2'), findsNothing);

      await tester.tap(find.text('Show 2 codes'));
      await tester.pumpAndSettle();
      expect(find.text('2 codes'), findsOneWidget);
      expect(find.text('PAGE 1'), findsOneWidget);
      expect(find.text('INV-42'), findsOneWidget);
      expect(find.text('PAGE 3'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Show 2 codes'), findsOneWidget, reason: 'the pages');
    });

    testWidgets('photos picked after the sheet closed are read', (
      WidgetTester tester,
    ) async {
      final FakeImportSources sources = FakeImportSources()
        ..nextPhotos = <ImportFile>[fakeFile('IMG_2.jpg')]
        ..photosOpen = Completer<void>();
      final ProviderContainer container = await openSources(
        tester,
        sources,
        FakeCodeReaders(
          images: <String, List<Barcode>>{
            'IMG_2.jpg': <Barcode>[qr('LOT-7')],
          },
        ),
      );
      await tester.tap(find.text('Photos'));
      // The sheet is gone while the picker is open.
      await tester.pumpAndSettle();
      expect(find.text('Read codes from'), findsNothing);

      await tester.runAsync(() async {
        sources.photosOpen!.complete();
        for (int i = 0; i < 200; i++) {
          if (container.read(importSessionProvider).phase == ImportPhase.done) {
            break;
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();
      expect(path(container), importPath);
      expect(find.text('LOT-7'), findsOneWidget);
    });

    testWidgets('a photo without a code tells why and offers another', (
      WidgetTester tester,
    ) async {
      final FakeImportSources sources = FakeImportSources()
        ..nextPhotos = <ImportFile>[fakeFile('IMG_1.jpg')];
      final ProviderContainer container = await openSources(
        tester,
        sources,
        FakeCodeReaders(
          images: <String, List<Barcode>>{'IMG_1.jpg': <Barcode>[]},
        ),
      );
      await pick(tester, container, 'Photos');

      expect(find.text('No code found in this photo'), findsOneWidget);
      expect(find.text('Even light'), findsOneWidget);
      expect(find.text('Another photo'), findsOneWidget);
    });

    testWidgets('Crop to the code reads the part in the frame: nothing there '
        'is told in place, a code there is shown as a part', (
      WidgetTester tester,
    ) async {
      final FakeImportSources sources = FakeImportSources()
        ..nextPhotos = <ImportFile>[fakeFile('IMG_1.jpg')];
      final Map<String, List<Barcode>> parts = <String, List<Barcode>>{};
      final FakeCodeReaders readers = FakeCodeReaders(
        images: <String, List<Barcode>>{'IMG_1.jpg': <Barcode>[]},
        parts: parts,
      );
      final ProviderContainer container = await openSources(
        tester,
        sources,
        readers,
      );
      await pick(tester, container, 'Photos');
      expect(find.text('Photo'), findsOneWidget, reason: 'the title');

      await tester.tap(find.text('Crop to the code'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Drag the frame onto the code; drag a corner to change its size',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Read this part'));
      await tester.pumpAndSettle();
      expect(readers.lastPart, const Rect.fromLTRB(0.25, 0.25, 0.75, 0.75));
      expect(find.text('No code in this part'), findsOneWidget);
      expect(find.text('Read this part'), findsOneWidget, reason: 'stays');

      parts['IMG_1.jpg'] = <Barcode>[qr('SMALL-7')];
      await tester.runAsync(() async {
        await tester.tap(find.text('Read this part'));
        await tester.pump();
        for (int i = 0; i < 200; i++) {
          if (container.read(importSessionProvider).found.firstOrNull?.id !=
              null) {
            break;
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();
      expect(find.text('Read this part'), findsNothing, reason: 'closed');
      expect(find.text('1 code'), findsOneWidget);
      expect(find.text('IMG_1.jpg · part'), findsOneWidget);
      expect(find.text('SMALL-7'), findsOneWidget);
    });

    testWidgets('the frame moves and grows with the keyboard; Esc closes', (
      WidgetTester tester,
    ) async {
      final FakeImportSources sources = FakeImportSources()
        ..nextPhotos = <ImportFile>[fakeFile('IMG_1.jpg')];
      final FakeCodeReaders readers = FakeCodeReaders(
        images: <String, List<Barcode>>{'IMG_1.jpg': <Barcode>[]},
      );
      final ProviderContainer container = await openSources(
        tester,
        sources,
        readers,
      );
      await pick(tester, container, 'Photos');
      await tester.tap(find.text('Crop to the code'));
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      final Rect part = readers.lastPart!;
      expect(part.left, closeTo(0.27, 1e-9));
      expect(part.right, closeTo(0.77, 1e-9));
      expect(part.top, closeTo(0.25, 1e-9));
      expect(part.bottom, closeTo(0.77, 1e-9));

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Read this part'), findsNothing);
      expect(find.text('No code found in this photo'), findsOneWidget);
    });

    testWidgets('a locked PDF asks for its password in a dialog', (
      WidgetTester tester,
    ) async {
      final FakeImportSources sources = FakeImportSources()
        ..nextFiles = <ImportFile>[fakeFile('locked.pdf')];
      final ProviderContainer container = await openSources(
        tester,
        sources,
        FakeCodeReaders(
          pdfs: <String, List<List<Barcode>>>{
            'locked.pdf': <List<Barcode>>[
              <Barcode>[qr('A')],
            ],
          },
          passwords: <String, String>{'locked.pdf': 'right'},
        ),
      );
      await tester.runAsync(() async {
        await tester.tap(find.text('Files'));
        await tester.pump();
        while (container.read(importSessionProvider).password == null) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      // The progress under the dialog moves on: no settling.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('locked.pdf has a password'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'right');
      await tester.runAsync(() async {
        await tester.tap(find.text('Open'));
        await tester.pump();
        while (container.read(importSessionProvider).phase !=
            ImportPhase.done) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();
      expect(find.text('1 code'), findsOneWidget);
      expect(find.text('Saved to History.'), findsOneWidget);
    });

    testWidgets('Escape skips a locked PDF, as Skip does', (
      WidgetTester tester,
    ) async {
      final FakeImportSources sources = FakeImportSources()
        ..nextFiles = <ImportFile>[fakeFile('locked.pdf')];
      final ProviderContainer container = await openSources(
        tester,
        sources,
        FakeCodeReaders(
          pdfs: <String, List<List<Barcode>>>{
            'locked.pdf': <List<Barcode>>[
              <Barcode>[qr('A')],
            ],
          },
          passwords: <String, String>{'locked.pdf': 'right'},
        ),
      );
      await tester.runAsync(() async {
        await tester.tap(find.text('Files'));
        await tester.pump();
        while (container.read(importSessionProvider).password == null) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('locked.pdf has a password'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('locked.pdf has a password'), findsNothing);
      for (
        int i = 0;
        i < 100 &&
            container.read(importSessionProvider).phase != ImportPhase.done;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(container.read(importSessionProvider).phase, ImportPhase.done);
      expect(container.read(importSessionProvider).password, isNull);
      await tester.pumpAndSettle();
    });
  });
}
