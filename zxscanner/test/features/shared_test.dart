import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/features/import/import_models.dart';
import 'package:zxscanner/features/import/import_session.dart';

import '../support/app.dart';
import '../support/codes.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_import.dart';

String path(ProviderContainer container) =>
    container.read(routerProvider).state.uri.path;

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
}
