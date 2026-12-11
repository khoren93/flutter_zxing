import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/features/create/code_image.dart';
import 'package:zxscanner/features/import/import_models.dart';
import 'package:zxscanner/features/import/import_session.dart';
import 'package:zxscanner/platform/code_maker.dart';
import 'package:zxscanner/ui/glass.dart';

import '../support/app.dart';
import '../support/codes.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_code_maker.dart';
import '../support/fake_import.dart';
import '../support/ui.dart';
import 'screens.dart';

/// Every node a screen reader stops at, in the order it moves through
/// them.
List<SemanticsNode> readerNodes(WidgetTester tester) {
  final List<SemanticsNode> nodes = <SemanticsNode>[];
  void visit(SemanticsNode node) {
    if (!node.isMergedIntoParent) {
      nodes.add(node);
    }
    node.visitChildren((SemanticsNode child) {
      visit(child);
      return true;
    });
  }

  for (final RenderView view in tester.binding.renderViews) {
    visit(view.owner!.semanticsOwner!.rootSemanticsNode!);
  }
  return nodes;
}

/// The labels of the page in reading order.
List<String> readingOrder(WidgetTester tester) => <String>[
  for (final SemanticsNode n in readerNodes(tester))
    if (n.getSemanticsData().label.isNotEmpty) n.getSemanticsData().label,
];

/// The nodes labelled [label] (a string is matched whole).
List<SemanticsData> nodesOf(WidgetTester tester, Pattern label) =>
    <SemanticsData>[
      for (final SemanticsNode n in readerNodes(tester))
        if (label is RegExp
            ? label.hasMatch(n.getSemanticsData().label)
            : n.getSemanticsData().label == label)
          n.getSemanticsData(),
    ];

/// The one node labelled [label].
SemanticsData nodeOf(WidgetTester tester, Pattern label) =>
    nodesOf(tester, label).single;

AuditScreen screenNamed(String name) =>
    auditScreens.firstWhere((AuditScreen s) => s.name == name);

