import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'screens.dart';

/// Every main screen with the system text at 200 %: nothing overflows on
/// a phone, nor on a narrow one.
void main() {
  // The app's own fonts: the test font's square letters are far wider,
  // and every word would look broken.
  setUpAll(() async {
    for (final (String family, String file) in <(String, String)>[
      ('Sora', 'Sora'),
      ('Instrument Sans', 'InstrumentSans'),
      ('JetBrains Mono', 'JetBrainsMono'),
    ]) {
      final Uint8List bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      await (FontLoader(
        family,
      )..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)))).load();
    }
  });
  const Map<String, Size> sizes = <String, Size>{
    'phone': Size(390, 844),
    'narrow phone': Size(320, 640),
  };
  for (final AuditScreen screen in auditScreens) {
    for (final MapEntry<String, Size> size in sizes.entries) {
      testWidgets('${screen.name}, ${size.key}, text 200 %', (
        WidgetTester tester,
      ) async {
        final SemanticsHandle semantics = tester.ensureSemantics();
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        // Every overflow of the screen, not only the first.
        final List<String> errors = <String>[];
        final FlutterExceptionHandler? before = FlutterError.onError;
        FlutterError.onError = (FlutterErrorDetails details) {
          final String all = details.toString();
          final String where =
              RegExp(r'zxscanner/lib/\S+').firstMatch(all)?.group(0) ??
              RegExp(r'creator: (.{0,300})').firstMatch(all)?.group(1) ??
              '';
          errors.add('${details.exceptionAsString().split('\n').first} $where');
        };
        try {
          await openScreen(tester, screen, size: size.value);
          // Down the page: lists lay out only what is shown.
          for (int i = 0; i < 6; i++) {
            final Finder page = find
                .byWidgetPredicate(
                  (Widget w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                )
                .hitTestable();
            if (page.evaluate().isEmpty) {
              break;
            }
            errors.addAll(brokenWords(tester, narrow: size.value.width < 360));
            await tester.drag(page.first, const Offset(0, -400));
            await tester.pump(const Duration(milliseconds: 300));
          }
          errors.addAll(brokenWords(tester, narrow: size.value.width < 360));
          await endApp(tester);
        } finally {
          FlutterError.onError = before;
          semantics.dispose();
        }
        expect(errors, isEmpty, reason: errors.toSet().join('\n'));
      });
    }
  }
}

/// Text squeezed narrower than its longest word: no overflow, but a word
/// broken letter by letter.
///
/// Not counted: a code-like token (a link, a number, a hidden password),
/// which has to break when it is wider than the screen; and on a [narrow]
/// phone, a word under 5 % too wide (only its last letter wraps): a row
/// of 320 with an icon and a chevron has no more room at 200 %.
List<String> brokenWords(WidgetTester tester, {required bool narrow}) {
  final List<String> found = <String>[];
  void visit(RenderObject node) {
    if (node is RenderParagraph &&
        node.hasSize &&
        node.softWrap &&
        node.maxLines != 1) {
      final String text = node.text.toPlainText();
      final double word = node.getMinIntrinsicWidth(double.infinity);
      final double room = node.size.width / word;
      final bool token =
          !text.trim().contains(RegExp(r'\s')) &&
          text.contains(RegExp(r'[0-9.•_/@:-]'));
      if (room < (narrow ? 0.95 : 1) &&
          node.size.width + 0.5 < word &&
          !token) {
        found.add(
          'Broken word: "${text.length > 40 ? text.substring(0, 40) : text}" '
          '${room.toStringAsFixed(2)} '
          '${node.debugCreator.toString().split(' ← ').take(4).join(' ← ')}',
        );
      }
    }
    node.visitChildren(visit);
  }

  tester.binding.renderViews.forEach(visit);
  return found;
}
