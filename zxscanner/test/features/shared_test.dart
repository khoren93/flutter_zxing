import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:zxscanner/app/entry_links.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/features/import/import_models.dart';
import 'package:zxscanner/features/import/import_session.dart';
import 'package:zxscanner/platform/entry_links.dart';
import 'package:zxscanner/platform/shared_files.dart';
import 'package:zxscanner/platform/system_channel.dart';

import '../support/app.dart';
import '../support/codes.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_import.dart';

String path(ProviderContainer container) =>
    container.read(routerProvider).state.uri.path;

/// Links a test hands over as a runner would.
class _Links implements EntryLinks {
  final StreamController<Uri> opened = StreamController<Uri>.broadcast();

  @override
  Future<Uri?> initial() async => null;

  @override
  Stream<Uri> get links => opened.stream;
}

/// A file in a new temporary folder whose bytes are its name, so the fake
/// reader knows it.
File tempFile(String name) {
  final Directory dir = Directory.systemTemp.createTempSync('zxs_shared');
  addTearDown(() => dir.deleteSync(recursive: true));
  return File('${dir.path}/$name')..writeAsStringSync(name);
}

void main() {
  testWidgets('a share to the web app is read like an import', (
    WidgetTester tester,
  ) async {
    int takes = 0;
    final ProviderContainer container = await pumpApp(
      tester,
      size: desktopSize,
      capabilities: FakeCapabilities(startsOnCamera: false),
      readers: FakeCodeReaders(
        images: <String, List<Barcode>>{
          'shared.png': <Barcode>[qr('https://pub.dev')],
        },
      ),
      shared: () async {
        takes++;
        return <ImportFile>[fakeFile('shared.png')];
      },
    );
    await tester.runAsync(() async {
      container.read(routerProvider).go(sharedPath);
      await tester.pump();
      await tester.pump();
      while (container.read(importSessionProvider).phase != ImportPhase.done) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();
    expect(takes, 1);
    expect(path(container), importPath);
    expect(find.text('pub.dev'), findsOneWidget);
  });

  testWidgets('with nothing shared, the scan page', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(
      tester,
      size: desktopSize,
      capabilities: FakeCapabilities(startsOnCamera: false),
    );
    container.read(routerProvider).go(sharedPath);
    await tester.pumpAndSettle();
    expect(path(container), AppSection.scan.path);
  });

  testWidgets('a file a runner shares opens the shared page and is read', (
    WidgetTester tester,
  ) async {
    final File file = (await tester.runAsync(
      () async => tempFile('photo.png'),
    ))!;
    final List<MethodCall> calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      systemChannel,
      (MethodCall call) async {
        calls.add(call);
        return call.method == 'takeShared'
            ? <Object?>[
                <String, Object?>{
                  'path': file.path,
                  'name': 'photo.png',
                  'mime': 'image/png',
                  'temporary': true,
                },
              ]
            : null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        systemChannel,
        null,
      ),
    );
    final _Links links = _Links();
    addTearDown(links.opened.close);
    final ProviderContainer container = await pumpApp(
      tester,
      size: desktopSize,
      capabilities: FakeCapabilities(startsOnCamera: false),
      readers: FakeCodeReaders(
        images: <String, List<Barcode>>{
          'photo.png': <Barcode>[qr('https://pub.dev')],
        },
      ),
      shared: const ChannelSharedFiles().take,
      links: links,
    );
    await tester.runAsync(() async {
      links.opened.add(Uri.parse(sharedLink));
      for (int i = 0; i < 100; i++) {
        await tester.pump();
        if (container.read(importSessionProvider).phase == ImportPhase.done) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();
    expect(calls.map((MethodCall c) => c.method), <String>['takeShared']);
    expect(path(container), importPath);
    expect(find.text('pub.dev'), findsOneWidget);
    expect(
      await tester.runAsync(file.exists),
      isFalse,
      reason: "the runner's copy is gone once read",
    );
  });

  group('Open with on Windows and Linux', () {
    test('the pictures and PDFs on the command line are the files', () {
      expect(
        sharedArgumentPaths(<String>[
          '--flag',
          'zxscanner://scan',
          '/home/me/a.PNG',
          r'C:\Users\me\b.pdf',
          'file:///home/me/c%20d.jpg',
          'notes.txt',
          '',
        ]),
        <String>['/home/me/a.PNG', r'C:\Users\me\b.pdf', '/home/me/c d.jpg'],
      );
    });

    test('they are read once, and kept', () async {
      final File png = tempFile('a.png');
      final File pdf = tempFile('b.pdf');
      final ArgumentSharedFiles files = ArgumentSharedFiles(<String>[
        png.path,
        pdf.path,
        '${png.parent.path}/missing.png',
      ]);
      final List<ImportFile> taken = await files.take();
      expect(taken.map((ImportFile f) => f.name), <String>['a.png', 'b.pdf']);
      expect(taken.map((ImportFile f) => f.kind), <ImportKind>[
        ImportKind.image,
        ImportKind.pdf,
      ]);
      expect(utf8.decode(taken.first.bytes!), 'a.png');
      expect(png.existsSync(), isTrue, reason: "the user's own file stays");
      expect(await files.take(), isEmpty);
    });
  });
}