void main() {
  late SemanticsHandle semantics;
  setUp(() => semantics = SemanticsBinding.instance.ensureSemantics());
  tearDown(() => semantics.dispose());

  testWidgets('icon buttons are named buttons, titles are headings and the '
      'tabs say which is open', (WidgetTester tester) async {
    await openScreen(tester, screenNamed('history'), size: phoneSize);

    expect(
      nodeOf(tester, 'Settings'),
      isSemantics(label: 'Settings', isButton: true, hasTapAction: true),
    );
    expect(nodeOf(tester, 'Filters, none on'), isSemantics(isButton: true));
    final List<SemanticsData> history = nodesOf(tester, 'History');
    expect(
      history.where((SemanticsData d) => d.flagsCollection.isHeader),
      hasLength(1),
      reason: 'the page title',
    );
    expect(
      history.where((SemanticsData d) => d.role == SemanticsRole.tab).single,
      isSemantics(isSelected: true),
    );
    await endApp(tester);
  });

  testWidgets('a result reads its kind and title as one heading, then each '
      'field as label and value', (WidgetTester tester) async {
    await openScreen(tester, screenNamed('result: wifi'), size: phoneSize);

    final SemanticsData heading = nodeOf(tester, RegExp(r'Studio 5G$'));
    expect(heading.flagsCollection.isHeader, isTrue);
    expect(heading.label, contains('Wi‑Fi'));
    expect(
      nodeOf(tester, 'Network'),
      isSemantics(label: 'Network', value: 'Studio 5G'),
    );
    // A hidden password is read as hidden, not as dots or its text.
    expect(nodeOf(tester, RegExp('^Password')).label, 'Password\nhidden');
    expect(find.bySemanticsLabel(RegExp('secret123')), findsNothing);
    // Each field's button is its own item.
    expect(nodeOf(tester, 'Show'), isSemantics(isButton: true));

    // In the order the page shows: the heading, the actions, the fields.
    final List<String> order = readingOrder(tester);
    int at(Pattern label) => order.indexWhere(
      (String l) => label is RegExp ? label.hasMatch(l) : l == label,
    );
    expect(at(RegExp(r'Studio 5G$')), lessThan(at('Copy password')));
    expect(at('Copy password'), lessThan(at('Network')));
    expect(at('Network'), lessThan(at(RegExp('^Password'))));
    expect(at(RegExp('^Password')), lessThan(at('Security')));
    await endApp(tester);
  });

  testWidgets('switches report their state and their row reads its title '
      'once', (WidgetTester tester) async {
    final ProviderContainer app = await pumpApp(
      tester,
      capabilities: FakeCapabilities(startsOnCamera: false),
    );
    app.read(routerProvider).go(settingsPath);
    await tester.pumpAndSettle();

    final SemanticsData sound = nodeOf(tester, 'Sound');
    expect(sound.label, 'Sound');
    expect(sound, isSemantics(hasToggledState: true, isToggled: true));
    await tester.tap(find.bySemanticsLabel('Sound'));
    await tester.pumpAndSettle();
    expect(
      nodeOf(tester, 'Sound'),
      isSemantics(hasToggledState: true, isToggled: false),
    );
    expect(nodeOf(tester, 'After a scan').label, 'After a scan');
  });

  testWidgets('a History row offers its actions on itself', (
    WidgetTester tester,
  ) async {
    await openScreen(tester, screenNamed('history'), size: phoneSize);
    final SemanticsData row = nodeOf(tester, RegExp('^example.com'));
    expect(row.customSemanticsActionIds, isNotEmpty);
    expect(row.flagsCollection.isButton, isTrue);
    await endApp(tester);
  });

  testWidgets('the folders long press is offered on the folder', (
    WidgetTester tester,
  ) async {
    await openScreen(tester, screenNamed('history: folders'), size: phoneSize);
    expect(
      nodeOf(tester, RegExp('^Groceries')),
      isSemantics(hasTapAction: true, hasLongPressAction: true),
    );
    await endApp(tester);
  });

  testWidgets('pictures on the first-run pages are not read', (
    WidgetTester tester,
  ) async {
    await openScreen(tester, screenNamed('onboarding'), size: phoneSize);
    expect(readingOrder(tester), <Object>[
      'Skip',
      'Scan and make any code',
      startsWith('QR, barcodes, tickets'),
      startsWith('Step 1 of'),
      'Continue',
    ]);
  });

  testWidgets('a made code says what it holds', (WidgetTester tester) async {
    await pumpUi(
      tester,
      ProviderScope(
        overrides: <Override>[
          codeMakerProvider.overrideWithValue(FakeCodeMaker()),
        ],
        child: const CodeImage(
          spec: CodeSpec(
            format: BarcodeFormat.qrCode,
            payload: 'WIFI:S:Studio 5G;T:WPA;P:secret123;;',
          ),
          style: BarcodeStyle.classic,
          size: 120,
          semanticLabel: 'The code',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('The code. QR Code: Studio 5G'),
      findsOneWidget,
    );
  });

  testWidgets('what an import found is said as it shows', (
    WidgetTester tester,
  ) async {
    final List<String> said = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      (Object? message) async {
        final Map<Object?, Object?> event = message! as Map<Object?, Object?>;
        if (event['type'] == 'announce') {
          said.add(
            (event['data']! as Map<Object?, Object?>)['message']! as String,
          );
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            null,
          ),
    );
    final FakeImportSources sources = FakeImportSources()
      ..nextFiles = <ImportFile>[fakeFile('label.png')];
    final ProviderContainer app = await pumpApp(
      tester,
      size: desktopSize,
      capabilities: FakeCapabilities(startsOnCamera: false),
      sources: sources,
      readers: FakeCodeReaders(
        images: <String, List<Barcode>>{
          'label.png': <Barcode>[qr('https://pub.dev'), qr('LOT-42')],
        },
      ),
    );
    await tester.runAsync(() async {
      await tester.tap(find.text('Open files'));
      await tester.pump();
      while (app.read(importSessionProvider).phase != ImportPhase.done) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();
    expect(said, contains('2 codes'));
    await endApp(tester);
  });

  testWidgets('with Increase Contrast the glass is solid', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(highContrast: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpApp(tester);
    expect(find.byType(ZxGlass), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(ZxGlass),
        matching: find.byType(BackdropFilter),
      ),
      findsNothing,
    );
  });
}
